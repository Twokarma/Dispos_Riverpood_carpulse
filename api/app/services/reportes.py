"""Reportes compartidos con el médico: crear, leer, revocar y registrar accesos."""

from __future__ import annotations

import hashlib
import secrets
from datetime import timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.clinico import Consulta, Evaluacion, Perfil
from app.models.reporte import AccesoReporte, ReporteCompartido
from app.models.user import User
from app.time_utils import utc_now

MAX_DAYS = 30
AVISO = (
    "Reporte educativo generado por CardioPulse. No es un diagnóstico ni una indicación de tratamiento. "
    "Las probabilidades provienen de un modelo estadístico con datos limitados."
)

# Preguntas para la consulta, por factor que aumenta el riesgo.
QUESTIONS = {
    "chol": "¿Cómo influye mi colesterol en mi riesgo y qué análisis de control necesito?",
    "trestbps": "¿Mi presión en reposo requiere tratamiento o solo seguimiento?",
    "fbs": "¿Mi glucosa en ayunas necesita una prueba confirmatoria?",
    "exang": "¿Qué significa la angina de esfuerzo que presento y qué actividad es segura para mí?",
    "thalach": "¿Mi capacidad de esfuerzo está dentro de lo esperado para mi edad?",
    "cp": "¿Qué tipo de dolor torácico requiere atención inmediata?",
    "age": "¿Con qué frecuencia debo hacerme controles cardiovasculares a mi edad?",
    "sex": "¿Mi riesgo tiene diferencias relevantes por sexo que deba vigilar?",
}
GENERIC_QUESTIONS = [
    "¿Qué cambios en mi estilo de vida tendrían más efecto en mi caso?",
    "¿Qué señales de alarma debo vigilar y cuándo debo acudir a urgencias?",
]
MAX_QUESTIONS = 5


# Qué hace: convierte un token en su huella SHA-256, que es lo único que se guarda.
# Devuelve: el hash en hexadecimal.
def _hash(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


# Qué hace: crea un enlace de reporte para un perfil del usuario.
# Devuelve: el token en claro (se muestra una sola vez) y el registro creado.
def create_report(session: Session, user: User, perfil_id: str, days: int) -> tuple[str, ReporteCompartido]:
    perfil = session.get(Perfil, perfil_id)
    if perfil is None or perfil.usuario_id != user.id or perfil.eliminado:
        raise LookupError("perfil no encontrado")

    token = secrets.token_urlsafe(32)
    report = ReporteCompartido(
        usuario_id=user.id,
        perfil_id=perfil_id,
        token_hash=_hash(token),
        expira_en=utc_now() + timedelta(days=min(days, MAX_DAYS)),
    )
    session.add(report)
    session.commit()
    return token, report


# Qué hace: lista los reportes del usuario que siguen activos.
# Devuelve: una lista de diccionarios con id, perfil y fecha de expiración.
def list_reports(session: Session, user: User) -> list[dict]:
    rows = session.scalars(
        select(ReporteCompartido).where(
            ReporteCompartido.usuario_id == user.id,
            ReporteCompartido.revocado.is_(False),
            ReporteCompartido.expira_en > utc_now(),
        )
    ).all()
    return [
        {"id": r.id, "perfil_id": r.perfil_id, "expira_en": r.expira_en.isoformat()}
        for r in rows
    ]


# Qué hace: revoca un reporte del usuario. No revela si el reporte existe a otros usuarios.
# Devuelve: True si se revocó, False si no existe o no es del usuario.
def revoke_report(session: Session, user: User, report_id: str) -> bool:
    report = session.get(ReporteCompartido, report_id)
    if report is None or report.usuario_id != user.id:
        return False
    report.revocado = True
    session.commit()
    return True


# Qué hace: busca un reporte activo por su token y registra la visita.
# Devuelve: el reporte público con su contenido, o None si el token no existe, expiró o fue revocado.
def read_public_report(session: Session, token: str) -> dict | None:
    report = session.scalars(
        select(ReporteCompartido).where(ReporteCompartido.token_hash == _hash(token))
    ).one_or_none()
    if report is None or report.revocado or report.expira_en <= utc_now():
        return None

    session.add(AccesoReporte(reporte_id=report.id))
    session.commit()
    return _build_report(session, report.perfil_id)


# Qué hace: arma el contenido del reporte: última evaluación, historial, consultas y guía de preguntas.
# Devuelve: un diccionario listo para la respuesta pública.
def _build_report(session: Session, perfil_id: str) -> dict:
    perfil = session.get(Perfil, perfil_id)
    evaluaciones = session.scalars(
        select(Evaluacion)
        .where(Evaluacion.perfil_id == perfil_id, Evaluacion.eliminado.is_(False))
        .order_by(Evaluacion.creado_en.desc())
        .limit(10)
    ).all()
    consultas = session.scalars(
        select(Consulta)
        .where(Consulta.perfil_id == perfil_id, Consulta.eliminado.is_(False))
        .order_by(Consulta.fecha.desc())
        .limit(10)
    ).all()

    last = evaluaciones[0] if evaluaciones else None
    last_factors = [f for f in last.factores if f.direccion == "aumenta"] if last else []

    return {
        "aviso": AVISO,
        "generado_en": utc_now().isoformat(),
        "perfil": {"alias": perfil.alias, "sexo": perfil.sexo} if perfil else None,
        "ultima_evaluacion": None if last is None else {
            "fecha": last.creado_en.isoformat(),
            "probabilidad": last.probabilidad,
            "categoria": last.categoria,
            "version_modelo": last.version_modelo,
            "factores_que_aumentan": [f.variable for f in last_factors],
        },
        "historial": [
            {"fecha": e.creado_en.isoformat(), "probabilidad": e.probabilidad, "categoria": e.categoria}
            for e in evaluaciones
        ],
        "consultas": [
            {"fecha": c.fecha.isoformat(), "profesional": c.profesional, "motivo": c.motivo}
            for c in consultas
        ],
        "preguntas_para_el_medico": _questions(last_factors),
    }


# Qué hace: elige preguntas según los factores que más aumentan el riesgo.
# Devuelve: hasta MAX_QUESTIONS preguntas, sin repetir.
def _questions(factors) -> list[str]:
    result: list[str] = []
    for factor in factors:
        question = QUESTIONS.get(factor.variable)
        if question and question not in result:
            result.append(question)
    for question in GENERIC_QUESTIONS:
        if len(result) >= MAX_QUESTIONS:
            break
        if question not in result:
            result.append(question)
    return result[:MAX_QUESTIONS]


# Qué hace: lista cuándo se abrió cada reporte propio. Si el reporte no es del usuario, no revela que existe.
# Devuelve: la lista de fechas de acceso, o None si el reporte no es del usuario.
def list_accesses(session: Session, user: User, report_id: str) -> list[str] | None:
    report = session.get(ReporteCompartido, report_id)
    if report is None or report.usuario_id != user.id:
        return None
    rows = session.scalars(
        select(AccesoReporte.accedido_en)
        .where(AccesoReporte.reporte_id == report_id)
        .order_by(AccesoReporte.accedido_en.desc())
    ).all()
    return [moment.isoformat() for moment in rows]


# Qué hace: arma la guía de preguntas a partir de la última evaluación de un perfil propio.
# Devuelve: un diccionario con las preguntas y el aviso, o None si el perfil no es del usuario.
def guia_para_perfil(session: Session, user: User, perfil_id: str) -> dict | None:
    perfil = session.get(Perfil, perfil_id)
    if perfil is None or perfil.usuario_id != user.id or perfil.eliminado:
        return None
    last = session.scalars(
        select(Evaluacion)
        .where(Evaluacion.perfil_id == perfil_id, Evaluacion.eliminado.is_(False))
        .order_by(Evaluacion.creado_en.desc())
        .limit(1)
    ).one_or_none()
    factors = [f for f in last.factores if f.direccion == "aumenta"] if last else []
    return {
        "aviso": AVISO,
        "basada_en_evaluacion": None if last is None else last.creado_en.isoformat(),
        "preguntas": _questions(factors),
    }
