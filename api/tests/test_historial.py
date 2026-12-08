"""Pruebas de historial, gráficas y comparación de evaluaciones."""

import uuid

import pytest

from app.time_utils import utc_now
from tests.conftest import auth


@pytest.fixture(autouse=True)
def consentimientos_otorgados(client):
    for token in ("token-ana", "token-luis"):
        client.post("/v1/consentimientos", headers=auth(token),
                    json={"tipo": "sincronizacion", "version": "1.0", "aceptado": True})


def _evaluacion(eid, pid, fecha, chol, probabilidad, categoria, eliminado=False):
    return {
        "id": eid, "perfil_id": pid, "consulta_id": None,
        "creado_en": fecha, "actualizado_en": fecha, "eliminado": eliminado,
        "edad": 54, "sexo": 1, "cp": 2, "trestbps": 140, "chol": chol, "fbs": 0,
        "thalach": 150, "exang": 1, "probabilidad": probabilidad, "categoria": categoria,
        "version_modelo": "random_forest-v1",
        "factores": [{"variable": "chol", "valor_shap": 0.17, "direccion": "aumenta", "orden": 1}],
    }


@pytest.fixture
def perfil_con_historial(client):
    """Perfil de Ana con tres evaluaciones en enero, febrero y marzo."""
    pid = str(uuid.uuid4())
    e1, e2, e3 = str(uuid.uuid4()), str(uuid.uuid4()), str(uuid.uuid4())
    now = utc_now().isoformat()
    response = client.post("/v1/sync/push", headers=auth("token-ana"), json={
        "perfiles": [{"id": pid, "alias": "PRUEBA", "fecha_nacimiento": "1980-01-01", "sexo": 1,
                      "actualizado_en": now, "eliminado": False}],
        "consultas": [],
        "evaluaciones": [
            _evaluacion(e1, pid, "2026-01-10T10:00:00", 230, 0.20, "bajo"),
            _evaluacion(e2, pid, "2026-02-10T10:00:00", 260, 0.61, "elevado"),
            _evaluacion(e3, pid, "2026-03-10T10:00:00", 200, 0.40, "moderado"),
        ],
    })
    assert response.status_code == 200
    return {"perfil": pid, "e1": e1, "e2": e2, "e3": e3}


def test_historial_va_en_orden_cronologico(client, perfil_con_historial):
    body = client.get("/v1/historial", params={"perfil_id": perfil_con_historial["perfil"]},
                      headers=auth("token-ana")).json()
    assert [e["id"] for e in body] == [perfil_con_historial["e1"], perfil_con_historial["e2"],
                                       perfil_con_historial["e3"]]
    assert body[0]["factores"][0]["variable"] == "chol"


def test_historial_filtra_por_rango_de_fechas(client, perfil_con_historial):
    body = client.get("/v1/historial", params={"perfil_id": perfil_con_historial["perfil"],
                                               "desde": "2026-02-01T00:00:00"},
                      headers=auth("token-ana")).json()
    assert len(body) == 2


def test_serie_de_riesgo_tiene_un_punto_por_evaluacion(client, perfil_con_historial):
    body = client.get("/v1/graficas/riesgo", params={"perfil_id": perfil_con_historial["perfil"]},
                      headers=auth("token-ana")).json()
    assert [p["probabilidad"] for p in body] == [0.20, 0.61, 0.40]


def test_serie_de_variables_devuelve_colesterol_en_el_tiempo(client, perfil_con_historial):
    body = client.get("/v1/graficas/variables",
                      params={"perfil_id": perfil_con_historial["perfil"], "variables": "chol,trestbps"},
                      headers=auth("token-ana")).json()
    assert [p["valor"] for p in body["chol"]] == [230, 260, 200]
    assert "trestbps" in body


def test_variable_desconocida_responde_422(client, perfil_con_historial):
    response = client.get("/v1/graficas/variables",
                          params={"perfil_id": perfil_con_historial["perfil"], "variables": "oldpeak"},
                          headers=auth("token-ana"))
    assert response.status_code == 422


def test_distribucion_cuenta_cada_categoria(client, perfil_con_historial):
    body = client.get("/v1/graficas/distribucion", params={"perfil_id": perfil_con_historial["perfil"]},
                      headers=auth("token-ana")).json()
    assert body == {"bajo": 1, "moderado": 1, "elevado": 1}


def test_comparar_calcula_diferencia_y_cambios(client, perfil_con_historial):
    body = client.get("/v1/historial/comparar",
                      params={"a": perfil_con_historial["e1"], "b": perfil_con_historial["e2"]},
                      headers=auth("token-ana")).json()
    assert body["diferencia_puntos"] == 41.0
    assert {c["variable"] for c in body["variables_que_cambiaron"]} == {"chol"}


def test_comparar_ordena_por_fecha_aunque_se_pidan_al_reves(client, perfil_con_historial):
    body = client.get("/v1/historial/comparar",
                      params={"a": perfil_con_historial["e2"], "b": perfil_con_historial["e1"]},
                      headers=auth("token-ana")).json()
    assert body["anterior"]["id"] == perfil_con_historial["e1"]
    assert body["diferencia_puntos"] == 41.0


def test_evaluacion_eliminada_no_aparece(client, perfil_con_historial):
    now = utc_now().isoformat()
    client.post("/v1/sync/push", headers=auth("token-ana"), json={
        "perfiles": [], "consultas": [],
        "evaluaciones": [_evaluacion(perfil_con_historial["e2"], perfil_con_historial["perfil"],
                                     "2026-02-10T10:00:00", 260, 0.61, "elevado", eliminado=True)],
    })
    body = client.get("/v1/historial", params={"perfil_id": perfil_con_historial["perfil"]},
                      headers=auth("token-ana")).json()
    assert perfil_con_historial["e2"] not in [e["id"] for e in body]


def test_otro_usuario_no_ve_el_historial(client, perfil_con_historial):
    response = client.get("/v1/historial", params={"perfil_id": perfil_con_historial["perfil"]},
                          headers=auth("token-luis"))
    assert response.status_code == 404


def test_otro_usuario_no_puede_comparar_evaluaciones_ajenas(client, perfil_con_historial):
    response = client.get("/v1/historial/comparar",
                          params={"a": perfil_con_historial["e1"], "b": perfil_con_historial["e2"]},
                          headers=auth("token-luis"))
    assert response.status_code == 404


def test_sin_token_responde_401(client, perfil_con_historial):
    response = client.get("/v1/historial", params={"perfil_id": perfil_con_historial["perfil"]})
    assert response.status_code == 401
