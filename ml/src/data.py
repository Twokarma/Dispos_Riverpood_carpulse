"""Carga, limpieza y validación del dataset de entrenamiento."""

from __future__ import annotations

from pathlib import Path

import pandas as pd

from features import DISEASE, FEATURES, RANGES, TARGET

RAW_PATH = Path(__file__).resolve().parent.parent / "data" / "raw" / "heart.csv"


def load_raw(path: Path = RAW_PATH) -> pd.DataFrame:
    """Lee el CSV original sin modificarlo."""
    return pd.read_csv(path)


def add_disease_label(df: pd.DataFrame) -> pd.DataFrame:
    """Agrega `enfermedad` = 1 - target. En este CSV, target = 1 es SIN enfermedad."""
    df = df.copy()
    df[DISEASE] = 1 - df[TARGET].astype(int)
    return df


def load_unique() -> pd.DataFrame:
    """CSV sin duplicados exactos y con la etiqueta `enfermedad`.

    Lo usan el EDA y los experimentos, que necesitan las 13 columnas.
    """
    return add_disease_label(load_raw().drop_duplicates().reset_index(drop=True))


def clean(df: pd.DataFrame) -> pd.DataFrame:
    """Elimina duplicados exactos y valida columnas y rangos.

    Lanza ValueError si falta una columna, hay valores faltantes o un valor
    cae fuera del rango permitido.
    """
    required = [*FEATURES, TARGET]
    missing_cols = [c for c in required if c not in df.columns]
    if missing_cols:
        raise ValueError(f"Faltan columnas: {missing_cols}")

    df = df[required].drop_duplicates().reset_index(drop=True)

    if df.isna().any().any():
        raise ValueError("Hay valores faltantes; revisar el CSV antes de entrenar.")

    for col, (lo, hi) in RANGES.items():
        bad = df[(df[col] < lo) | (df[col] > hi)]
        if not bad.empty:
            raise ValueError(f"{col} fuera de rango [{lo}, {hi}] en {len(bad)} filas")

    df[TARGET] = df[TARGET].astype(int)
    return add_disease_label(df)


if __name__ == "__main__":
    raw = load_raw()
    clean_df = clean(raw)
    print(f"registros originales: {len(raw)}")
    print(f"registros tras limpieza: {len(clean_df)}")
    print(f"duplicados eliminados: {len(raw) - len(clean_df)}")
    print("target (CSV, 1 = sin enfermedad):", clean_df[TARGET].value_counts().to_dict())
    print("enfermedad (modelo, 1 = con enfermedad):", clean_df[DISEASE].value_counts().to_dict())
