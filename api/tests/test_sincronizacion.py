"""Pruebas de sincronización, reportes compartidos, aislamiento y borrado en cascada."""

import uuid
from datetime import timedelta

import pytest

from app.models.clinico import Evaluacion, Perfil
from app.models.reporte import ReporteCompartido
from app.models.user import User
from app.time_utils import utc_now
from tests.conftest import auth


@pytest.fixture(autouse=True)
def consentimientos_otorgados(client):
    # Estas pruebas cubren la funcionalidad; el consentimiento se prueba en test_consentimientos.py.
    for token in ("token-ana", "token-luis"):
        for tipo in ("sincronizacion", "compartir_reporte"):
            client.post("/v1/consentimientos", headers=auth(token),
                        json={"tipo": tipo, "version": "1.0", "aceptado": True})


def _now() -> str:
    return utc_now().isoformat()


def _perfil(pid: str, alias: str = "Ana", changed: str | None = None) -> dict:
    return {
        "id": pid, "alias": alias, "fecha_nacimiento": "1970-01-01", "sexo": 0,
        "actualizado_en": changed or _now(), "eliminado": False,
    }


def _evaluacion(eid: str, perfil_id: str, eliminado: bool = False, probabilidad: float = 0.61) -> dict:
    return {
        "id": eid, "perfil_id": perfil_id, "consulta_id": None,
        "creado_en": _now(), "actualizado_en": _now(), "eliminado": eliminado,
        "edad": 54, "sexo": 1, "cp": 2, "trestbps": 140, "chol": 260, "fbs": 0,
        "thalach": 150, "exang": 1, "probabilidad": probabilidad, "categoria": "elevado",
        "version_modelo": "random_forest-v1",
        "factores": [
            {"variable": "chol", "valor_shap": 0.17, "direccion": "aumenta", "orden": 1},
            {"variable": "thalach", "valor_shap": -0.03, "direccion": "disminuye", "orden": 2},
        ],
    }


def _push(client, token, perfiles=(), consultas=(), evaluaciones=()):
    return client.post(
        "/v1/sync/push",
        headers=auth(token),
        json={"perfiles": list(perfiles), "consultas": list(consultas), "evaluaciones": list(evaluaciones)},
    )


def _count(session_factory, model) -> int:
    session = session_factory()
    try:
        return session.query(model).count()
    finally:
        session.close()


# Sincronización

def test_push_y_pull_devuelven_lo_enviado(client):
    pid = str(uuid.uuid4())
    eid = str(uuid.uuid4())
    response = _push(client, "token-ana", perfiles=[_perfil(pid)], evaluaciones=[_evaluacion(eid, pid)])
    assert response.status_code == 200
    assert response.json()["rechazados"] == []

    pulled = client.get("/v1/sync/pull", headers=auth("token-ana")).json()
    assert [p["id"] for p in pulled["perfiles"]] == [pid]
    assert pulled["evaluaciones"][0]["id"] == eid
    assert len(pulled["evaluaciones"][0]["factores"]) == 2


def test_no_se_puede_escribir_en_el_perfil_de_otro_usuario(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])

    intruso = _push(client, "token-luis", evaluaciones=[_evaluacion(str(uuid.uuid4()), pid)])
    assert intruso.json()["aplicados"] == 0
    assert len(intruso.json()["rechazados"]) == 1


def test_pull_no_muestra_datos_de_otro_usuario(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)], evaluaciones=[_evaluacion(str(uuid.uuid4()), pid)])

    luis = client.get("/v1/sync/pull", headers=auth("token-luis")).json()
    assert luis["perfiles"] == []
    assert luis["evaluaciones"] == []


def test_perfil_mas_antiguo_no_sobrescribe_al_mas_reciente(client):
    pid = str(uuid.uuid4())
    recent = (utc_now() + timedelta(minutes=5)).isoformat()
    old = (utc_now() - timedelta(days=1)).isoformat()
    _push(client, "token-ana", perfiles=[_perfil(pid, alias="Nuevo", changed=recent)])
    _push(client, "token-ana", perfiles=[_perfil(pid, alias="Viejo", changed=old)])

    perfil = client.get("/v1/sync/pull", headers=auth("token-ana")).json()["perfiles"][0]
    assert perfil["alias"] == "Nuevo"


def test_evaluacion_es_inmutable_salvo_el_borrado(client, session_factory):
    pid = str(uuid.uuid4())
    eid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)], evaluaciones=[_evaluacion(eid, pid, probabilidad=0.61)])
    _push(client, "token-ana", evaluaciones=[_evaluacion(eid, pid, probabilidad=0.10)])

    session = session_factory()
    try:
        assert session.get(Evaluacion, eid).probabilidad == 0.61
    finally:
        session.close()


def test_borrado_de_evaluacion_se_propaga_con_pull(client):
    pid = str(uuid.uuid4())
    eid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)], evaluaciones=[_evaluacion(eid, pid)])
    _push(client, "token-ana", evaluaciones=[_evaluacion(eid, pid, eliminado=True)])

    pulled = client.get("/v1/sync/pull", headers=auth("token-ana")).json()
    assert pulled["evaluaciones"][0]["eliminado"] is True


def test_pull_desde_fecha_solo_trae_cambios_nuevos(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])
    later = (utc_now() + timedelta(hours=1)).isoformat()

    pulled = client.get("/v1/sync/pull", params={"desde": later}, headers=auth("token-ana")).json()
    assert pulled["perfiles"] == []


# Reportes compartidos

def _create_report(client, token, perfil_id, dias=7):
    return client.post(
        "/v1/reportes", headers=auth(token), json={"perfil_id": perfil_id, "dias": dias}
    ).json()


def test_reporte_publico_muestra_ultima_evaluacion_y_preguntas(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)], evaluaciones=[_evaluacion(str(uuid.uuid4()), pid)])
    created = _create_report(client, "token-ana", pid)

    public = client.get(f"/v1/reportes/publico/{created['token']}")
    assert public.status_code == 200
    body = public.json()
    assert body["ultima_evaluacion"]["categoria"] == "elevado"
    assert "chol" in body["ultima_evaluacion"]["factores_que_aumentan"]
    assert len(body["preguntas_para_el_medico"]) <= 5
    assert "No es un diagnóstico" in body["aviso"]


def test_token_inexistente_responde_404(client):
    assert client.get("/v1/reportes/publico/token-que-no-existe").status_code == 404


def test_reporte_revocado_deja_de_funcionar(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])
    created = _create_report(client, "token-ana", pid)

    assert client.delete(f"/v1/reportes/{created['id']}", headers=auth("token-ana")).status_code == 204
    assert client.get(f"/v1/reportes/publico/{created['token']}").status_code == 404


def test_reporte_expirado_deja_de_funcionar(client, session_factory):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])
    created = _create_report(client, "token-ana", pid)

    session = session_factory()
    try:
        report = session.get(ReporteCompartido, created["id"])
        report.expira_en = utc_now() - timedelta(minutes=1)
        session.commit()
    finally:
        session.close()
    assert client.get(f"/v1/reportes/publico/{created['token']}").status_code == 404


def test_cada_apertura_queda_registrada(client, session_factory):
    from app.models.reporte import AccesoReporte

    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])
    created = _create_report(client, "token-ana", pid)

    client.get(f"/v1/reportes/publico/{created['token']}")
    client.get(f"/v1/reportes/publico/{created['token']}")
    assert _count(session_factory, AccesoReporte) == 2


def test_solo_el_dueno_puede_revocar_un_reporte(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])
    created = _create_report(client, "token-ana", pid)

    response = client.delete(f"/v1/reportes/{created['id']}", headers=auth("token-luis"))
    assert response.status_code == 404


def test_no_se_puede_crear_reporte_de_perfil_ajeno(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)])
    response = client.post("/v1/reportes", headers=auth("token-luis"), json={"perfil_id": pid})
    assert response.status_code == 404


# Borrado de cuenta en cascada

def test_borrar_la_cuenta_borra_todos_sus_datos(client, session_factory):
    pid = str(uuid.uuid4())
    cid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)],
          consultas=[{"id": cid, "perfil_id": pid, "fecha": "2026-11-29", "profesional": None,
                      "motivo": None, "notas": None, "actualizado_en": _now(), "eliminado": False}])
    # Evaluación ligada a una consulta: era el caso que fallaba en PostgreSQL.
    evaluacion = _evaluacion(str(uuid.uuid4()), pid)
    evaluacion["consulta_id"] = cid
    _push(client, "token-ana", evaluaciones=[evaluacion])
    _create_report(client, "token-ana", pid)

    assert client.delete("/v1/me", headers=auth("token-ana")).status_code == 204
    session = session_factory()
    try:
        assert session.query(User).filter_by(google_sub="google-sub-ana").count() == 0
    finally:
        session.close()
    assert _count(session_factory, Perfil) == 0
    assert _count(session_factory, Evaluacion) == 0
    assert _count(session_factory, ReporteCompartido) == 0


# Reporte compartido en el navegador (HTML)

NAVEGADOR = {"Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"}


def test_navegador_recibe_pagina_html_del_reporte(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid)], evaluaciones=[_evaluacion(str(uuid.uuid4()), pid)])
    created = _create_report(client, "token-ana", pid)

    public = client.get(f"/v1/reportes/publico/{created['token']}", headers=NAVEGADOR)
    assert public.status_code == 200
    assert public.headers["content-type"].startswith("text/html")
    assert public.headers["cache-control"] == "no-store"
    assert "Reporte de Ana" in public.text
    assert "61 %" in public.text
    assert "elevado" in public.text
    assert "No es un diagnóstico" in public.text


def test_pagina_html_escapa_el_alias(client):
    pid = str(uuid.uuid4())
    _push(client, "token-ana", perfiles=[_perfil(pid, alias="<script>alert(1)</script>")])
    created = _create_report(client, "token-ana", pid)

    public = client.get(f"/v1/reportes/publico/{created['token']}", headers=NAVEGADOR)
    assert "<script>alert(1)</script>" not in public.text
    assert "&lt;script&gt;" in public.text


def test_navegador_con_enlace_invalido_recibe_pagina_404(client):
    public = client.get("/v1/reportes/publico/token-que-no-existe", headers=NAVEGADOR)
    assert public.status_code == 404
    assert public.headers["content-type"].startswith("text/html")
    assert "Enlace no disponible" in public.text
