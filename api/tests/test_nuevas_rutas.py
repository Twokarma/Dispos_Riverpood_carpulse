"""Pruebas de exportación, accesos a reportes y guía de preguntas por perfil."""

import uuid

import pytest

from app.time_utils import utc_now
from tests.conftest import auth


@pytest.fixture(autouse=True)
def consentimientos_otorgados(client):
    for token in ("token-ana", "token-luis"):
        for tipo in ("sincronizacion", "compartir_reporte"):
            client.post("/v1/consentimientos", headers=auth(token),
                        json={"tipo": tipo, "version": "1.0", "aceptado": True})


def _cargar_perfil_con_evaluacion(client, token):
    """Crea un perfil con una evaluación donde el colesterol sube el riesgo."""
    pid = str(uuid.uuid4())
    now = utc_now().isoformat()
    body = {
        "perfiles": [{"id": pid, "alias": "PRUEBA", "fecha_nacimiento": "1980-01-01", "sexo": 1,
                      "actualizado_en": now, "eliminado": False}],
        "consultas": [],
        "evaluaciones": [{
            "id": str(uuid.uuid4()), "perfil_id": pid, "consulta_id": None,
            "creado_en": now, "actualizado_en": now, "eliminado": False,
            "edad": 54, "sexo": 1, "cp": 2, "trestbps": 140, "chol": 260, "fbs": 0,
            "thalach": 150, "exang": 1, "probabilidad": 0.61, "categoria": "elevado",
            "version_modelo": "random_forest-v1",
            "factores": [{"variable": "chol", "valor_shap": 0.17, "direccion": "aumenta", "orden": 1},
                         {"variable": "exang", "valor_shap": 0.10, "direccion": "aumenta", "orden": 2}],
        }],
    }
    response = client.post("/v1/sync/push", headers=auth(token), json=body)
    assert response.status_code == 200
    return pid


# Exportación

def test_export_incluye_perfiles_evaluaciones_y_consentimientos(client):
    _cargar_perfil_con_evaluacion(client, "token-ana")
    data = client.get("/v1/export", headers=auth("token-ana")).json()

    assert len(data["perfiles"]) == 1
    assert len(data["evaluaciones"]) == 1
    assert len(data["evaluaciones"][0]["factores"]) == 2
    assert {c["tipo"] for c in data["consentimientos"]} == {"sincronizacion", "compartir_reporte"}
    assert "exportado_en" in data


def test_export_no_incluye_datos_de_otro_usuario(client):
    _cargar_perfil_con_evaluacion(client, "token-ana")
    data = client.get("/v1/export", headers=auth("token-luis")).json()
    assert data["perfiles"] == []
    assert data["evaluaciones"] == []


def test_export_no_muestra_tokens_de_reportes(client):
    pid = _cargar_perfil_con_evaluacion(client, "token-ana")
    created = client.post("/v1/reportes", headers=auth("token-ana"),
                          json={"perfil_id": pid, "dias": 1}).json()
    data = client.get("/v1/export", headers=auth("token-ana")).text
    assert created["token"] not in data
    assert "veces_abierto" in data


def test_export_sin_token_responde_401(client):
    assert client.get("/v1/export").status_code == 401


# Accesos a reportes

def test_accesos_cuentan_cada_apertura(client):
    pid = _cargar_perfil_con_evaluacion(client, "token-ana")
    created = client.post("/v1/reportes", headers=auth("token-ana"),
                          json={"perfil_id": pid, "dias": 1}).json()
    client.get(f"/v1/reportes/publico/{created['token']}")
    client.get(f"/v1/reportes/publico/{created['token']}")

    body = client.get(f"/v1/reportes/{created['id']}/accesos", headers=auth("token-ana")).json()
    assert body["veces_abierto"] == 2
    assert len(body["accesos"]) == 2


def test_accesos_solo_los_ve_el_dueno(client):
    pid = _cargar_perfil_con_evaluacion(client, "token-ana")
    created = client.post("/v1/reportes", headers=auth("token-ana"),
                          json={"perfil_id": pid, "dias": 1}).json()
    response = client.get(f"/v1/reportes/{created['id']}/accesos", headers=auth("token-luis"))
    assert response.status_code == 404


# Guía de preguntas por perfil

def test_guia_usa_los_factores_de_la_ultima_evaluacion(client):
    pid = _cargar_perfil_con_evaluacion(client, "token-ana")
    body = client.get(f"/v1/perfiles/{pid}/guia", headers=auth("token-ana")).json()

    assert 1 <= len(body["preguntas"]) <= 5
    assert any("colesterol" in p.lower() for p in body["preguntas"])
    assert "No es un diagnóstico" in body["aviso"]


def test_guia_de_perfil_ajeno_responde_404(client):
    pid = _cargar_perfil_con_evaluacion(client, "token-ana")
    response = client.get(f"/v1/perfiles/{pid}/guia", headers=auth("token-luis"))
    assert response.status_code == 404


def test_guia_sin_evaluaciones_da_preguntas_generales(client):
    pid = str(uuid.uuid4())
    now = utc_now().isoformat()
    client.post("/v1/sync/push", headers=auth("token-ana"), json={
        "perfiles": [{"id": pid, "alias": "PRUEBA", "fecha_nacimiento": "1980-01-01", "sexo": 0,
                      "actualizado_en": now, "eliminado": False}],
        "consultas": [], "evaluaciones": [],
    })
    body = client.get(f"/v1/perfiles/{pid}/guia", headers=auth("token-ana")).json()
    assert body["basada_en_evaluacion"] is None
    assert len(body["preguntas"]) >= 1
