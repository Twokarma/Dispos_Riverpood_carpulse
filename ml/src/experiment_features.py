"""Experimento: modelo con 8 variables de chequeo contra 13 variables clínicas.

Ambos conjuntos usan la misma validación: 5 pliegues estratificados repetidos
5 veces con semillas fijas. Se reporta el rendimiento global y por subgrupos
(sexo y edad), para ver si el modelo funciona igual en cada grupo.

Imprime la tabla en consola y no escribe archivos. Los hallazgos se resumen en
ml/reports/resumen.md.

Ejecutar desde ml/src:
    python experiment_features.py
"""

from __future__ import annotations

import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.impute import SimpleImputer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import brier_score_loss, recall_score, roc_auc_score
from sklearn.model_selection import StratifiedKFold, cross_val_predict
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

from data import load_unique
from features import ALL_FEATURES, DISEASE, FEATURES

SEED = 42
N_SPLITS = 5
N_REPEATS = 5
THRESHOLD = 0.5  # umbral de clasificación para sensibilidad y especificidad

FEATURE_SETS = {
    "8_variables_rutinarias": FEATURES,
    "13_variables_completo": ALL_FEATURES,
}


def prepare(df: pd.DataFrame, columns: list[str]) -> pd.DataFrame:
    """Selecciona columnas y marca los códigos inválidos como faltantes.

    ca = 4 y thal = 0 no están en la documentación UCI (ver eda.py, sección 10), así que
    se tratan como faltantes y el imputador los rellena dentro de cada pliegue.
    """
    x = df[columns].copy()
    if "ca" in x:
        x["ca"] = x["ca"].where(x["ca"] <= 3)
    if "thal" in x:
        x["thal"] = x["thal"].where(x["thal"] > 0)
    return x


def make_models() -> dict[str, object]:
    """Modelos a comparar. Todos reciben el mismo preprocesamiento de imputación."""
    return {
        "regresion_logistica": make_pipeline(
            SimpleImputer(strategy="median"),
            StandardScaler(),
            LogisticRegression(max_iter=2000),
        ),
        "random_forest": make_pipeline(
            SimpleImputer(strategy="median"),
            RandomForestClassifier(n_estimators=500, min_samples_leaf=3, random_state=SEED),
        ),
    }


def subgroup_masks(df: pd.DataFrame) -> dict[str, np.ndarray]:
    """Máscaras booleanas de los subgrupos que se reportan."""
    return {
        "mujeres": (df["sex"] == 0).to_numpy(),
        "hombres": (df["sex"] == 1).to_numpy(),
        "menores_55": (df["age"] < 55).to_numpy(),
        "55_o_mas": (df["age"] >= 55).to_numpy(),
    }


def metrics_for(y: np.ndarray, proba: np.ndarray, masks: dict[str, np.ndarray]) -> dict[str, float]:
    """Métricas globales y por subgrupo a partir de probabilidades de validación."""
    pred = proba >= THRESHOLD
    result = {
        "auc": roc_auc_score(y, proba),
        "brier": brier_score_loss(y, proba),
        "sensibilidad": recall_score(y, pred),
        "especificidad": recall_score(1 - y, ~pred),
    }
    for name, mask in masks.items():
        # El AUC necesita ambas clases; si un subgrupo no las tiene, queda NaN.
        if len(np.unique(y[mask])) == 2:
            result[f"auc_{name}"] = roc_auc_score(y[mask], proba[mask])
        else:
            result[f"auc_{name}"] = np.nan
    return result


def evaluate(df: pd.DataFrame, columns: list[str], model) -> pd.DataFrame:
    """Una fila por repetición de la validación cruzada."""
    x = prepare(df, columns)
    y = df[DISEASE].to_numpy()
    masks = subgroup_masks(df)
    rows = []
    for repeat in range(N_REPEATS):
        cv = StratifiedKFold(n_splits=N_SPLITS, shuffle=True, random_state=SEED + repeat)
        proba = cross_val_predict(model, x, y, cv=cv, method="predict_proba")[:, 1]
        rows.append(metrics_for(y, proba, masks))
    return pd.DataFrame(rows)


def run_experiment(df: pd.DataFrame) -> pd.DataFrame:
    """Compara todos los conjuntos de variables y modelos.

    Devuelve media y desviación de cada métrica sobre las repeticiones.
    """
    summary = []
    for set_name, columns in FEATURE_SETS.items():
        for model_name, model in make_models().items():
            runs = evaluate(df, columns, model)
            for metric in runs.columns:
                summary.append({
                    "conjunto": set_name,
                    "modelo": model_name,
                    "metrica": metric,
                    "media": round(runs[metric].mean(), 4),
                    "desviacion": round(runs[metric].std(), 4),
                })
    return pd.DataFrame(summary)


def run() -> None:
    """Imprime la tabla completa de métricas en consola. No escribe archivos."""
    results = run_experiment(load_unique())
    print(results.to_string(index=False))


if __name__ == "__main__":
    run()
