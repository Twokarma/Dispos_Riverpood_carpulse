"""Pruebas del módulo de consejos: validación de Gemini y respaldo por reglas."""

import httpx
import pytest

from app.schemas.advice import AdviceRequest
from app.services import advisor
from app.services.advisor import (
    AVISO,
    build_advice,
    build_prompt,
    parse_gemini_items,
    rule_items,
)


def _request(*pairs):
    return AdviceRequest(factores=[{"variable": v, "direccion": d} for v, d in pairs])


def test_reglas_no_descartan_consejos_de_la_misma_area():
    # Colesterol y presión ambos son "alimentación"; los dos deben aparecer.
    items = rule_items(_request(("chol", "aumenta"), ("trestbps", "aumenta")))
    assert len(items) == 2


def test_reglas_devuelven_maximo_tres():
    items = rule_items(_request(
        ("chol", "aumenta"), ("trestbps", "aumenta"), ("exang", "aumenta"), ("cp", "aumenta"),
    ))
    assert len(items) == 3


def test_parse_acepta_respuesta_valida():
    text = '{"items": [{"area": "alimentación", "texto": "Come más verduras."}]}'
    items = parse_gemini_items(text)
    assert items[0].area == "alimentación"


def test_parse_rechaza_area_no_permitida():
    text = '{"items": [{"area": "medicamentos", "texto": "Toma una pastilla."}]}'
    with pytest.raises(ValueError):
        parse_gemini_items(text)


def test_parse_rechaza_lista_vacia_y_json_invalido():
    with pytest.raises(ValueError):
        parse_gemini_items('{"items": []}')
    with pytest.raises(ValueError):
        parse_gemini_items("no es json")


def test_prompt_no_contiene_valores_exactos():
    prompt = build_prompt(_request(("chol", "aumenta")))
    assert "Colesterol" in prompt
    assert "260" not in prompt


def test_sin_clave_usa_reglas_y_aviso():
    result = build_advice(_request(("chol", "aumenta")), api_key=None)
    assert result.fuente == "reglas"
    assert result.aviso == AVISO


def test_si_gemini_falla_usa_reglas(monkeypatch):
    def fallar(*args, **kwargs):
        raise httpx.ConnectError("sin red")

    monkeypatch.setattr(advisor, "call_gemini", fallar)
    result = build_advice(_request(("chol", "aumenta")), api_key="clave-de-prueba")
    assert result.fuente == "reglas"
    assert len(result.items) == 1


def test_si_gemini_responde_bien_se_usa_su_respuesta(monkeypatch):
    monkeypatch.setattr(
        advisor,
        "call_gemini",
        lambda *a, **k: '{"items": [{"area": "actividad física", "texto": "Camina 20 minutos."}]}',
    )
    result = build_advice(_request(("thalach", "aumenta")), api_key="clave-de-prueba")
    assert result.fuente == "gemini"
    assert result.items[0].texto == "Camina 20 minutos."
    assert result.aviso == AVISO


def test_si_gemini_responde_algo_invalido_usa_reglas(monkeypatch):
    monkeypatch.setattr(advisor, "call_gemini", lambda *a, **k: '{"items": [{"area": "x"}]}')
    result = build_advice(_request(("chol", "aumenta")), api_key="clave-de-prueba")
    assert result.fuente == "reglas"


def test_sin_factores_no_llama_a_gemini(monkeypatch):
    def no_llamar(*args, **kwargs):
        raise AssertionError("no debía llamar a Gemini")

    monkeypatch.setattr(advisor, "call_gemini", no_llamar)
    result = build_advice(_request(), api_key="clave-de-prueba")
    assert result.items == []
