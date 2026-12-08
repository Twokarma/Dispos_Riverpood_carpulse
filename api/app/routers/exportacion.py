"""GET /v1/export: todos los datos del usuario autenticado, en un solo JSON."""

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User
from app.services import exportacion as export_service

router = APIRouter(prefix="/v1", tags=["cuenta"])


# Qué hace: exporta los datos del usuario para respaldo o para revisarlos.
# Devuelve: un JSON con perfiles, consultas, evaluaciones, consentimientos y reportes compartidos.
@router.get("/export")
def export(user: User = Depends(current_user), session: Session = Depends(get_session)) -> dict:
    return export_service.export_user_data(session, user)
