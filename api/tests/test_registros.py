"""Pruebas de creación de perfiles, consultas y evaluaciones desde la API."""

import pytest

from tests.conftest import auth

CHEQUEO = {"age": 62, "sex": 1, "cp": 0, "trestbps": 165, "chol": 280,
           "fbs": 1, "thalach": 105, "exang": 1}


@pytest.fixture(autouse=True)
def consentimiento_sincronizacion(client):
    for token in ("token-ana", "token-luis"):
        client.post("/v1/consentimientos", headers=auth(token),
                    json={"tipo": "sincronizacion", "version": "1.0", "aceptado": True})


def _perfil(client, token="token-ana"):
    response = client.post("/v1/perfiles", headers=auth(token),
                           json={"alias": "PRUEBA", "fecha_nacimiento": "1964-03-15", "sexo": 1})
    assert response.status_code == 201
    return response.json()


def test_crear_perfil_devuelve_id(client):
    perfil = _perfil(client)
    assert len(perfil["id"]) == 36
    assert perfil["alias"] == "PRUEBA"


def test_crear_consulta_en_perfil_propio(client):
    perfil = _perfil(client)
    response = client.post("/v1/consultas", headers=auth("token-ana"), json={
        "perfil_id": perfil["id"], "fecha": "2026-10-20", "profesional": "Médico general",
        "motivo": "Control de rutina"})
    assert response.status_code == 201
    assert response.json()["motivo"] == "Control de rutina"


def test_crear_consulta_en_perfil_ajeno_responde_404(client):
    perfil = _perfil(client, "token-ana")
    response = client.post("/v1/consultas", headers=auth("token-luis"), json={
        "perfil_id": perfil["id"], "fecha": "2026-10-20"})
    assert response.status_code == 404


def test_evaluacion_calcula_con_el_modelo_y_guarda_factores(client):
    perfil = _perfil(client)
    response = client.post("/v1/evaluaciones", headers=auth("token-ana"),
                           json={**CHEQUEO, "perfil_id": perfil["id"]})
    assert response.status_code == 201
    body = response.json()
    assert 0 <= body["probabilidad"] <= 1
    assert body["categoria"] in {"bajo", "moderado", "elevado"}
    assert body["version_modelo"] == "random_forest-v1"
    assert len(body["factores"]) == 8


def test_evaluacion_aparece_en_el_historial(client):
    perfil = _perfil(client)
    client.post("/v1/evaluaciones", headers=auth("token-ana"), json={**CHEQUEO, "perfil_id": perfil["id"]})
    historial = client.get("/v1/historial", params={"perfil_id": perfil["id"]},
                           headers=auth("token-ana")).json()
    assert len(historial) == 1


def test_evaluacion_con_consulta_de_otro_perfil_responde_422(client):
    perfil_a = _perfil(client)
    perfil_b = client.post("/v1/perfiles", headers=auth("token-ana"),
                           json={"fecha_nacimiento": "1970-01-01", "sexo": 0}).json()
    consulta = client.post("/v1/consultas", headers=auth("token-ana"),
                           json={"perfil_id": perfil_b["id"], "fecha": "2026-10-20"}).json()
    response = client.post("/v1/evaluaciones", headers=auth("token-ana"),
                           json={**CHEQUEO, "perfil_id": perfil_a["id"], "consulta_id": consulta["id"]})
    assert response.status_code == 422


def test_evaluacion_en_perfil_ajeno_responde_404(client):
    perfil = _perfil(client, "token-ana")
    response = client.post("/v1/evaluaciones", headers=auth("token-luis"),
                           json={**CHEQUEO, "perfil_id": perfil["id"]})
    assert response.status_code == 404


def test_evaluacion_rechaza_valores_fuera_de_rango(client):
    perfil = _perfil(client)
    response = client.post("/v1/evaluaciones", headers=auth("token-ana"),
                           json={**CHEQUEO, "chol": 900, "perfil_id": perfil["id"]})
    assert response.status_code == 422


def test_crear_sin_consentimiento_responde_403(client):
    # Cuenta válida a la que se le revoca el consentimiento de sincronización.
    client.post("/v1/consentimientos", headers=auth("token-ana"),
                json={"tipo": "sincronizacion", "version": "1.0", "aceptado": False})
    response = client.post("/v1/perfiles", headers=auth("token-ana"),
                           json={"fecha_nacimiento": "1970-01-01", "sexo": 1})
    assert response.status_code == 403
