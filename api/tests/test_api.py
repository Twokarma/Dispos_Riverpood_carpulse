"""Pruebas de la API con el modelo real de api/artifacts/."""

import pytest
from fastapi.testclient import TestClient

from app.config import settings
from app.main import app
from app.schemas.patient import PatientInput

PATIENT = {
    "age": 54, "sex": 1, "cp": 2, "trestbps": 140, "chol": 260,
    "fbs": 0, "thalach": 150, "exang": 1,
}


@pytest.fixture(scope="module")
def client():
    # La configuración de prueba va antes del arranque: sin llamadas a Gemini y sin
    # crear tablas en la base de desarrollo. Con "with", FastAPI carga el modelo una vez.
    with pytest.MonkeyPatch.context() as mp:
        mp.setattr(settings, "gemini_api_key", None)
        mp.setattr(settings, "auto_create_tables", False)
        with TestClient(app) as test_client:
            yield test_client


def test_health_responde_ok(client):
    assert client.get("/health").json() == {"status": "ok"}


def test_model_expone_version_y_variables(client):
    body = client.get("/v1/model").json()
    assert body["version"] == "random_forest-v1"
    assert len(body["variables"]) == 8
    assert body["umbrales"] == {"moderado": 0.2, "elevado": 0.5}


def test_rangos_del_formulario_coinciden_con_el_artefacto(client):
    # Los rangos viven en dos lugares: PatientInput y metadata.json. Deben ser iguales.
    rangos = client.get("/v1/model").json()["rangos"]
    for name, (low, high) in rangos.items():
        field = PatientInput.model_fields[name]
        ge = next(m.ge for m in field.metadata if hasattr(m, "ge"))
        le = next(m.le for m in field.metadata if hasattr(m, "le"))
        assert (ge, le) == (low, high), name


def test_predict_devuelve_probabilidad_categoria_y_factores(client):
    body = client.post("/v1/predict", json=PATIENT).json()
    assert 0 <= body["probability"] <= 1
    assert body["categoria"] in {"bajo", "moderado", "elevado"}
    assert len(body["factores"]) == 8
    impacts = [abs(f["impacto"]) for f in body["factores"]]
    assert impacts == sorted(impacts, reverse=True)


def test_predict_categoria_coincide_con_la_probabilidad(client):
    body = client.post("/v1/predict", json=PATIENT).json()
    p = body["probability"]
    expected = "elevado" if p >= 0.5 else "moderado" if p >= 0.2 else "bajo"
    assert body["categoria"] == expected


def test_predict_rechaza_valor_fuera_de_rango(client):
    response = client.post("/v1/predict", json={**PATIENT, "chol": 900})
    assert response.status_code == 422


def test_predict_rechaza_variable_desconocida(client):
    response = client.post("/v1/predict", json={**PATIENT, "oldpeak": 1.2})
    assert response.status_code == 422


def test_advice_devuelve_consejos_por_area(client):
    factores = [
        {"variable": "chol", "direccion": "aumenta"},
        {"variable": "exang", "direccion": "aumenta"},
        {"variable": "thalach", "direccion": "aumenta"},
        {"variable": "age", "direccion": "aumenta"},
    ]
    body = client.post("/v1/advice", json={"factores": factores}).json()
    assert body["fuente"] == "reglas"
    assert len(body["items"]) <= 3
    assert "sustituye el diagnóstico" in body["aviso"]


def test_advice_sin_factores_devuelve_lista_vacia(client):
    body = client.post("/v1/advice", json={"factores": []}).json()
    assert body["items"] == []
