"""Sincronización entre dispositivos.

Reglas:
- Un registro solo puede escribirlo su dueño. Si el UUID pertenece a otra cuenta, se rechaza.
- Perfiles y consultas: gana el cambio con fecha de actualización más reciente.
- Evaluaciones: son inmutables. Se crean una vez; después solo pueden marcarse como eliminadas.
- Los borrados son lógicos (eliminado = true) para que el otro dispositivo también los reciba.
"""

from __future__ import annotations

from datetime import datetime

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.clinico import Consulta, Evaluacion, FactorEvaluacion, Perfil
from app.models.user import User
from app.schemas.sync import ConsultaIn, EvaluacionIn, PerfilIn, SyncPush
from app.time_utils import to_naive_utc, utc_now

EPOCH = datetime(1970, 1, 1)


# Qué hace: lista los IDs de perfiles del usuario, para comprobar propiedad.
# Devuelve: un conjunto de IDs.
def _owned_profile_ids(session: Session, user: User) -> set[str]:
    rows = session.scalars(select(Perfil.id).where(Perfil.usuario_id == user.id))
    return set(rows)


# Qué hace: aplica un perfil del dispositivo, si es nuevo o más reciente que el guardado.
# Devuelve: True si se aplicó, False si se rechazó o se ignoró.
def _apply_perfil(session: Session, user: User, data: PerfilIn) -> bool:
    existing = session.get(Perfil, data.id)
    changed_at = to_naive_utc(data.actualizado_en)
    if existing is not None:
        if existing.usuario_id != user.id:
            return False
        if changed_at < existing.actualizado_en:
            return False
        existing.alias = data.alias
        existing.fecha_nacimiento = data.fecha_nacimiento
        existing.sexo = data.sexo
        existing.actualizado_en = changed_at
        existing.eliminado = data.eliminado
        return True

    session.add(Perfil(
        id=data.id,
        usuario_id=user.id,
        alias=data.alias,
        fecha_nacimiento=data.fecha_nacimiento,
        sexo=data.sexo,
        actualizado_en=changed_at,
        eliminado=data.eliminado,
    ))
    return True


# Qué hace: aplica una consulta, si su perfil es del usuario y el cambio es más reciente.
# Devuelve: True si se aplicó, False si se rechazó o se ignoró.
def _apply_consulta(session: Session, owned: set[str], data: ConsultaIn) -> bool:
    if data.perfil_id not in owned:
        return False
    existing = session.get(Consulta, data.id)
    changed_at = to_naive_utc(data.actualizado_en)
    if existing is not None:
        if existing.perfil_id != data.perfil_id:
            return False
        if changed_at < existing.actualizado_en:
            return False
        existing.fecha = data.fecha
        existing.profesional = data.profesional
        existing.motivo = data.motivo
        existing.notas = data.notas
        existing.actualizado_en = changed_at
        existing.eliminado = data.eliminado
        return True

    session.add(Consulta(
        id=data.id,
        perfil_id=data.perfil_id,
        fecha=data.fecha,
        profesional=data.profesional,
        motivo=data.motivo,
        notas=data.notas,
        actualizado_en=changed_at,
        eliminado=data.eliminado,
    ))
    return True


# Qué hace: aplica una evaluación. Si ya existe, solo puede marcarse como eliminada.
# Devuelve: True si se aplicó, False si se rechazó o se ignoró.
def _apply_evaluacion(session: Session, owned: set[str], data: EvaluacionIn) -> bool:
    if data.perfil_id not in owned:
        return False
    if data.consulta_id is not None:
        consulta = session.get(Consulta, data.consulta_id)
        if consulta is None or consulta.perfil_id != data.perfil_id:
            return False

    existing = session.get(Evaluacion, data.id)
    if existing is not None:
        if existing.perfil_id != data.perfil_id:
            return False
        if data.eliminado and not existing.eliminado:
            existing.eliminado = True
            existing.actualizado_en = to_naive_utc(data.actualizado_en)
        return True

    evaluacion = Evaluacion(
        id=data.id,
        perfil_id=data.perfil_id,
        consulta_id=data.consulta_id,
        creado_en=to_naive_utc(data.creado_en),
        actualizado_en=to_naive_utc(data.actualizado_en),
        eliminado=data.eliminado,
        edad=data.edad,
        sexo=data.sexo,
        cp=data.cp,
        trestbps=data.trestbps,
        chol=data.chol,
        fbs=data.fbs,
        thalach=data.thalach,
        exang=data.exang,
        probabilidad=data.probabilidad,
        categoria=data.categoria,
        version_modelo=data.version_modelo,
    )
    evaluacion.factores = [
        FactorEvaluacion(variable=f.variable, valor_shap=f.valor_shap,
                         direccion=f.direccion, orden=f.orden)
        for f in data.factores
    ]
    session.add(evaluacion)
    return True


# Qué hace: aplica un lote de cambios del dispositivo, en el orden perfiles, consultas, evaluaciones.
# Devuelve: cuántos cambios se aplicaron y los IDs rechazados.
def push(session: Session, user: User, body: SyncPush) -> dict:
    applied = 0
    rejected: list[str] = []

    for perfil in body.perfiles:
        if _apply_perfil(session, user, perfil):
            applied += 1
        else:
            rejected.append(perfil.id)
    session.flush()

    owned = _owned_profile_ids(session, user)
    for consulta in body.consultas:
        if _apply_consulta(session, owned, consulta):
            applied += 1
        else:
            rejected.append(consulta.id)
    session.flush()

    for evaluacion in body.evaluaciones:
        if _apply_evaluacion(session, owned, evaluacion):
            applied += 1
        else:
            rejected.append(evaluacion.id)

    session.commit()
    return {"aplicados": applied, "rechazados": rejected, "servidor_en": utc_now().isoformat()}


# Qué hace: devuelve lo que cambió en el servidor después de una fecha.
# Devuelve: perfiles, consultas y evaluaciones (con factores), incluidos los eliminados.
def pull(session: Session, user: User, since: datetime | None) -> dict:
    cutoff = to_naive_utc(since) if since is not None else EPOCH
    owned = _owned_profile_ids(session, user)

    perfiles = session.scalars(
        select(Perfil).where(Perfil.usuario_id == user.id, Perfil.actualizado_en > cutoff)
    ).all()
    consultas = session.scalars(
        select(Consulta).where(Consulta.perfil_id.in_(owned), Consulta.actualizado_en > cutoff)
    ).all() if owned else []
    evaluaciones = session.scalars(
        select(Evaluacion).where(Evaluacion.perfil_id.in_(owned), Evaluacion.actualizado_en > cutoff)
    ).all() if owned else []

    return {
        "servidor_en": utc_now().isoformat(),
        "perfiles": [
            {"id": p.id, "alias": p.alias, "fecha_nacimiento": p.fecha_nacimiento.isoformat(),
             "sexo": p.sexo, "actualizado_en": p.actualizado_en.isoformat(), "eliminado": p.eliminado}
            for p in perfiles
        ],
        "consultas": [
            {"id": c.id, "perfil_id": c.perfil_id, "fecha": c.fecha.isoformat(),
             "profesional": c.profesional, "motivo": c.motivo, "notas": c.notas,
             "actualizado_en": c.actualizado_en.isoformat(), "eliminado": c.eliminado}
            for c in consultas
        ],
        "evaluaciones": [
            {"id": e.id, "perfil_id": e.perfil_id, "consulta_id": e.consulta_id,
             "creado_en": e.creado_en.isoformat(), "actualizado_en": e.actualizado_en.isoformat(),
             "eliminado": e.eliminado, "edad": e.edad, "sexo": e.sexo, "cp": e.cp,
             "trestbps": e.trestbps, "chol": e.chol, "fbs": e.fbs, "thalach": e.thalach,
             "exang": e.exang, "probabilidad": e.probabilidad, "categoria": e.categoria,
             "version_modelo": e.version_modelo,
             "factores": [
                 {"variable": f.variable, "valor_shap": f.valor_shap,
                  "direccion": f.direccion, "orden": f.orden}
                 for f in e.factores
             ]}
            for e in evaluaciones
        ],
    }
