"""Historial y gráficas. Requieren cuenta y solo muestran datos de perfiles propios."""

from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User
from app.services import historial as historial_service

router = APIRouter(prefix="/v1", tags=["historial"])


def _not_found() -> HTTPException:
    return HTTPException(status_code=404, detail="Perfil no encontrado.")


# Qué hace: lista las evaluaciones de un perfil propio, en orden cronológico, con sus factores.
# Devuelve: la lista de evaluaciones dentro del rango de fechas indicado.
@router.get("/historial")
def get_history(
    perfil_id: str,
    desde: datetime | None = None,
    hasta: datetime | None = None,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> list[dict]:
    result = historial_service.history(session, user, perfil_id, desde, hasta)
    if result is None:
        raise _not_found()
    return result


# Qué hace: compara dos evaluaciones propias. Muestra la diferencia de riesgo y las variables que cambiaron.
# Devuelve: la comparación, o 404 si alguna evaluación no existe o no es tuya.
@router.get("/historial/comparar")
def compare(
    a: str,
    b: str,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    result = historial_service.compare(session, user, a, b)
    if result is None:
        raise HTTPException(status_code=404, detail="Evaluación no encontrada.")
    return result


# Qué hace: serie de probabilidad de riesgo en el tiempo, para la gráfica de evolución.
# Devuelve: puntos {fecha, probabilidad} en orden cronológico.
@router.get("/graficas/riesgo")
def risk(
    perfil_id: str,
    desde: datetime | None = None,
    hasta: datetime | None = None,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> list[dict]:
    result = historial_service.risk_series(session, user, perfil_id, desde, hasta)
    if result is None:
        raise _not_found()
    return result


# Qué hace: serie en el tiempo de una o más variables clínicas, separadas por coma.
# Devuelve: para cada variable, sus valores {fecha, valor}. 422 si el nombre no existe.
@router.get("/graficas/variables")
def variables(
    perfil_id: str,
    variables: str = Query(default="chol,trestbps,thalach", description="Separadas por coma"),
    desde: datetime | None = None,
    hasta: datetime | None = None,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    names = [name.strip() for name in variables.split(",") if name.strip()]
    try:
        result = historial_service.variable_series(session, user, perfil_id, names, desde, hasta)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error))
    if result is None:
        raise _not_found()
    return result


# Qué hace: cuenta cuántas evaluaciones hay en cada categoría de riesgo.
# Devuelve: un diccionario categoría -> cantidad.
@router.get("/graficas/distribucion")
def distribucion(
    perfil_id: str,
    desde: datetime | None = None,
    hasta: datetime | None = None,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    result = historial_service.distribution(session, user, perfil_id, desde, hasta)
    if result is None:
        raise _not_found()
    return result
