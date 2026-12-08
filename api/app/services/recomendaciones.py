"""Recomendaciones personalizadas por perfil, con Gemini cuando hay consentimiento y clave.

Los factores salen de la base del servidor, no de la app. A Gemini solo llegan etiquetas
y direcciones. Nada de lo generado se guarda: se calcula cada vez que se pide.
"""

from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import settings
from app.models.clinico import Evaluacion, Perfil
from app.models.user import User
from app.schemas.advice import AdviceRequest, FactorIn
from app.services.advisor import build_advice


# Qué hace: busca un perfil propio y activo.
# Devuelve: el Perfil, o None si no existe, no es del usuario o está eliminado.
def _owned_profile(session: Session, user: User, perfil_id: str) -> Perfil | None:
    perfil = session.get(Perfil, perfil_id)
    if perfil is None or perfil.usuario_id != user.id or perfil.eliminado:
        return None
    return perfil


# Qué hace: toma los factores que aumentan el riesgo de la última evaluación activa del perfil.
# Devuelve: la lista de factores (variable y dirección), sin valores exactos. Vacía si no hay evaluaciones.
def _risk_factors(session: Session, perfil_id: str) -> list[FactorIn]:
    last = session.scalars(
        select(Evaluacion)
        .where(Evaluacion.perfil_id == perfil_id, Evaluacion.eliminado.is_(False))
        .order_by(Evaluacion.creado_en.desc())
        .limit(1)
    ).one_or_none()
    if last is None:
        return []
    return [
        FactorIn(variable=f.variable, direccion="aumenta")
        for f in last.factores
        if f.direccion == "aumenta"
    ]


# Qué hace: genera las recomendaciones de un perfil propio. Usa Gemini si hay clave; si no, reglas.
# Devuelve: un diccionario con la fuente, los consejos y el aviso. None si el perfil no es del usuario.
def recommendations(session: Session, user: User, perfil_id: str) -> dict | None:
    if _owned_profile(session, user, perfil_id) is None:
        return None
    request = AdviceRequest(factores=_risk_factors(session, perfil_id))
    result = build_advice(
        request,
        api_key=settings.gemini_api_key,
        model=settings.gemini_model,
        timeout=settings.gemini_timeout_seconds,
    )
    return result.model_dump()
