"""Historial y datos para gráficas. Solo muestra evaluaciones de perfiles del usuario."""

from __future__ import annotations

from datetime import datetime

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.clinico import Evaluacion, Perfil
from app.models.user import User
from app.time_utils import to_naive_utc

# Nombre de la API -> columna de la tabla de evaluaciones.
VARIABLE_COLUMNS = {
    "age": "edad",
    "sex": "sexo",
    "cp": "cp",
    "trestbps": "trestbps",
    "chol": "chol",
    "fbs": "fbs",
    "thalach": "thalach",
    "exang": "exang",
}
CATEGORIES = ("bajo", "moderado", "elevado")


# Qué hace: busca un perfil propio y activo.
# Devuelve: el Perfil, o None si no existe, no es del usuario o está eliminado.
def _owned_profile(session: Session, user: User, perfil_id: str) -> Perfil | None:
    perfil = session.get(Perfil, perfil_id)
    if perfil is None or perfil.usuario_id != user.id or perfil.eliminado:
        return None
    return perfil


# Qué hace: lista las evaluaciones de un perfil, en orden cronológico y dentro de un rango de fechas.
# Devuelve: la lista de Evaluacion, de la más antigua a la más reciente.
def _evaluations(session: Session, perfil_id: str, desde: datetime | None, hasta: datetime | None):
    query = select(Evaluacion).where(
        Evaluacion.perfil_id == perfil_id, Evaluacion.eliminado.is_(False)
    )
    if desde is not None:
        query = query.where(Evaluacion.creado_en >= to_naive_utc(desde))
    if hasta is not None:
        query = query.where(Evaluacion.creado_en <= to_naive_utc(hasta))
    return session.scalars(query.order_by(Evaluacion.creado_en.asc(), Evaluacion.id.asc())).all()


# Qué hace: devuelve el historial de un perfil con la categoría y los factores de cada evaluación.
# Devuelve: una lista de evaluaciones, o None si el perfil no es del usuario.
def history(session: Session, user: User, perfil_id: str, desde, hasta) -> list[dict] | None:
    if _owned_profile(session, user, perfil_id) is None:
        return None
    return [
        {
            "id": e.id,
            "fecha": e.creado_en.isoformat(),
            "probabilidad": e.probabilidad,
            "categoria": e.categoria,
            "version_modelo": e.version_modelo,
            "factores": [
                {"variable": f.variable, "impacto": f.valor_shap, "direccion": f.direccion}
                for f in e.factores
            ],
        }
        for e in _evaluations(session, perfil_id, desde, hasta)
    ]


# Qué hace: serie de probabilidad de riesgo en el tiempo, para la gráfica de evolución.
# Devuelve: una lista de puntos {fecha, probabilidad}, o None si el perfil no es del usuario.
def risk_series(session: Session, user: User, perfil_id: str, desde, hasta) -> list[dict] | None:
    if _owned_profile(session, user, perfil_id) is None:
        return None
    return [
        {"fecha": e.creado_en.isoformat(), "probabilidad": e.probabilidad}
        for e in _evaluations(session, perfil_id, desde, hasta)
    ]


# Qué hace: serie en el tiempo de una o más variables clínicas, para graficarlas.
# Devuelve: un diccionario variable -> lista de {fecha, valor}. Lanza ValueError si una variable no existe.
def variable_series(session: Session, user: User, perfil_id: str, variables: list[str], desde, hasta):
    for name in variables:
        if name not in VARIABLE_COLUMNS:
            raise ValueError(f"Variable desconocida: {name}")
    if _owned_profile(session, user, perfil_id) is None:
        return None
    rows = _evaluations(session, perfil_id, desde, hasta)
    return {
        name: [
            {"fecha": e.creado_en.isoformat(), "valor": getattr(e, VARIABLE_COLUMNS[name])}
            for e in rows
        ]
        for name in variables
    }


# Qué hace: cuenta cuántas evaluaciones hay en cada categoría de riesgo.
# Devuelve: un diccionario categoría -> cantidad, o None si el perfil no es del usuario.
def distribution(session: Session, user: User, perfil_id: str, desde, hasta) -> dict | None:
    if _owned_profile(session, user, perfil_id) is None:
        return None
    counts = {name: 0 for name in CATEGORIES}
    for e in _evaluations(session, perfil_id, desde, hasta):
        counts[e.categoria] = counts.get(e.categoria, 0) + 1
    return counts


# Qué hace: compara dos evaluaciones propias: diferencia de riesgo y variables que cambiaron.
# Devuelve: un diccionario con la diferencia en puntos y los cambios. None si alguna no es del usuario.
def compare(session: Session, user: User, a_id: str, b_id: str) -> dict | None:
    a = session.get(Evaluacion, a_id)
    b = session.get(Evaluacion, b_id)
    if a is None or b is None or a.eliminado or b.eliminado:
        return None
    if _owned_profile(session, user, a.perfil_id) is None:
        return None
    if _owned_profile(session, user, b.perfil_id) is None:
        return None

    # Se ordenan por fecha para que la diferencia siempre vaya de la anterior a la más reciente.
    older, newer = (a, b) if a.creado_en <= b.creado_en else (b, a)
    changes = []
    for name, column in VARIABLE_COLUMNS.items():
        before, after = getattr(older, column), getattr(newer, column)
        if before != after:
            changes.append({"variable": name, "antes": before, "despues": after})
    return {
        "anterior": {"id": older.id, "fecha": older.creado_en.isoformat(), "probabilidad": older.probabilidad},
        "reciente": {"id": newer.id, "fecha": newer.creado_en.isoformat(), "probabilidad": newer.probabilidad},
        "diferencia_puntos": round((newer.probabilidad - older.probabilidad) * 100, 1),
        "variables_que_cambiaron": changes,
    }
