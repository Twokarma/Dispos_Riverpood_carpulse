"""Pruebas de consentimientos: aceptar, revocar, versiones y bloqueo de funciones sin consentimiento."""

import uuid

from app.models.consentimiento import Consentimiento
from tests.conftest import auth


def _decide(client, token, tipo, aceptado, version="1.0"):
    return client.post(
        "/v1/consentimientos", headers=auth(token),
        json={"tipo": tipo, "version": version, "aceptado": aceptado},
    )


def _perfil_body(pid):
    from app.time_utils import utc_now
    now = utc_now().isoformat()
    return {"perfiles": [{"id": pid, "alias": "PRUEBA", "fecha_nacimiento": "1980-01-01", "sexo": 1,
                          "actualizado_en": now, "eliminado": False}]}


def test_sin_consentimiento_sincronizar_responde_403(client):
    client.get("/v1/me", headers=auth("token-ana"))
    response = client.post("/v1/sync/push", headers=auth("token-ana"),
                           json={"perfiles": [], "consultas": [], "evaluaciones": []})
    assert response.status_code == 403


def test_aceptar_permite_sincronizar(client):
    assert _decide(client, "token-ana", "sincronizacion", True).status_code == 201
    response = client.post("/v1/sync/push", headers=auth("token-ana"),
                           json={"perfiles": [], "consultas": [], "evaluaciones": []})
    assert response.status_code == 200


def test_revocar_bloquea_otra_vez(client):
    _decide(client, "token-ana", "sincronizacion", True)
    _decide(client, "token-ana", "sincronizacion", False)
    response = client.get("/v1/sync/pull", headers=auth("token-ana"))
    assert response.status_code == 403


def test_revocar_gana_aunque_el_reloj_no_avance(client, monkeypatch):
    # Reloj congelado: aceptar y revocar ocurren con la misma marca de tiempo.
    from datetime import datetime
    from app.services import consentimientos as consent_service
    frozen = datetime(2026, 11, 29, 12, 0, 0)
    monkeypatch.setattr(consent_service, "utc_now", lambda: frozen)

    _decide(client, "token-ana", "sincronizacion", True)
    _decide(client, "token-ana", "sincronizacion", False)
    response = client.get("/v1/sync/pull", headers=auth("token-ana"))
    assert response.status_code == 403


def test_version_no_vigente_responde_422(client):
    response = _decide(client, "token-ana", "sincronizacion", True, version="0.9")
    assert response.status_code == 422


def test_tipo_desconocido_responde_422(client):
    response = _decide(client, "token-ana", "publicidad", True)
    assert response.status_code == 422


def test_estado_muestra_los_consentimientos_vigentes(client):
    _decide(client, "token-ana", "compartir_reporte", True)
    state = client.get("/v1/consentimientos", headers=auth("token-ana")).json()
    assert state["compartir_reporte"]["vigente"] is True
    assert state["sincronizacion"]["vigente"] is False


def test_crear_reporte_sin_consentimiento_responde_403(client):
    client.get("/v1/me", headers=auth("token-ana"))
    response = client.post("/v1/reportes", headers=auth("token-ana"),
                           json={"perfil_id": str(uuid.uuid4()), "dias": 1})
    assert response.status_code == 403


def test_historial_de_decisiones_se_conserva(client, session_factory):
    _decide(client, "token-ana", "sincronizacion", True)
    _decide(client, "token-ana", "sincronizacion", False)
    session = session_factory()
    try:
        assert session.query(Consentimiento).count() == 2
    finally:
        session.close()


def test_borrar_la_cuenta_borra_tambien_los_consentimientos(client, session_factory):
    _decide(client, "token-ana", "sincronizacion", True)
    assert client.delete("/v1/me", headers=auth("token-ana")).status_code == 204
    session = session_factory()
    try:
        assert session.query(Consentimiento).count() == 0
    finally:
        session.close()
