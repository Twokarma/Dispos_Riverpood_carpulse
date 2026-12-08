"""Dependencias compartidas por los routers."""

from fastapi import HTTPException, Request

from app.inference.loader import LoadedModel


# Qué hace: obtiene el modelo cargado al arrancar la API.
# Devuelve: el LoadedModel; si no está cargado, responde 503.
def get_loaded_model(request: Request) -> LoadedModel:
    loaded = getattr(request.app.state, "model", None)
    if loaded is None:
        raise HTTPException(status_code=503, detail="El modelo no está cargado.")
    return loaded
