"""Entrada para crear perfiles, consultas y evaluaciones directamente desde la API."""

from __future__ import annotations

from datetime import date
from typing import Literal

from pydantic import BaseModel, Field

from app.schemas.patient import PatientInput


class PerfilCreate(BaseModel):
    alias: str | None = Field(default=None, max_length=100)
    fecha_nacimiento: date
    sexo: Literal[0, 1]


class ConsultaCreate(BaseModel):
    perfil_id: str = Field(min_length=36, max_length=36)
    fecha: date
    profesional: str | None = Field(default=None, max_length=200)
    motivo: str | None = Field(default=None, max_length=300)
    notas: str | None = Field(default=None, max_length=2000)


class EvaluacionCreate(PatientInput):
    """Chequeo a evaluar. El servidor calcula la probabilidad y los factores."""

    perfil_id: str = Field(min_length=36, max_length=36)
    consulta_id: str | None = Field(default=None, min_length=36, max_length=36)
