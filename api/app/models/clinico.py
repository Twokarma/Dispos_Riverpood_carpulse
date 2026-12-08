"""Datos clínicos del usuario en el servidor: perfiles, consultas, evaluaciones y factores.

Todas las filas tienen UUID generado en el dispositivo y borrado lógico (eliminado),
para que la sincronización pueda propagar los borrados.
"""

from __future__ import annotations

from datetime import date, datetime

from sqlalchemy import Boolean, Date, DateTime, Float, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db import Base
from app.time_utils import utc_now


class Perfil(Base):
    __tablename__ = "perfiles"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    usuario_id: Mapped[str] = mapped_column(ForeignKey("usuarios.id"), index=True)
    alias: Mapped[str | None] = mapped_column(String(100), nullable=True)
    fecha_nacimiento: Mapped[date] = mapped_column(Date)
    sexo: Mapped[int] = mapped_column(Integer)
    actualizado_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)
    eliminado: Mapped[bool] = mapped_column(Boolean, default=False)

    usuario = relationship("User", back_populates="perfiles")
    consultas = relationship("Consulta", back_populates="perfil", cascade="all, delete-orphan")
    evaluaciones = relationship("Evaluacion", back_populates="perfil", cascade="all, delete-orphan")


class Consulta(Base):
    __tablename__ = "consultas"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    perfil_id: Mapped[str] = mapped_column(ForeignKey("perfiles.id"), index=True)
    fecha: Mapped[date] = mapped_column(Date)
    profesional: Mapped[str | None] = mapped_column(String(200), nullable=True)
    motivo: Mapped[str | None] = mapped_column(String(300), nullable=True)
    notas: Mapped[str | None] = mapped_column(String(2000), nullable=True)
    actualizado_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)
    eliminado: Mapped[bool] = mapped_column(Boolean, default=False)

    perfil = relationship("Perfil", back_populates="consultas")
    # Declarar la relación hace que el ORM borre primero las evaluaciones y después la consulta.
    evaluaciones = relationship("Evaluacion", back_populates="consulta")


class Evaluacion(Base):
    """Inmutable: se crea o se marca como eliminada, nunca se edita."""

    __tablename__ = "evaluaciones"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    perfil_id: Mapped[str] = mapped_column(ForeignKey("perfiles.id"), index=True)
    consulta_id: Mapped[str | None] = mapped_column(ForeignKey("consultas.id"), nullable=True)
    creado_en: Mapped[datetime] = mapped_column(DateTime)
    actualizado_en: Mapped[datetime] = mapped_column(DateTime, default=utc_now)
    eliminado: Mapped[bool] = mapped_column(Boolean, default=False)

    edad: Mapped[int] = mapped_column(Integer)
    sexo: Mapped[int] = mapped_column(Integer)
    cp: Mapped[int] = mapped_column(Integer)
    trestbps: Mapped[int] = mapped_column(Integer)
    chol: Mapped[int] = mapped_column(Integer)
    fbs: Mapped[int] = mapped_column(Integer)
    thalach: Mapped[int] = mapped_column(Integer)
    exang: Mapped[int] = mapped_column(Integer)
    probabilidad: Mapped[float] = mapped_column(Float)
    categoria: Mapped[str] = mapped_column(String(20))
    version_modelo: Mapped[str] = mapped_column(String(50))

    perfil = relationship("Perfil", back_populates="evaluaciones")
    consulta = relationship("Consulta", back_populates="evaluaciones")
    factores = relationship(
        "FactorEvaluacion",
        back_populates="evaluacion",
        cascade="all, delete-orphan",
        order_by="FactorEvaluacion.orden",
    )


class FactorEvaluacion(Base):
    __tablename__ = "factores_evaluacion"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    evaluacion_id: Mapped[str] = mapped_column(ForeignKey("evaluaciones.id"), index=True)
    variable: Mapped[str] = mapped_column(String(20))
    valor_shap: Mapped[float] = mapped_column(Float)
    direccion: Mapped[str] = mapped_column(String(10))
    orden: Mapped[int] = mapped_column(Integer)

    evaluacion = relationship("Evaluacion", back_populates="factores")
