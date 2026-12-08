"""Carga el modelo y sus metadatos una sola vez, al arrancar la API."""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import joblib
import shap


@dataclass(frozen=True)
class LoadedModel:
    """Todo lo que la API necesita para predecir y explicar."""

    model: Any            # CalibratedClassifierCV: devuelve probabilidades calibradas
    explainer: Any        # shap.TreeExplainer sobre el modelo base
    metadata: dict        # contenido de metadata.json
    version: str          # p. ej. "random_forest-v1"


# Qué hace: lee el .joblib y el metadata.json del artefacto y prepara el explicador SHAP.
# Devuelve: un LoadedModel listo para predecir.
def load_model(artifact_dir: Path, name: str) -> LoadedModel:
    model = joblib.load(artifact_dir / f"{name}.joblib")
    metadata = json.loads((artifact_dir / "metadata.json").read_text(encoding="utf-8"))
    base_estimator = model.calibrated_classifiers_[0].estimator
    explainer = shap.TreeExplainer(base_estimator)
    return LoadedModel(model=model, explainer=explainer, metadata=metadata, version=name)
