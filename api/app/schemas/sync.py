"""Formas de los datos que el dispositivo envía en /v1/sync/push."""

from __future__ import annotations

from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, Field

from app.schemas.patient import Direction


class PerfilIn(BaseModel):
    id: str = Field(min_length=36, max_length=36)
    alias: str | None = Field(default=None, max_length=100)
    fecha_nacimiento: date
    sexo: Literal[0, 1]
    actualizado_en: datetime
    eliminado: bool = False


class ConsultaIn(BaseModel):
    id: str = Field(min_length=36, max_length=36)
    perfil_id: str = Field(min_length=36, max_length=36)
    fecha: date
    profesional: str | None = Field(default=None, max_length=200)
    motivo: str | None = Field(default=None, max_length=300)
    notas: str | None = Field(default=None, max_length=2000)
    actualizado_en: datetime
    eliminado: bool = False


class FactorIn(BaseModel):
    variable: Literal["age", "sex", "cp", "trestbps", "chol", "fbs", "thalach", "exang"]
    valor_shap: float
    direccion: Direction
    orden: int = Field(ge=1)


class EvaluacionIn(BaseModel):
    id: str = Field(min_length=36, max_length=36)
    perfil_id: str = Field(min_length=36, max_length=36)
    consulta_id: str | None = Field(default=None, min_length=36, max_length=36)
    creado_en: datetime
    actualizado_en: datetime
    eliminado: bool = False

    edad: int = Field(ge=18, le=100)
    sexo: Literal[0, 1]
    cp: int = Field(ge=0, le=3)
    trestbps: int = Field(ge=80, le=250)
    chol: int = Field(ge=100, le=600)
    fbs: Literal[0, 1]
    thalach: int = Field(ge=60, le=220)
    exang: Literal[0, 1]
    probabilidad: float = Field(ge=0, le=1)
    categoria: Literal["bajo", "moderado", "elevado"]
    version_modelo: str = Field(max_length=50)
    factores: list[FactorIn] = Field(default_factory=list, max_length=8)


class SyncPush(BaseModel):
    perfiles: list[PerfilIn] = Field(default_factory=list, max_length=500)
    consultas: list[ConsultaIn] = Field(default_factory=list, max_length=500)
    evaluaciones: list[EvaluacionIn] = Field(default_factory=list, max_length=500)
