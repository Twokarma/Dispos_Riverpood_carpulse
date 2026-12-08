"""Análisis exploratorio (EDA) del dataset de enfermedad cardíaca.

Imprime el reporte en consola. No escribe archivos y no modifica el dataset.
Los hallazgos se resumen en ml/reports/resumen.md.

Ejecutar desde ml/src:
    python eda.py
"""

from __future__ import annotations

from itertools import combinations

import numpy as np
import pandas as pd
from scipy.stats import chi2, chi2_contingency, skew, spearmanr
from sklearn.feature_selection import mutual_info_classif
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import log_loss
from sklearn.preprocessing import StandardScaler

from data import load_raw, load_unique
from features import ALL_FEATURES, DISEASE, FEATURES, TARGET

RANDOM_STATE = 42
N_BOOTSTRAP = 200

CATEGORICAL = ["sex", "cp", "fbs", "restecg", "exang", "slope", "ca", "thal"]
NUMERIC = ["age", "trestbps", "chol", "thalach", "oldpeak"]

DOCUMENTED_VALUES = {
    "sex": {0, 1}, "cp": {0, 1, 2, 3}, "fbs": {0, 1}, "restecg": {0, 1, 2},
    "exang": {0, 1}, "slope": {0, 1, 2}, "ca": {0, 1, 2, 3}, "thal": {1, 2, 3},
}

# Dirección clínica esperada frente a la enfermedad: +1 aumenta el riesgo, -1 lo reduce.
# Es conocimiento clínico general, no un resultado de este dataset.
EXPECTED_DIRECTION = {
    "age": 1, "sex": 1, "trestbps": 1, "chol": 1, "fbs": 1,
    "exang": 1, "oldpeak": 1, "ca": 1, "thalach": -1,
}

AGE_BANDS = [0, 44, 54, 64, 120]
AGE_LABELS = ["<45", "45-54", "55-64", "65+"]

# Umbrales de decisión, en un solo lugar.
CORRELATION_THRESHOLD = 0.7
CRAMERS_V_THRESHOLD = 0.5
NEAR_CONSTANT_PCT = 95.0


# Duplicados y calidad (sobre el CSV original)

def duplicate_rows(raw: pd.DataFrame) -> pd.DataFrame:
    """Filas con al menos una copia exacta, con su posición en el CSV."""
    dup = raw[raw.duplicated(keep=False)]
    return dup.sort_values(list(raw.columns)).reset_index(names="fila_original")


def duplicate_columns(raw: pd.DataFrame) -> list[tuple[str, str]]:
    """Pares de columnas con exactamente los mismos valores."""
    cols = list(raw.columns)
    return [(a, b) for i, a in enumerate(cols) for b in cols[i + 1:] if raw[a].equals(raw[b])]


def quality_table(raw: pd.DataFrame) -> pd.DataFrame:
    """Tipo, faltantes y valores fuera de la documentación por columna."""
    rows = []
    for col in raw.columns:
        out = None
        if col in DOCUMENTED_VALUES:
            out = int((~raw[col].isin(DOCUMENTED_VALUES[col])).sum())
        rows.append({
            "columna": col,
            "tipo": str(raw[col].dtype),
            "faltantes": int(raw[col].isna().sum()),
            "valores_unicos": int(raw[col].nunique()),
            "fuera_de_documentacion": out,
        })
    return pd.DataFrame(rows)


# ---------------------------------------------------------------------------
# Varianza y atípicos
# ---------------------------------------------------------------------------

def variance_table(df: pd.DataFrame) -> pd.DataFrame:
    """Varianza, coeficiente de variación y peso del valor más frecuente.

    La varianza absoluta depende de la escala; por eso se reporta también el
    coeficiente de variación. Una columna casi constante aporta poca información.
    """
    rows = []
    for col in df.columns:
        s = df[col]
        mean = s.mean()
        top_share = s.value_counts(normalize=True).iloc[0] * 100
        rows.append({
            "columna": col,
            "varianza": round(s.var(), 3),
            "coef_variacion": round(s.std() / mean, 3) if mean else np.nan,
            "valor_frecuente_pct": round(top_share, 1),
            "casi_constante": top_share >= NEAR_CONSTANT_PCT,
        })
    return pd.DataFrame(rows)


def outlier_table(df: pd.DataFrame) -> pd.DataFrame:
    """Asimetría y atípicos con la regla de 1.5 × IQR."""
    rows = []
    for col in NUMERIC:
        q1, q3 = df[col].quantile([0.25, 0.75])
        iqr = q3 - q1
        outside = (df[col] < q1 - 1.5 * iqr) | (df[col] > q3 + 1.5 * iqr)
        rows.append({
            "columna": col,
            "minimo": df[col].min(),
            "maximo": df[col].max(),
            "asimetria": round(skew(df[col]), 3),
            "atipicos_iqr": int(outside.sum()),
        })
    return pd.DataFrame(rows)


# ---------------------------------------------------------------------------
# Dependencia entre variables
# ---------------------------------------------------------------------------

def numeric_correlations(df: pd.DataFrame) -> pd.DataFrame:
    """Spearman entre pares numéricos; marca los que superan el umbral."""
    corr = df[NUMERIC].corr(method="spearman")
    upper = corr.where(np.triu(np.ones(corr.shape, dtype=bool), k=1))
    pairs = upper.stack().reset_index()
    pairs.columns = ["variable_a", "variable_b", "spearman"]
    pairs["marcado"] = pairs["spearman"].abs() >= CORRELATION_THRESHOLD
    return pairs.sort_values("spearman", key=abs, ascending=False)


def cramers_v(first: pd.Series, second: pd.Series) -> tuple[float, float]:
    """V de Cramér y p-valor de chi² para dos categóricas."""
    table = pd.crosstab(first, second)
    if min(table.shape) < 2:
        return np.nan, np.nan
    chi2_stat, p_value, _, _ = chi2_contingency(table, correction=False)
    n = table.to_numpy().sum()
    return np.sqrt(chi2_stat / (n * (min(table.shape) - 1))), p_value


def categorical_associations(df: pd.DataFrame) -> pd.DataFrame:
    """V de Cramér para todos los pares de categóricas."""
    rows = []
    for i, first in enumerate(CATEGORICAL):
        for second in CATEGORICAL[i + 1:]:
            v, p = cramers_v(df[first], df[second])
            rows.append({
                "variable_a": first,
                "variable_b": second,
                "cramers_v": round(v, 3),
                "p_valor": round(p, 4),
                "marcado": v >= CRAMERS_V_THRESHOLD,
            })
    return pd.DataFrame(rows).sort_values("cramers_v", ascending=False)


# ---------------------------------------------------------------------------
# Relación con la enfermedad
# ---------------------------------------------------------------------------

def target_dependence(df: pd.DataFrame) -> pd.DataFrame:
    """Información mutua y Spearman con `enfermedad` para las 13 variables.

    Spearman positivo significa que la variable aumenta con la enfermedad.
    """
    mask = [c in CATEGORICAL for c in ALL_FEATURES]
    mi = mutual_info_classif(
        df[ALL_FEATURES], df[DISEASE],
        discrete_features=mask, random_state=RANDOM_STATE,
    )
    return pd.DataFrame({
        "variable": ALL_FEATURES,
        "informacion_mutua": np.round(mi, 4),
        "spearman_con_enfermedad": [
            round(df[c].corr(df[DISEASE], method="spearman"), 3) for c in ALL_FEATURES
        ],
        "en_modelo": [c in FEATURES for c in ALL_FEATURES],
    }).sort_values("informacion_mutua", ascending=False)


def mutual_info_stability(df: pd.DataFrame) -> pd.DataFrame:
    """Información mutua repetida con bootstrap, y frecuencia en el top 8."""
    rng = np.random.default_rng(RANDOM_STATE)
    mask = [c in CATEGORICAL for c in ALL_FEATURES]
    n = len(df)
    estimates = np.empty((N_BOOTSTRAP, len(ALL_FEATURES)))
    top8_hits = np.zeros(len(ALL_FEATURES))
    for b in range(N_BOOTSTRAP):
        sample = df.iloc[rng.integers(0, n, n)]
        mi = mutual_info_classif(
            sample[ALL_FEATURES], sample[DISEASE],
            discrete_features=mask, random_state=RANDOM_STATE,
        )
        estimates[b] = mi
        top8_hits[np.argsort(-mi)[:len(FEATURES)]] += 1
    return pd.DataFrame({
        "variable": ALL_FEATURES,
        "mi_media": estimates.mean(axis=0).round(4),
        "mi_p2_5": np.percentile(estimates, 2.5, axis=0).round(4),
        "mi_p97_5": np.percentile(estimates, 97.5, axis=0).round(4),
        "pct_en_top_8": (100 * top8_hits / N_BOOTSTRAP).round(1),
        "en_modelo": [c in FEATURES for c in ALL_FEATURES],
    }).sort_values("mi_media", ascending=False)


def disease_rate_by_group(df: pd.DataFrame) -> pd.DataFrame:
    """Casos y tasa de enfermedad por sexo y por banda de edad."""
    groups = [
        ("sexo", df["sex"].map({0: "mujer", 1: "hombre"})),
        ("edad", pd.cut(df["age"], AGE_BANDS, labels=AGE_LABELS).astype(str)),
    ]
    rows = []
    for tipo, labels in groups:
        for grupo in sorted(labels.unique()):
            sub = df[labels == grupo]
            rows.append({
                "tipo": tipo,
                "grupo": grupo,
                "registros": len(sub),
                "con_enfermedad": int(sub[DISEASE].sum()),
                "tasa_pct": round(100 * sub[DISEASE].mean(), 1),
            })
    return pd.DataFrame(rows)


def interaction_tests(df: pd.DataFrame) -> pd.DataFrame:
    """Prueba de razón de verosimilitud para cada producto de dos variables.

    Exploratoria y en la muestra. El p-valor se ajusta con Bonferroni.
    """
    z = pd.DataFrame(StandardScaler().fit_transform(df[FEATURES]), columns=FEATURES)
    y = df[DISEASE].to_numpy()
    n = len(y)
    # C muy grande = sin regularización práctica (evita la advertencia de penalty=None).
    base = LogisticRegression(C=1e6, max_iter=5000).fit(z, y)
    dev_base = 2 * n * log_loss(y, base.predict_proba(z)[:, 1])

    pairs = list(combinations(FEATURES, 2))
    rows = []
    for a, b in pairs:
        z_full = z.assign(interaccion=z[a] * z[b])
        full = LogisticRegression(C=1e6, max_iter=5000).fit(z_full, y)
        dev_full = 2 * n * log_loss(y, full.predict_proba(z_full)[:, 1])
        p_value = chi2.sf(dev_base - dev_full, df=1)
        rows.append({
            "variable_a": a,
            "variable_b": b,
            "p_valor": round(p_value, 4),
            "p_bonferroni": round(min(1.0, p_value * len(pairs)), 4),
        })
    return pd.DataFrame(rows).sort_values("p_valor")


# ---------------------------------------------------------------------------
# Códigos y consistencia de la etiqueta
# ---------------------------------------------------------------------------

def undocumented_codes(raw: pd.DataFrame) -> pd.DataFrame:
    """Valores que no aparecen en la documentación UCI, con su número de filas."""
    rows = []
    for col in ("ca", "thal"):
        for value, count in raw[col].value_counts().sort_index().items():
            if value not in DOCUMENTED_VALUES[col]:
                rows.append({"columna": col, "valor": int(value), "filas": int(count)})
    return pd.DataFrame(rows)


def label_consistency(df: pd.DataFrame) -> pd.DataFrame:
    """Compara la correlación con `target` con la dirección clínica esperada.

    Si target = 1 fuera enfermedad, las variables de riesgo deberían correlacionar
    positivamente con target. Si no, la etiqueta está invertida.
    """
    rows = []
    for col, expected in EXPECTED_DIRECTION.items():
        rho, _ = spearmanr(df[col], df[TARGET])
        rows.append({
            "variable": col,
            "direccion_clinica": "aumenta" if expected > 0 else "reduce",
            "spearman_con_target": round(rho, 3),
            "coincide_si_target_1_es_enfermedad": (1 if rho > 0 else -1) == expected,
        })
    return pd.DataFrame(rows)


# ---------------------------------------------------------------------------
# Reporte
# ---------------------------------------------------------------------------

def table_block(table: pd.DataFrame) -> list[str]:
    """Tabla como texto alineado dentro de un bloque de código de Markdown."""
    if table.empty:
        return ["Ninguna."]
    return ["```", table.to_string(index=False), "```"]


def label_conclusion(consistency: pd.DataFrame) -> str:
    agree = int(consistency["coincide_si_target_1_es_enfermedad"].sum())
    total = len(consistency)
    if agree <= total / 2:
        return (f"{total - agree} de {total} variables van en sentido contrario si target = 1 "
                "fuera enfermedad. **Conclusión: en este CSV target = 1 significa SIN enfermedad.** "
                "El modelo usa `enfermedad = 1 - target`.")
    return f"{agree} de {total} variables coinciden con target = 1 como enfermedad."


def build_report(raw: pd.DataFrame, df: pd.DataFrame) -> str:
    """Arma todo el resumen en Markdown, en el orden de las preguntas del EDA."""
    dup_rows = duplicate_rows(raw)
    dup_cols = duplicate_columns(raw)
    corr = numeric_correlations(df)
    cat = categorical_associations(df)
    consistency = label_consistency(df)

    lines = [
        "# EDA · resumen",
        "",
        "Generado por `ml/src/eda.py`. Solo mide; no modifica el dataset.",
        "",
        "## 1. Duplicados",
        f"- Registros en el CSV: {len(raw)}",
        f"- Filas con copia exacta: {len(dup_rows)}",
        f"- Columnas idénticas entre sí: {dup_cols if dup_cols else 'ninguna'}",
        f"- Registros tras eliminar duplicados: {len(df)}",
        *table_block(dup_rows),
        "",
        "## 2. Calidad de datos",
        *table_block(quality_table(raw)),
        "",
        "## 3. Etiqueta",
        label_conclusion(consistency),
        *table_block(consistency),
        "",
        "## 4. Varianza",
        *table_block(variance_table(df)),
        "",
        "## 5. Atípicos y asimetría (numéricas)",
        *table_block(outlier_table(df)),
        "",
        "## 6. Dependencia entre variables",
        f"Correlaciones de Spearman marcadas (|rho| ≥ {CORRELATION_THRESHOLD}):",
        *table_block(corr[corr["marcado"]]),
        f"Asociaciones categóricas marcadas (V de Cramér ≥ {CRAMERS_V_THRESHOLD}):",
        *table_block(cat[cat["marcado"]]),
        "Todas las asociaciones categóricas:",
        *table_block(cat),
        "",
        "## 7. Relación con la enfermedad",
        *table_block(target_dependence(df)),
        "Estabilidad de la información mutua (bootstrap):",
        *table_block(mutual_info_stability(df)),
        "",
        "## 8. Prevalencia por subgrupos",
        *table_block(disease_rate_by_group(df)),
        "",
        "## 9. Interacciones entre variables del modelo",
        "Exploratorio y en la muestra; p_bonferroni ajusta por los 28 pares.",
        *table_block(interaction_tests(df).head(10)),
        "",
        "## 10. Códigos fuera de la documentación",
        *table_block(undocumented_codes(raw)),
        "Tratamiento: se marcan como faltantes; el experimento los imputa dentro de cada pliegue.",
        "",
    ]
    return "\n".join(lines)


def run() -> None:
    """Imprime el reporte completo en consola. No escribe archivos."""
    print(build_report(load_raw(), load_unique()))


if __name__ == "__main__":
    run()
