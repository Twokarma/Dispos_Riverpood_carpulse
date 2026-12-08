"""Verificación de tokens de Google. Único punto que habla con Google."""

from __future__ import annotations

from google.auth.transport import requests as google_requests
from google.oauth2 import id_token


# Qué hace: comprueba la firma, el emisor, la audiencia y la caducidad de un ID token de Google.
# Devuelve: los claims del token (incluye "sub"). Lanza ValueError si el token no es válido.
def verify_google_token(token: str, client_id: str) -> dict:
    return id_token.verify_oauth2_token(token, google_requests.Request(), client_id)
