"""Dependencia que identifica al usuario a partir del token de Google."""

from __future__ import annotations

from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.auth import google as google_auth
from app.config import settings
from app.db import get_session
from app.models.user import User

# Declara el esquema "Bearer" para que Swagger muestre el botón Authorize.
# auto_error=False: nosotros respondemos 401 con un mensaje propio.
bearer_scheme = HTTPBearer(auto_error=False)


# Qué hace: verifica el token, busca al usuario y lo crea si es su primer inicio de sesión.
# Devuelve: el User autenticado. Responde 401 si falta o no es válido el token, y 503 si no hay client_id.
def current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    session: Session = Depends(get_session),
) -> User:
    if credentials is None:
        raise HTTPException(status_code=401, detail="Falta el token de acceso.")
    if not settings.google_client_id:
        raise HTTPException(status_code=503, detail="La autenticación no está configurada.")

    try:
        claims = google_auth.verify_google_token(credentials.credentials, settings.google_client_id)
    except ValueError:
        raise HTTPException(status_code=401, detail="Token de Google inválido.")

    sub = claims["sub"]
    user = session.query(User).filter_by(google_sub=sub).one_or_none()
    if user is None:
        user = User(google_sub=sub)
        session.add(user)
        session.commit()
        session.refresh(user)
    return user
