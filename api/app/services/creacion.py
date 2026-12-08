"""Creación de perfiles, consultas y evaluaciones desde la API.

Mismas reglas que la sincronización: los datos quedan asociados a la cuenta,
y las evaluaciones se guardan como inmutables.
"""

from __future__ import annotations

import uuid

from sqlalchemy.orm import Session

from app.inference.loader import LoadedModel
from app.models.clinico import Consulta, Evaluacion, FactorEvaluacion, Perfil
from app.models.user import User
from app.schemas.registros import ConsultaCreate, EvaluacionCreate, PerfilCreate
from app.services.predictor import predict
from app.time_utils import utc_now


# Qué hace: crea un perfil para el usuario autenticado.
# Devuelve: el Perfil creado.
def create_profile(session: Session, user: User, data: PerfilCreate) -> Perfil:
    perfil = Perfil(
        id=str(uuid.uuid4()),
        usuario_id=user.id,
        alias=data.alias,
        fecha_nacimiento=data.fecha_nacimiento,
        sexo=data.sexo,
        actualizado_en=utc_now(),
        eliminado=False,
    )
    session.add(perfil)
    session.commit()
    session.refresh(perfil)
    return perfil


# Qué hace: crea una consulta en un perfil propio.
# Devuelve: la Consulta creada. Lanza LookupError si el perfil no es del usuario o está eliminado.
def create_consulta(session: Session, user: User, data: ConsultaCreate) -> Consulta:
    perfil = session.get(Perfil, data.perfil_id)
    if perfil is None or perfil.usuario_id != user.id or perfil.eliminado:
        raise LookupError("perfil no encontrado")
    consulta = Consulta(
        id=str(uuid.uuid4()),
        perfil_id=data.perfil_id,
        fecha=data.fecha,
        profesional=data.profesional,
        motivo=data.motivo,
        notas=data.notas,
        actualizado_en=utc_now(),
        eliminado=False,
    )
    session.add(consulta)
    session.commit()
    session.refresh(consulta)
    return consulta


# Qué hace: calcula la evaluación con el modelo y la guarda con sus factores.
# Devuelve: la Evaluacion creada. LookupError si el perfil no es tuyo; ValueError si la consulta no es de ese perfil.
def create_evaluacion(session: Session, user: User, loaded: LoadedModel, data: EvaluacionCreate) -> Evaluacion:
    perfil = session.get(Perfil, data.perfil_id)
    if perfil is None or perfil.usuario_id != user.id or perfil.eliminado:
        raise LookupError("perfil no encontrado")

    if data.consulta_id is not None:
        consulta = session.get(Consulta, data.consulta_id)
        if consulta is None or consulta.perfil_id != data.perfil_id or consulta.eliminado:
            raise ValueError("La consulta no existe o no pertenece a este perfil.")

    patient = data.model_dump(exclude={"perfil_id", "consulta_id"})
    result = predict(loaded, patient)

    now = utc_now()
    evaluacion = Evaluacion(
        id=str(uuid.uuid4()),
        perfil_id=data.perfil_id,
        consulta_id=data.consulta_id,
        creado_en=now,
        actualizado_en=now,
        eliminado=False,
        edad=patient["age"],
        sexo=patient["sex"],
        cp=patient["cp"],
        trestbps=patient["trestbps"],
        chol=patient["chol"],
        fbs=patient["fbs"],
        thalach=patient["thalach"],
        exang=patient["exang"],
        probabilidad=result.probability,
        categoria=result.categoria,
        version_modelo=result.model_version,
    )
    evaluacion.factores = [
        FactorEvaluacion(
            variable=factor.variable,
            valor_shap=factor.impacto,
            direccion=factor.direccion,
            orden=position,
        )
        for position, factor in enumerate(result.factores, start=1)
    ]
    session.add(evaluacion)
    session.commit()
    session.refresh(evaluacion)
    return evaluacion
