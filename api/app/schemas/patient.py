"""Datos de entrada de un chequeo. Los rangos deben coincidir con metadata.json."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class PatientInput(BaseModel):
    """Variables de chequeo rutinario que el usuario ingresa en el formulario."""

    model_config = ConfigDict(extra="forbid")

    age: int = Field(ge=18, le=100, description="Edad en años")
    sex: int = Field(ge=0, le=1, description="1 = hombre, 0 = mujer")
    cp: int = Field(ge=0, le=3, description="Tipo de dolor torácico, 0 a 3")
    trestbps: int = Field(ge=80, le=250, description="Presión en reposo, mmHg")
    chol: int = Field(ge=100, le=600, description="Colesterol total, mg/dL")
    fbs: int = Field(ge=0, le=1, description="1 = glucosa en ayunas mayor a 120 mg/dL")
    thalach: int = Field(ge=60, le=220, description="Frecuencia cardíaca máxima, lpm")
    exang: int = Field(ge=0, le=1, description="1 = angina inducida por ejercicio")


# Dirección de un factor: si sube el riesgo o lo baja.
Direction = Literal["aumenta", "disminuye"]
