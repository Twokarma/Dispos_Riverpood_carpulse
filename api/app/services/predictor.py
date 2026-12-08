"""Predicción de riesgo y explicación de cada resultado."""

from __future__ import annotations

import numpy as np
import pandas as pd

from app.inference.loader import LoadedModel
from app.schemas.prediction import Factor, PredictionOut

# Nombres para mostrar al usuario, en lugar de los nombres técnicos del dataset.
FEATURE_LABELS = {
    "age": "Edad",
    "sex": "Sexo",
    "cp": "Tipo de dolor torácico",
    "trestbps": "Presión en reposo",
    "chol": "Colesterol",
    "fbs": "Glucosa en ayunas",
    "thalach": "Frecuencia cardíaca máxima",
    "exang": "Angina de esfuerzo",
}

EXPLANATION_NOTE = (
    "Los impactos son aproximados: SHAP explica el Random Forest sin calibrar, "
    "y la probabilidad mostrada es la calibrada."
)


# Qué hace: extrae, para la clase "con enfermedad", el aporte de cada variable a la predicción.
# Devuelve: un arreglo con un número por variable.
def class1_shap_values(explainer, X: pd.DataFrame) -> np.ndarray:
    values = explainer.shap_values(X)
    if isinstance(values, list):
        return np.asarray(values[1])[0]
    array = np.asarray(values)
    if array.ndim == 3:
        return array[0, :, 1]
    return array[0]


# Qué hace: calcula la categoría de riesgo con los umbrales guardados en el artefacto.
# Devuelve: "bajo", "moderado" o "elevado".
def category_for(probability: float, umbrales: dict) -> str:
    if probability >= umbrales["elevado"]:
        return "elevado"
    if probability >= umbrales["moderado"]:
        return "moderado"
    return "bajo"


# Qué hace: calcula la probabilidad de un caso y el aporte de cada variable.
# Devuelve: un PredictionOut con probabilidad, categoría y factores ordenados por impacto.
def predict(loaded: LoadedModel, patient: dict) -> PredictionOut:
    variables = loaded.metadata["variables"]
    X = pd.DataFrame([patient])[variables]

    probability = float(loaded.model.predict_proba(X)[0, 1])
    impacts = class1_shap_values(loaded.explainer, X)

    factors = [
        Factor(
            variable=name,
            etiqueta=FEATURE_LABELS[name],
            impacto=round(float(impact), 4),
            direccion="aumenta" if impact > 0 else "disminuye",
        )
        for name, impact in zip(variables, impacts)
    ]
    factors.sort(key=lambda f: abs(f.impacto), reverse=True)

    return PredictionOut(
        probability=round(probability, 4),
        categoria=category_for(probability, loaded.metadata["umbrales"]),
        model_version=loaded.metadata["version"],
        factores=factors,
        nota_explicacion=EXPLANATION_NOTE,
    )
