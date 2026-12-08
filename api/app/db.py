"""Conexión a la base de datos (PostgreSQL en producción, SQLite en desarrollo)."""

from __future__ import annotations

from collections.abc import Iterator
from functools import lru_cache

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.config import settings


class Base(DeclarativeBase):
    """Clase base de todos los modelos de la base de datos."""


# Qué hace: crea el motor de conexión una sola vez, con la URL de la configuración.
# Devuelve: el Engine de SQLAlchemy.
@lru_cache
def get_engine():
    url = settings.database_url
    connect_args = {"check_same_thread": False} if url.startswith("sqlite") else {}
    return create_engine(url, pool_pre_ping=True, connect_args=connect_args)


# Qué hace: entrega una sesión por petición y la cierra al terminar.
# Devuelve: un generador con la sesión; FastAPI lo usa como dependencia.
def get_session() -> Iterator[Session]:
    session = sessionmaker(bind=get_engine(), autoflush=False)()
    try:
        yield session
    finally:
        session.close()
