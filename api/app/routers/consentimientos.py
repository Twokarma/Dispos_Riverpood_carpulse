"""Consentimientos del usuario: ver el estado y aceptar o revocar cada uno."""

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User
from app.services import consentimientos as consent_service

router = APIRouter(prefix="/v1/consentimientos", tags=["consentimientos"])


class ConsentDecision(BaseModel):
    tipo: str = Field(description="sincronizacion, compartir_reporte o gemini")
    version: str = Field(description="Versión del texto que el usuario acepta o rechaza")
    aceptado: bool


# Qué hace: muestra qué consentimientos tiene vigentes el usuario.
# Devuelve: para cada tipo, si está vigente y cuál es la versión vigente.
@router.get("")
def get_status(user: User = Depends(current_user), session: Session = Depends(get_session)) -> dict:
    return consent_service.status(session, user)


# Qué hace: registra la decisión del usuario. Aceptar y revocar se guardan como filas nuevas.
# Devuelve: el estado actualizado de todos los consentimientos.
@router.post("", status_code=201)
def decide(
    body: ConsentDecision,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    try:
        consent_service.record(session, user, body.tipo, body.version, body.aceptado)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error))
    return consent_service.status(session, user)
