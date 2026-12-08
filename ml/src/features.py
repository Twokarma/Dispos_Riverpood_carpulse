"""Lista única de variables del modelo.

El entrenamiento (ml/) y la API (api/) leen esta lista. No duplicar los nombres
en otro lugar: si cambia aquí, cambia el artefacto y la versión del modelo.
"""

# Variables de chequeo rutinario que el formulario puede pedir (RF-3).
# Se excluyen restecg, oldpeak, slope, ca y thal: no están en un chequeo rutinario.
FEATURES: list[str] = [
    "age",
    "sex",
    "cp",
    "trestbps",
    "chol",
    "fbs",
    "thalach",
    "exang",
]

# Etiqueta tal como viene en el CSV. OJO: en esta versión (Kaggle) está invertida:
# target = 1 significa SIN enfermedad y target = 0 significa CON enfermedad.
# Evidencia: sección 3 de `python eda.py`, resumida en ml/reports/resumen.md.
# Las 13 variables del dataset. Solo para análisis y comparación de experimentos;
# el modelo usa FEATURES.
ALL_FEATURES: list[str] = [
    "age", "sex", "cp", "trestbps", "chol", "fbs", "restecg",
    "thalach", "exang", "oldpeak", "slope", "ca", "thal",
]

TARGET: str = "target"

# Etiqueta que usa el modelo: 1 = presencia de enfermedad coronaria.
# Se calcula como 1 - target en data.add_disease_label().
DISEASE: str = "enfermedad"

# Rangos válidos. Son los que valida la API y la base local.
# Se fijan con el dataset y deben coincidir con GET /v1/model.
RANGES: dict[str, tuple[int, int]] = {
    "age": (18, 100),
    "sex": (0, 1),
    "cp": (0, 3),
    "trestbps": (80, 250),
    "chol": (100, 600),
    "fbs": (0, 1),
    "thalach": (60, 220),
    "exang": (0, 1),
}
