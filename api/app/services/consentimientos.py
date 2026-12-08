"""Consentimientos: versiones vigentes, registro y comprobación antes de usar una función."""

from __future__ import annotations

from datetime import timedelta

from fastapi import HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.consentimiento import Consentimiento
from app.models.user import User
from app.time_utils import utc_now

# Versión vigente de cada texto de consentimiento. Si cambia, el usuario debe volver a aceptarlo.
CURRENT_VERSIONS = {
    "sincronizacion": "1.0",
    "compartir_reporte": "1.0",
    "gemini": "1.0",
}


# Qué hace: indica si el usuario tiene vigente el consentimiento de un tipo.
# Devuelve: True si la última decisión es aceptar y la versión es la vigente.
def is_active(session: Session, user: User, tipo: str) -> bool:
    latest = session.scalars(
        select(Consentimiento)
        .where(Consentimiento.usuario_id == user.id, Consentimiento.tipo == tipo)
        .order_by(Consentimiento.registrado_en.desc(), Consentimiento.id.desc())
        .limit(1)
    ).one_or_none()
    return (
        latest is not None
        and latest.aceptado
        and latest.version == CURRENT_VERSIONS.get(tipo)
    )


# Qué hace: exige un consentimiento vigente antes de ejecutar una función. Si falta, responde 403.
# Devuelve: nada si el consentimiento está vigente.
def require(session: Session, user: User, tipo: str) -> None:
    if not is_active(session, user, tipo):
        raise HTTPException(
            status_code=403,
            detail=f"Falta el consentimiento vigente: {tipo}. Acéptalo en /v1/consentimientos.",
        )


# Qué hace: registra la decisión del usuario sobre un tipo de consentimiento.
# Devuelve: el registro creado. Rechaza tipos desconocidos y versiones que no están vigentes.
def record(session: Session, user: User, tipo: str, version: str, aceptado: bool) -> Consentimiento:
    if tipo not in CURRENT_VERSIONS:
        raise ValueError("tipo desconocido")
    if version != CURRENT_VERSIONS[tipo]:
        raise ValueError("versión no vigente")

    # Cada decisión debe quedar estrictamente después de la anterior. Si el reloj devuelve
    # la misma marca de tiempo (pasa en Windows), la nueva se adelanta un microsegundo;
    # así la última decisión siempre gana y no depende del orden aleatorio de los IDs.
    last = session.scalars(
        select(Consentimiento.registrado_en)
        .where(Consentimiento.usuario_id == user.id, Consentimiento.tipo == tipo)
        .order_by(Consentimiento.registrado_en.desc())
        .limit(1)
    ).one_or_none()
    when = utc_now()
    if last is not None and when <= last:
        when = last + timedelta(microseconds=1)

    row = Consentimiento(usuario_id=user.id, tipo=tipo, version=version, aceptado=aceptado,
                         registrado_en=when)
    session.add(row)
    session.commit()
    session.refresh(row)
    return row


# Qué hace: resume el estado actual de cada consentimiento del usuario.
# Devuelve: un diccionario tipo -> {vigente, version_aceptada, version_vigente}.
def status(session: Session, user: User) -> dict:
    return {
        tipo: {
            "vigente": is_active(session, user, tipo),
            "version_vigente": version,
        }
        for tipo, version in CURRENT_VERSIONS.items()
    }
