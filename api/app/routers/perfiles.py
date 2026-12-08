"""Perfiles: guía de preguntas y recomendaciones personalizadas, por perfil propio."""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User
from app.services import consentimientos as consent_service
from app.services import recomendaciones as recomendaciones_service
from app.services import reportes as reportes_service

router = APIRouter(prefix="/v1/perfiles", tags=["perfiles"])


# Qué hace: genera la guía de preguntas para la consulta, a partir de la última evaluación del perfil.
# Devuelve: las preguntas y el aviso. Responde 404 si el perfil no existe o no es tuyo.
@router.get("/{perfil_id}/guia")
def guia(
    perfil_id: str,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    result = reportes_service.guia_para_perfil(session, user, perfil_id)
    if result is None:
        raise HTTPException(status_code=404, detail="Perfil no encontrado.")
    return result


# Qué hace: genera recomendaciones personalizadas con Gemini (o reglas si no hay clave).
# Requiere el consentimiento de Gemini. Nada de lo generado se guarda.
# Devuelve: la fuente, los consejos y el aviso. 403 sin consentimiento, 404 si el perfil no es tuyo.
@router.post("/{perfil_id}/recomendaciones")
def recomendaciones(
    perfil_id: str,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    consent_service.require(session, user, "gemini")
    result = recomendaciones_service.recommendations(session, user, perfil_id)
    if result is None:
        raise HTTPException(status_code=404, detail="Perfil no encontrado.")
    return result
