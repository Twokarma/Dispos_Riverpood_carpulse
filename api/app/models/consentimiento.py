"""Consentimientos del usuario. Cada decisión es una fila nueva: así queda el historial completo."""

from __future__ import annotations

import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db import Base
from app.time_utils import utc_now


class Consentimiento(Base):
    __tablename__ = "consentimientos"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    usuario_id: Mapped[str] = mapped_column(ForeignKey("usuarios.id"), index=True)
    # "sincronizacion", "compartir_reporte" o "gemini".
    tipo: Mapped[str] = mapped_column(String(40))
    # Versión del texto de consentimiento que el usuario aceptó o rechazó.
    version: Mapped[str] = mapped_column(String(20))
    aceptado: Mapped[bool] = mapped_column(Boolean)
    registrado_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)
