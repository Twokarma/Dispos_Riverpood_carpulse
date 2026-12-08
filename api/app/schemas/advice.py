"""Entrada y salida de /v1/advice. Solo recibe factores categorizados, nunca valores exactos."""

from typing import Literal

from pydantic import BaseModel

from app.schemas.patient import Direction


class FactorIn(BaseModel):
    variable: str
    direccion: Direction


class AdviceRequest(BaseModel):
    factores: list[FactorIn]


class AdviceItem(BaseModel):
    area: str   # "alimentación", "actividad física" o "controles médicos"
    texto: str


class AdviceOut(BaseModel):
    fuente: Literal["reglas", "gemini"]
    aviso: str  # advertencia general y advertencia del modelo; siempre presente
    items: list[AdviceItem]
