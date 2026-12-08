"""Usuario del servidor. Su identidad la da Google; no se guardan contraseñas."""

from __future__ import annotations

import uuid
from datetime import datetime

from sqlalchemy import DateTime, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db import Base
from app.time_utils import utc_now


class User(Base):
    __tablename__ = "usuarios"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    # Claim "sub" del token de Google: identificador estable de la cuenta.
    google_sub: Mapped[str] = mapped_column(String(255), unique=True, index=True)
    creado_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)

    # Al borrar la cuenta se borran en cascada perfiles y reportes compartidos.
    perfiles = relationship("Perfil", back_populates="usuario", cascade="all, delete-orphan")
    reportes = relationship("ReporteCompartido", back_populates="usuario", cascade="all, delete-orphan")
    consentimientos = relationship("Consentimiento", cascade="all, delete-orphan")
