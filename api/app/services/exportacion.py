"""Exportación de los datos del usuario, para respaldo o para ejercer el derecho de acceso."""

from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.consentimiento import Consentimiento
from app.models.reporte import ReporteCompartido
from app.models.user import User
from app.services import sync as sync_service
from app.time_utils import utc_now


# Qué hace: reúne todos los datos del usuario: perfiles, consultas, evaluaciones, consentimientos y reportes.
# Devuelve: un diccionario listo para convertirse en JSON. No incluye los tokens de los reportes ni sus hashes.
def export_user_data(session: Session, user: User) -> dict:
    clinical = sync_service.pull(session, user, since=None)

    consents = session.scalars(
        select(Consentimiento)
        .where(Consentimiento.usuario_id == user.id)
        .order_by(Consentimiento.registrado_en)
    ).all()

    reports = session.scalars(
        select(ReporteCompartido).where(ReporteCompartido.usuario_id == user.id)
    ).all()

    return {
        "exportado_en": utc_now().isoformat(),
        "perfiles": clinical["perfiles"],
        "consultas": clinical["consultas"],
        "evaluaciones": clinical["evaluaciones"],
        "consentimientos": [
            {"tipo": c.tipo, "version": c.version, "aceptado": c.aceptado,
             "registrado_en": c.registrado_en.isoformat()}
            for c in consents
        ],
        "reportes_compartidos": [
            {"id": r.id, "perfil_id": r.perfil_id, "creado_en": r.creado_en.isoformat(),
             "expira_en": r.expira_en.isoformat(), "revocado": r.revocado,
             "veces_abierto": len(r.accesos)}
            for r in reports
        ],
    }
