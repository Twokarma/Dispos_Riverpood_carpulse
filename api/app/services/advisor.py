"""Consejos preventivos: Gemini con validación, y reglas locales como respaldo.

Qué sale del servidor hacia Gemini: solo la etiqueta de cada factor y su dirección.
Nunca valores exactos, identificadores ni datos del usuario.
"""

from __future__ import annotations

import json

import httpx

from app.schemas.advice import AdviceItem, AdviceOut, AdviceRequest
from app.services.predictor import FEATURE_LABELS

MAX_ITEMS = 3
MAX_TEXT_LENGTH = 300
ALLOWED_AREAS = {"alimentación", "actividad física", "controles médicos"}

GENERAL_WARNING = (
    "Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo. "
    "No cambies tu medicación ni tu tratamiento sin consultar a tu médico."
)
MODEL_WARNING = (
    "La estimación proviene de un modelo entrenado con 302 registros de hospitales de los años 80. "
    "Es una orientación, no un diagnóstico."
)
AVISO = f"{GENERAL_WARNING} {MODEL_WARNING}"

# Consejos de respaldo por (variable, dirección). Orientaciones generales.
ADVICE_RULES = {
    ("chol", "aumenta"): ("alimentación",
                          "Reduce las grasas saturadas y prioriza verduras, legumbres y frutas."),
    ("trestbps", "aumenta"): ("alimentación",
                              "Reduce la sal y mide tu presión con regularidad."),
    ("fbs", "aumenta"): ("controles médicos",
                         "Tu glucosa en ayunas está alta: pide a tu médico que la confirme."),
    ("exang", "aumenta"): ("controles médicos",
                           "Tienes angina con el esfuerzo: consulta a un cardiólogo antes de aumentar la actividad física."),
    # Una frecuencia máxima baja aumenta el riesgo, por eso la regla va con "aumenta".
    ("thalach", "aumenta"): ("actividad física",
                             "Tu capacidad de esfuerzo es baja: una actividad progresiva, con supervisión médica, puede ayudar."),
    ("cp", "aumenta"): ("controles médicos",
                        "Si tienes dolor en el pecho, acude a urgencias o llama al número de emergencias."),
    ("age", "aumenta"): ("controles médicos",
                         "La edad no se puede cambiar; los controles periódicos son lo más útil."),
    ("sex", "aumenta"): ("controles médicos",
                         "Este factor aumenta el riesgo; los controles periódicos son especialmente importantes."),
}


# Qué hace: toma las reglas que coinciden con los factores, en su orden, sin repetir texto.
# Devuelve: hasta MAX_ITEMS consejos de respaldo.
def rule_items(request: AdviceRequest) -> list[AdviceItem]:
    items: list[AdviceItem] = []
    seen_texts: set[str] = set()
    for factor in request.factores:
        rule = ADVICE_RULES.get((factor.variable, factor.direccion))
        if rule is None:
            continue
        area, text = rule
        if text in seen_texts:
            continue
        seen_texts.add(text)
        items.append(AdviceItem(area=area, texto=text))
        if len(items) == MAX_ITEMS:
            break
    return items


# Qué hace: arma el texto que se envía a Gemini, con factores en lenguaje humano y sin valores.
# Devuelve: el prompt en español, que pide una respuesta en JSON.
def build_prompt(request: AdviceRequest) -> str:
    factors = [
        f"- {FEATURE_LABELS.get(f.variable, f.variable)}: {'aumenta' if f.direccion == 'aumenta' else 'disminuye'} el riesgo"
        for f in request.factores
    ]
    return (
        "Eres un asistente de prevención cardiovascular. Escribe en español.\n"
        "Factores de riesgo identificados (sin valores exactos):\n"
        + "\n".join(factors)
        + "\n\nEscribe hasta 3 consejos generales. Cada consejo pertenece a una de estas áreas: "
        "alimentación, actividad física, controles médicos.\n"
        "Está prohibido diagnosticar, mencionar cifras, recomendar medicamentos o cambiar tratamientos.\n"
        'Responde solo con JSON con esta forma: {"items": [{"area": "...", "texto": "..."}]}'
    )


# Qué hace: revisa que la respuesta de Gemini tenga la forma y el contenido esperados.
# Devuelve: la lista validada de consejos. Lanza ValueError si algo no cumple.
def parse_gemini_items(text: str) -> list[AdviceItem]:
    data = json.loads(text)
    raw_items = data.get("items")
    if not isinstance(raw_items, list) or not raw_items:
        raise ValueError("Gemini no devolvió consejos")

    items: list[AdviceItem] = []
    for raw in raw_items[:MAX_ITEMS]:
        area = raw.get("area")
        texto = raw.get("texto")
        if area not in ALLOWED_AREAS:
            raise ValueError(f"Área no permitida: {area!r}")
        if not isinstance(texto, str) or not texto.strip() or len(texto) > MAX_TEXT_LENGTH:
            raise ValueError("Texto de consejo inválido")
        items.append(AdviceItem(area=area, texto=texto.strip()))
    return items


# Qué hace: llama a la API de Gemini con el prompt y devuelve el texto generado.
# Devuelve: el texto de la respuesta. Lanza httpx.HTTPError si la llamada falla.
def call_gemini(api_key: str, model: str, prompt: str, timeout: float) -> str:
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
    response = httpx.post(
        url,
        headers={"x-goog-api-key": api_key},
        json={
            "contents": [{"parts": [{"text": prompt}]}],
            "generationConfig": {"responseMimeType": "application/json"},
        },
        timeout=timeout,
    )
    response.raise_for_status()
    return response.json()["candidates"][0]["content"]["parts"][0]["text"]


# Qué hace: genera los consejos con Gemini si hay clave y la respuesta es válida; si no, usa reglas.
# Devuelve: un AdviceOut con la fuente usada y siempre el aviso combinado. No registra datos del usuario.
def build_advice(
    request: AdviceRequest,
    api_key: str | None = None,
    model: str = "gemini-2.5-flash",
    timeout: float = 10.0,
) -> AdviceOut:
    if not request.factores:
        return AdviceOut(fuente="reglas", aviso=AVISO, items=[])

    if api_key:
        try:
            text = call_gemini(api_key, model, build_prompt(request), timeout)
            items = parse_gemini_items(text)
            return AdviceOut(fuente="gemini", aviso=AVISO, items=items)
        except (httpx.HTTPError, KeyError, IndexError, TypeError, ValueError):
            # Cualquier fallo de red, de formato o de contenido usa el respaldo local.
            pass

    return AdviceOut(fuente="reglas", aviso=AVISO, items=rule_items(request))
