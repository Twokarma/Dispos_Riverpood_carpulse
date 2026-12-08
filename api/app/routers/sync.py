"""Sincronización entre dispositivos. Requiere cuenta de Google."""

from datetime import datetime

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User
from app.schemas.sync import SyncPush
from app.services import consentimientos as consent_service
from app.services import sync as sync_service

router = APIRouter(prefix="/v1/sync", tags=["sincronización"])


# Qué hace: recibe los cambios locales del dispositivo y los aplica en el servidor.
# Devuelve: cuántos se aplicaron y los IDs rechazados (de otra cuenta o inconsistentes).
@router.post("/push")
def push(
    body: SyncPush,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    consent_service.require(session, user, "sincronizacion")
    return sync_service.push(session, user, body)


# Qué hace: devuelve los cambios del servidor desde una fecha, incluidos los borrados.
# Devuelve: perfiles, consultas y evaluaciones modificados después de "desde".
@router.get("/pull")
def pull(
    desde: datetime | None = Query(default=None, description="Fecha ISO 8601; vacío = todo"),
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    consent_service.require(session, user, "sincronizacion")
    return sync_service.pull(session, user, desde)
