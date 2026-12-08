"""Pruebas de cuenta: autenticación con Google, creación y borrado de usuarios."""

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.auth import google as google_auth
from app.config import settings
from app.db import Base, get_session
from app.main import app
from app.models.user import User


def _fake_verify(token: str, client_id: str) -> dict:
    # Token de prueba -> identidad de prueba. Cualquier otro token es inválido.
    identities = {"token-ana": "google-sub-ana", "token-luis": "google-sub-luis"}
    if token not in identities:
        raise ValueError("Token inválido")
    return {"sub": identities[token]}


@pytest.fixture
def session_factory():
    # Base SQLite en memoria, aislada por prueba.
    engine = create_engine(
        "sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool
    )
    Base.metadata.create_all(engine)
    return sessionmaker(bind=engine, autoflush=False)


@pytest.fixture
def client(monkeypatch, session_factory):
    monkeypatch.setattr(settings, "google_client_id", "cliente-de-prueba")
    monkeypatch.setattr(settings, "auto_create_tables", False)
    monkeypatch.setattr(google_auth, "verify_google_token", _fake_verify)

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


def _auth(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def test_me_sin_token_responde_401(client):
    assert client.get("/v1/me").status_code == 401


def test_me_con_token_invalido_responde_401(client):
    response = client.get("/v1/me", headers=_auth("token-falso"))
    assert response.status_code == 401


def test_primer_inicio_crea_el_usuario_una_sola_vez(client, session_factory):
    first = client.get("/v1/me", headers=_auth("token-ana"))
    second = client.get("/v1/me", headers=_auth("token-ana"))
    assert first.status_code == 200
    assert first.json()["id"] == second.json()["id"]

    session = session_factory()
    try:
        assert session.query(User).count() == 1
    finally:
        session.close()


def test_usuarios_distintos_tienen_cuentas_separadas(client):
    ana = client.get("/v1/me", headers=_auth("token-ana")).json()
    luis = client.get("/v1/me", headers=_auth("token-luis")).json()
    assert ana["id"] != luis["id"]


def test_delete_borra_la_cuenta(client, session_factory):
    client.get("/v1/me", headers=_auth("token-ana"))
    response = client.delete("/v1/me", headers=_auth("token-ana"))
    assert response.status_code == 204

    session = session_factory()
    try:
        assert session.query(User).count() == 0
    finally:
        session.close()


def test_sin_client_id_las_rutas_de_cuenta_responden_503(client, monkeypatch):
    monkeypatch.setattr(settings, "google_client_id", None)
    assert client.get("/v1/me", headers=_auth("token-ana")).status_code == 503
