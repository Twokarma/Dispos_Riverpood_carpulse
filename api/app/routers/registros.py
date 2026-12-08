"""Crear perfiles, consultas y evaluaciones desde la API. Requieren cuenta y consentimiento de sincronización."""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.deps import get_loaded_model
from app.inference.loader import LoadedModel
from app.models.user import User
from app.schemas.registros import ConsultaCreate, EvaluacionCreate, PerfilCreate
from app.services import consentimientos as consent_service
from app.services import creacion as creacion_service

router = APIRouter(prefix="/v1", tags=["registros"])


def _serialize_perfil(perfil) -> dict:
    return {
        "id": perfil.id,
        "alias": perfil.alias,
        "fecha_nacimiento": perfil.fecha_nacimiento.isoformat(),
        "sexo": perfil.sexo,
        "actualizado_en": perfil.actualizado_en.isoformat(),
    }


def _serialize_consulta(consulta) -> dict:
    return {
        "id": consulta.id,
        "perfil_id": consulta.perfil_id,
        "fecha": consulta.fecha.isoformat(),
        "profesional": consulta.profesional,
        "motivo": consulta.motivo,
        "notas": consulta.notas,
    }


def _serialize_evaluacion(evaluacion) -> dict:
    return {
        "id": evaluacion.id,
        "perfil_id": evaluacion.perfil_id,
        "consulta_id": evaluacion.consulta_id,
        "creado_en": evaluacion.creado_en.isoformat(),
        "probabilidad": evaluacion.probabilidad,
        "categoria": evaluacion.categoria,
        "version_modelo": evaluacion.version_modelo,
        "factores": [
            {"variable": f.variable, "impacto": f.valor_shap, "direccion": f.direccion, "orden": f.orden}
            for f in evaluacion.factores
        ],
    }


# Qué hace: crea un perfil para tu cuenta.
# Devuelve: el perfil creado, con su identificador.
@router.post("/perfiles", status_code=201)
def create_perfil(
    body: PerfilCreate,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    consent_service.require(session, user, "sincronizacion")
    return _serialize_perfil(creacion_service.create_profile(session, user, body))


# Qué hace: registra una consulta médica en uno de tus perfiles.
# Devuelve: la consulta creada. 404 si el perfil no es tuyo.
@router.post("/consultas", status_code=201)
def create_consulta(
    body: ConsultaCreate,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
) -> dict:
    consent_service.require(session, user, "sincronizacion")
    try:
        consulta = creacion_service.create_consulta(session, user, body)
    except LookupError:
        raise HTTPException(status_code=404, detail="Perfil no encontrado.")
    return _serialize_consulta(consulta)


# Qué hace: calcula el riesgo con el modelo y guarda la evaluación con sus factores.
# Devuelve: la evaluación guardada. 404 si el perfil no es tuyo; 422 si la consulta no es de ese perfil.
@router.post("/evaluaciones", status_code=201)
def create_evaluacion(
    body: EvaluacionCreate,
    user: User = Depends(current_user),
    session: Session = Depends(get_session),
    loaded: LoadedModel = Depends(get_loaded_model),
) -> dict:
    consent_service.require(session, user, "sincronizacion")
    try:
        evaluacion = creacion_service.create_evaluacion(session, user, loaded, body)
    except LookupError:
        raise HTTPException(status_code=404, detail="Perfil no encontrado.")
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error))
    return _serialize_evaluacion(evaluacion)
