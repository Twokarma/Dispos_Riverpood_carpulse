"""Arranque de la API: carga el modelo, prepara la base y registra los routers."""

from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.config import settings
from app.db import Base, get_engine
from app.inference.loader import load_model
from app.models import clinico as _clinico_models  # noqa: F401  registra las tablas clínicas
from app.openapi_docs import API_DESCRIPTION, apply_docs
from app.models import reporte as _reporte_models  # noqa: F401  registra los reportes
from app.models import user as _user_model  # noqa: F401  registra la tabla usuarios
from app.routers import (
    account,
    advice,
    consentimientos,
    exportacion,
    health,
    historial,
    model,
    perfiles,
    predict,
    registros,
    reportes,
    sync,
)


# Qué hace: carga el modelo y, si está activado, crea las tablas antes de aceptar peticiones.
# Devuelve: nada; deja el modelo disponible en app.state.model.
@asynccontextmanager
async def lifespan(app: FastAPI):
    app.state.model = load_model(settings.artifact_dir, settings.model_name)
    if settings.auto_create_tables:
        Base.metadata.create_all(get_engine())
    yield
    app.state.model = None


app = FastAPI(
    title="CardioPulse API",
    version="0.4.0",
    description=API_DESCRIPTION,
    lifespan=lifespan,
)

app.include_router(health.router)
app.include_router(model.router)
app.include_router(predict.router)
app.include_router(advice.router)
app.include_router(account.router)
app.include_router(sync.router)
app.include_router(reportes.router)
app.include_router(consentimientos.router)
app.include_router(exportacion.router)
app.include_router(perfiles.router)
app.include_router(historial.router)
app.include_router(registros.router)

apply_docs(app)
