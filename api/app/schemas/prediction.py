"""Respuesta de /v1/predict."""

from pydantic import BaseModel

from app.schemas.patient import Direction


class Factor(BaseModel):
    """Cuánto influyó una variable en el resultado."""

    variable: str        # nombre técnico, p. ej. "chol"
    etiqueta: str        # nombre para el usuario, p. ej. "Colesterol"
    impacto: float       # contribución aproximada en probabilidad; positivo = sube el riesgo
    direccion: Direction


class PredictionOut(BaseModel):
    probability: float
    categoria: str
    model_version: str
    factores: list[Factor]
    nota_explicacion: str
