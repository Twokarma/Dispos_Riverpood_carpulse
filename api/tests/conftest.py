"""Fixtures compartidas: base SQLite en memoria, token falso de Google y cliente de prueba."""

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.auth import google as google_auth
from app.config import settings
from app.db import Base, get_session
from app.main import app

# Token de prueba -> identidad de Google de prueba.
FAKE_IDENTITIES = {
    "token-ana": "google-sub-ana",
    "token-luis": "google-sub-luis",
}


def fake_verify(token: str, client_id: str) -> dict:
    if token not in FAKE_IDENTITIES:
        raise ValueError("Token inválido")
    return {"sub": FAKE_IDENTITIES[token]}


def auth(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def session_factory():
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )

    # SQLite no aplica claves foráneas por defecto. Las activamos para que las pruebas
    # detecten los mismos errores que PostgreSQL en producción.
    @event.listens_for(engine, "connect")
    def _enable_foreign_keys(dbapi_connection, _record):
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    Base.metadata.create_all(engine)
    return sessionmaker(bind=engine, autoflush=False)


@pytest.fixture
def client(monkeypatch, session_factory):
    monkeypatch.setattr(settings, "google_client_id", "cliente-de-prueba")
    monkeypatch.setattr(settings, "auto_create_tables", False)
    monkeypatch.setattr(google_auth, "verify_google_token", fake_verify)

    def override_session():
        session = session_factory()
        try:
            yield session
        finally:
            session.close()

    app.dependency_overrides[get_session] = override_session
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
