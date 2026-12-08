"""Cuenta del usuario: ver la cuenta y borrarla con todos sus datos."""

from fastapi import APIRouter, Depends, Response
from sqlalchemy.orm import Session

from app.auth.dependencies import current_user
from app.db import get_session
from app.models.user import User

router = APIRouter(prefix="/v1", tags=["cuenta"])


# Qué hace: devuelve los datos básicos de la cuenta autenticada.
# Devuelve: el identificador interno de la cuenta y su fecha de creación.
@router.get("/me")
def me(user: User = Depends(current_user)) -> dict:
    return {"id": user.id, "creado_en": user.creado_en.isoformat()}


# Qué hace: borra la cuenta y, en cascada, todos sus datos. Es inmediato y no tiene periodo de retención.
# Devuelve: 204 sin contenido.
@router.delete("/me", status_code=204)
def delete_me(user: User = Depends(current_user), session: Session = Depends(get_session)) -> Response:
    session.delete(user)
    session.commit()
    return Response(status_code=204)
