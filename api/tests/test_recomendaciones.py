"""Pruebas de recomendaciones con Gemini: consentimiento, respaldo y lo que se envía."""

import uuid

import httpx
import pytest

from app.config import settings
from app.services import advisor
from app.time_utils import utc_now
from tests.conftest import auth


def _cargar_perfil(client, token):
    pid = str(uuid.uuid4())
    now = utc_now().isoformat()
    client.post("/v1/sync/push", headers=auth(token), json={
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
    })
    return pid


def _dar_consentimiento(client, token, tipo):
    client.post("/v1/consentimientos", headers=auth(token),
                json={"tipo": tipo, "version": "1.0", "aceptado": True})


@pytest.fixture
def con_consentimientos(client):
    for token in ("token-ana", "token-luis"):
        _dar_consentimiento(client, token, "sincronizacion")
        _dar_consentimiento(client, token, "gemini")


@pytest.fixture
def con_clave(monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", "clave-de-prueba")


def test_sin_consentimiento_de_gemini_responde_403(client):
    pid = _cargar_perfil(client, "token-ana")
    response = client.post(f"/v1/perfiles/{pid}/recomendaciones", headers=auth("token-ana"))
    assert response.status_code == 403


def test_sin_clave_usa_reglas_con_el_aviso(client, con_consentimientos, monkeypatch):
    monkeypatch.setattr(settings, "gemini_api_key", None)
    pid = _cargar_perfil(client, "token-ana")
    body = client.post(f"/v1/perfiles/{pid}/recomendaciones", headers=auth("token-ana")).json()
    assert body["fuente"] == "reglas"
    assert len(body["items"]) >= 1
    assert "sustituye el diagnóstico" in body["aviso"]


def test_con_clave_y_respuesta_valida_usa_gemini(client, con_consentimientos, con_clave, monkeypatch):
    monkeypatch.setattr(advisor, "call_gemini", lambda *a, **k:
                        '{"items": [{"area": "alimentación", "texto": "Prioriza pescado y legumbres."}]}')
    pid = _cargar_perfil(client, "token-ana")
    body = client.post(f"/v1/perfiles/{pid}/recomendaciones", headers=auth("token-ana")).json()
    assert body["fuente"] == "gemini"
    assert body["items"][0]["texto"] == "Prioriza pescado y legumbres."


def test_si_gemini_falla_responde_con_reglas(client, con_consentimientos, con_clave, monkeypatch):
    def fallar(*a, **k):
        raise httpx.ConnectError("sin red")

    monkeypatch.setattr(advisor, "call_gemini", fallar)
    pid = _cargar_perfil(client, "token-ana")
    body = client.post(f"/v1/perfiles/{pid}/recomendaciones", headers=auth("token-ana")).json()
    assert body["fuente"] == "reglas"


def test_lo_que_se_envia_a_gemini_no_tiene_valores_exactos(client, con_consentimientos, con_clave, monkeypatch):
    enviado = {}

    def capturar(api_key, model, prompt, timeout):
        enviado["prompt"] = prompt
        raise httpx.ConnectError("solo queremos ver el prompt")

    monkeypatch.setattr(advisor, "call_gemini", capturar)
    pid = _cargar_perfil(client, "token-ana")
    client.post(f"/v1/perfiles/{pid}/recomendaciones", headers=auth("token-ana"))

    prompt = enviado["prompt"]
    assert "Colesterol" in prompt
    assert "260" not in prompt
    assert "54" not in prompt
    assert "PRUEBA" not in prompt


def test_perfil_ajeno_responde_404(client, con_consentimientos):
    pid = _cargar_perfil(client, "token-ana")
    response = client.post(f"/v1/perfiles/{pid}/recomendaciones", headers=auth("token-luis"))
    assert response.status_code == 404


def test_consejos_anonimos_siempre_usan_reglas(client, con_clave, monkeypatch):
    def no_llamar(*a, **k):
        raise AssertionError("/v1/advice no debe llamar a Gemini")

    monkeypatch.setattr(advisor, "call_gemini", no_llamar)
    body = client.post("/v1/advice", json={"factores": [{"variable": "chol", "direccion": "aumenta"}]}).json()
    assert body["fuente"] == "reglas"
