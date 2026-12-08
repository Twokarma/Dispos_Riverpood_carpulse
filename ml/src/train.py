"""Entrena y compara los modelos de riesgo, y exporta el ganador para la API.

Qué hace, en orden:
    1. Aparta el 20 % de los datos como prueba. Esa parte no se usa para elegir.
    2. Compara dos modelos con validación cruzada sobre el 80 % restante:
         - random_forest: modelo base
         - xgboost: modelo que intenta mejorar al base
    3. Elige el de mayor AUC y lo evalúa una sola vez en la prueba.
    4. Reentrena el elegido con todos los registros y lo guarda en api/artifacts/.

Ejecutar desde ml/src:
    python train.py
"""

from __future__ import annotations

import json
import platform
from datetime import date
from pathlib import Path

import joblib
import pandas as pd
import sklearn
import xgboost
from sklearn.calibration import CalibratedClassifierCV
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import brier_score_loss, recall_score, roc_auc_score
from sklearn.model_selection import StratifiedKFold, cross_val_predict, train_test_split
from xgboost import XGBClassifier

from data import load_unique
from features import DISEASE, FEATURES, RANGES

SEED = 42
TEST_SIZE = 0.20
N_SPLITS = 5
N_REPEATS = 5

# Umbrales de categoría. Son provisionales: los valida el equipo clínico.
MODERATE_CUT = 0.20
HIGH_CUT = 0.50

ARTIFACT_DIR = Path(__file__).resolve().parent.parent.parent / "api" / "artifacts"


# Modelos

# Qué hace: crea el modelo base, un bosque de árboles independientes.
# Devuelve: un RandomForestClassifier sin entrenar.
def make_random_forest() -> RandomForestClassifier:
    return RandomForestClassifier(n_estimators=500, min_samples_leaf=3, random_state=SEED)


# Qué hace: crea el modelo XGBoost, con parámetros conservadores para pocos datos.
# No busca hiperparámetros automáticamente, para no ajustarlo a la validación.
# Devuelve: un XGBClassifier sin entrenar.
def make_xgboost() -> XGBClassifier:
    return XGBClassifier(
        n_estimators=200,
        max_depth=3,
        learning_rate=0.05,
        subsample=0.8,
        colsample_bytree=0.8,
        eval_metric="logloss",
        random_state=SEED,
    )


MODEL_FACTORIES = {"random_forest": make_random_forest, "xgboost": make_xgboost}


# Qué hace: envuelve el modelo elegido con un calibrador Platt, para que sus
# probabilidades sean más fiables como porcentaje.
# Devuelve: un CalibratedClassifierCV listo para entrenar.
def make_calibrated(name: str) -> CalibratedClassifierCV:
    base = MODEL_FACTORIES[name]()
    return CalibratedClassifierCV(base, method="sigmoid", cv=N_SPLITS, ensemble=False)


# Métricas

# Qué hace: convierte una probabilidad en una categoría de riesgo.
# Devuelve: "bajo", "moderado" o "elevado".
def category(probability: float) -> str:
    if probability < MODERATE_CUT:
        return "bajo"
    if probability < HIGH_CUT:
        return "moderado"
    return "elevado"


# Qué hace: calcula las métricas de una partición de validación.
# Devuelve: un diccionario con AUC, Brier, sensibilidad y especificidad.
def score(y_true, proba) -> dict[str, float]:
    return {
        "auc": roc_auc_score(y_true, proba),
        "brier": brier_score_loss(y_true, proba),
        "sensibilidad_elevado": recall_score(y_true, proba >= HIGH_CUT),
        "sensibilidad_desde_moderado": recall_score(y_true, proba >= MODERATE_CUT),
        "especificidad_elevado": recall_score(1 - y_true, proba < HIGH_CUT),
    }


# Qué hace: evalúa un modelo con validación cruzada repetida, 5 pliegues y 5 repeticiones.
# Devuelve: una tabla con una fila de métricas por repetición.
def cross_validate(name: str, X: pd.DataFrame, y) -> pd.DataFrame:
    rows = []
    for repeat in range(N_REPEATS):
        folds = StratifiedKFold(n_splits=N_SPLITS, shuffle=True, random_state=SEED + repeat)
        proba = cross_val_predict(make_calibrated(name), X, y, cv=folds, method="predict_proba")[:, 1]
        rows.append(score(y, proba))
    return pd.DataFrame(rows)


# Qué hace: elige el modelo con mayor AUC medio. En empate gana el primero (Random Forest).
# Devuelve: el nombre del modelo elegido.
def choose_model(cv_by_model: dict[str, pd.DataFrame]) -> str:
    return max(cv_by_model, key=lambda name: cv_by_model[name]["auc"].mean())


# Explicación y exportación

# Qué hace: describe cómo debe la API explicar el resultado de este modelo.
# Devuelve: el método de SHAP a usar y los parámetros del calibrador.
def explanation_info(name: str, model: CalibratedClassifierCV) -> dict:
    calibrator = model.calibrated_classifiers_[0].calibrators[0]
    if name == "xgboost":
        method = "SHAP TreeExplainer sobre el margen (log-odds) del modelo base; exacta"
    else:
        method = "SHAP TreeExplainer sobre la probabilidad base sin calibrar; aproximada"
    return {
        "metodo": method,
        "calibrador": {"a": float(calibrator.a_), "b": float(calibrator.b_)},
    }


# Qué hace: arma el diccionario que se guarda como metadata.json del artefacto.
# Devuelve: un diccionario con modelo, variables, rangos, métricas y limitaciones.
def build_metadata(name: str, model: CalibratedClassifierCV, n_rows: int,
                   cv_table: pd.DataFrame, test_scores: dict[str, float]) -> dict:
    return {
        "version": f"{name}-v1",
        "modelo": name,
        "entrenado_en": date.today().isoformat(),
        "etiqueta": "enfermedad: 1 = con enfermedad coronaria, 0 = sin enfermedad",
        "registros": n_rows,
        "variables": FEATURES,
        "rangos": {c: list(RANGES[c]) for c in FEATURES},
        "categorias": {
            "bajo": f"< {MODERATE_CUT}",
            "moderado": f"[{MODERATE_CUT}, {HIGH_CUT})",
            "elevado": f">= {HIGH_CUT}",
            "estado": "provisional",
        },
        "umbrales": {"moderado": MODERATE_CUT, "elevado": HIGH_CUT},
        "validacion_cruzada_media": cv_table.mean().round(4).to_dict(),
        "validacion_cruzada_desviacion": cv_table.std().round(4).to_dict(),
        "prueba_20_por_ciento": {k: round(v, 4) for k, v in test_scores.items()},
        "explicacion": explanation_info(name, model),
        "limitaciones": [
            "302 registros de Cleveland (UCI), hospitales de los años 80.",
            "68 % de los registros son hombres; el rendimiento es menor en hombres y en mayores de 55 años.",
            "Herramienta educativa y preventiva; no es un diagnóstico.",
        ],
        "entorno": {
            "scikit_learn": sklearn.__version__,
            "xgboost": xgboost.__version__,
            "python": platform.python_version(),
        },
    }


# Qué hace: guarda el modelo (.joblib) y su metadata.json en api/artifacts/.
# Devuelve: nada; deja los archivos escritos en disco.
def save_artifact(name: str, final_model: CalibratedClassifierCV, metadata: dict) -> None:
    ARTIFACT_DIR.mkdir(parents=True, exist_ok=True)
    joblib.dump(final_model, ARTIFACT_DIR / f"{name}-v1.joblib")
    (ARTIFACT_DIR / "metadata.json").write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2), encoding="utf-8"
    )


# Flujo principal

# Qué hace: imprime en consola la comparación de modelos, con media ± desviación.
# Devuelve: nada; solo muestra la tabla.
def print_comparison(cv_by_model: dict[str, pd.DataFrame]) -> None:
    table = pd.DataFrame({
        name: {m: f"{t[m].mean():.3f} ± {t[m].std():.3f}" for m in t.columns}
        for name, t in cv_by_model.items()
    })
    print("Validación cruzada sobre el 80 % (5 pliegues × 5 repeticiones):")
    print(table.to_string())


# Qué hace: ejecuta todo el flujo, desde separar los datos hasta guardar el artefacto.
# Devuelve: nada; imprime los resultados y deja el artefacto en api/artifacts/.
def run() -> None:
    df = load_unique()
    X = df[FEATURES]
    y = df[DISEASE].to_numpy()
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=TEST_SIZE, stratify=y, random_state=SEED
    )

    cv_by_model = {name: cross_validate(name, X_train, y_train) for name in MODEL_FACTORIES}
    print_comparison(cv_by_model)

    chosen = choose_model(cv_by_model)
    test_model = make_calibrated(chosen).fit(X_train, y_train)
    test_scores = score(y_test, test_model.predict_proba(X_test)[:, 1])
    print(f"\nModelo elegido: {chosen}")
    print("Prueba (20 %, evaluada una sola vez):", {k: round(v, 3) for k, v in test_scores.items()})

    final_model = make_calibrated(chosen).fit(X, y)
    metadata = build_metadata(chosen, final_model, len(df), cv_by_model[chosen], test_scores)
    save_artifact(chosen, final_model, metadata)
    print(f"\nArtefacto guardado en: {ARTIFACT_DIR / (chosen + '-v1.joblib')}")


if __name__ == "__main__":
    run()
