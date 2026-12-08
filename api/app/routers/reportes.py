"""Reportes compartidos con el médico.

Crear, listar y revocar requiere cuenta. Leer un reporte no requiere cuenta:
el enlace contiene un token secreto y expira.
"""

from fastapi import APIRouter, Depends, HTTPException, Response
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User
from app.services import consentimientos as consent_service
from app.services import reportes as reportes_service

router = APIRouter(prefix="/v1/reportes", tags=["reportes"])


class ReportCreate(BaseModel):
    perfil_id: str = Field(min_length=36, max_length=36)
    dias: int = Field(default=7, ge=1, le=30)


# Qué hace: crea un enlace de reporte compartido para un perfil propio.
# Devuelve: el token en claro, que solo se muestra esta vez, y su fecha de expiración.
@router.post("", status_code=201)
def create(
    body: ReportCreate,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    consent_service.require(session, user, "compartir_reporte")
    try:
        token, report = reportes_service.create_report(session, user, body.perfil_id, body.dias)
    except LookupError:
        raise HTTPException(status_code=404, detail="Perfil no encontrado.")
    return {"id": report.id, "token": token, "expira_en": report.expira_en.isoformat()}


# Qué hace: lista los reportes activos del usuario.
# Devuelve: una lista con id, perfil y expiración.
@router.get("")
def list_active(user: User = Depends(current_user), session: Session = Depends(get_session)) -> list[dict]:
    return reportes_service.list_reports(session, user)


# Qué hace: muestra cuándo se abrió cada uno de tus reportes compartidos.
# Devuelve: la lista de fechas de acceso, de la más reciente a la más antigua.
@router.get("/{report_id}/accesos")
def accesses(
    report_id: str,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    moments = reportes_service.list_accesses(session, user, report_id)
    if moments is None:
        raise HTTPException(status_code=404, detail="Reporte no encontrado.")
    return {"reporte_id": report_id, "veces_abierto": len(moments), "accesos": moments}


# Qué hace: revoca un reporte propio. Si no es suyo, responde 404 igual que si no existiera.
# Devuelve: 204 sin contenido.
@router.delete("/{report_id}", status_code=204)
def revoke(
    report_id: str,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> Response:
    if not reportes_service.revoke_report(session, user, report_id):
        raise HTTPException(status_code=404, detail="Reporte no encontrado.")
    return Response(status_code=204)


# Qué hace: muestra el reporte al médico a partir del token del enlace. No requiere cuenta.
# Devuelve: el reporte de solo lectura. Responde 404 si el token no existe, expiró o fue revocado.
@router.get("/publico/{token}")
def public_report(token: str, session: Session = Depends(get_session)) -> dict:
    report = reportes_service.read_public_report(session, token)
    if report is None:
        raise HTTPException(status_code=404, detail="El enlace no existe, expiró o fue revocado.")
    return report
