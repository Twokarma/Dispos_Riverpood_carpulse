"""GET /v1/model: qué modelo está activo, sus variables y sus límites."""

from fastapi import APIRouter, Depends

from app.deps import get_loaded_model
from app.inference.loader import LoadedModel

router = APIRouter(prefix="/v1", tags=["modelo"])


# Qué hace: lee del artefacto la información pública del modelo.
# Devuelve: versión, variables con sus rangos, categorías, métricas y limitaciones.
@router.get("/model")
def model_info(loaded: LoadedModel = Depends(get_loaded_model)) -> dict:
    m = loaded.metadata
    return {
        "version": m["version"],
        "entrenado_en": m["entrenado_en"],
        "variables": m["variables"],
        "rangos": m["rangos"],
        "categorias": m["categorias"],
        "umbrales": m["umbrales"],
        "validacion_cruzada_media": m["validacion_cruzada_media"],
        "prueba_20_por_ciento": m["prueba_20_por_ciento"],
        "limitaciones": m["limitaciones"],
    }
