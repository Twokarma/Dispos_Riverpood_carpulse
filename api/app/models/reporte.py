"""Enlaces de reporte compartido para el médico. Solo se guarda el hash del enlace."""

from __future__ import annotations

import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db import Base
from app.time_utils import utc_now


class ReporteCompartido(Base):
    __tablename__ = "reportes_compartidos"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    usuario_id: Mapped[str] = mapped_column(ForeignKey("usuarios.id"), index=True)
    perfil_id: Mapped[str] = mapped_column(ForeignKey("perfiles.id"))
    # SHA-256 del token. El token en claro solo se muestra una vez, al crearlo.
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, index=True)
    creado_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)
    expira_en: Mapped[datetime] = mapped_column(DateTime)
    revocado: Mapped[bool] = mapped_column(Boolean, default=False)

    usuario = relationship("User", back_populates="reportes")
    accesos = relationship("AccesoReporte", back_populates="reporte", cascade="all, delete-orphan")


class AccesoReporte(Base):
    """Registro de cada vez que alguien abre un reporte. Solo fecha; sin datos del visitante."""

    __tablename__ = "accesos_reporte"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    reporte_id: Mapped[str] = mapped_column(ForeignKey("reportes_compartidos.id"), index=True)
    accedido_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)

    reporte = relationship("ReporteCompartido", back_populates="accesos")
