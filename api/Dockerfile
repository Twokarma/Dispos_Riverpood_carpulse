# syntax=docker/dockerfile:1
# Imagen del backend de CardioPulse, en dos etapas para que pese poco.
#
# Construir:  docker build -t cardiopulse-api api/
# Ejecutar:   docker run --rm -p 8000:8000 --env-file api/.env cardiopulse-api
#
# La configuración (DATABASE_URL, GOOGLE_CLIENT_ID, GEMINI_API_KEY) NO va dentro de la imagen:
# se pasa al ejecutar con --env-file.

# ---- Etapa 1: instalar dependencias en un entorno virtual aislado ----
FROM python:3.11-slim AS build

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN python -m venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH

# Copiar primero solo requirements.txt: mientras no cambie, Docker reutiliza esta capa
# y el build es rápido aunque cambies el código.
COPY requirements.txt .

# xgboost en Linux arrastra nvidia-nccl-cu12 (cientos de MB de librerías de GPU).
# La API solo usa CPU, así que se instala xgboost sin esas dependencias.
# La caché de pip evita volver a descargar todo si el build se interrumpe.
RUN --mount=type=cache,target=/root/.cache/pip \
    grep -v '^xgboost' requirements.txt > requirements-docker.txt \
    && pip install -r requirements-docker.txt \
    && pip install --no-deps "xgboost>=2.1"

# ---- Etapa 2: imagen final, sin herramientas de compilación ----
FROM python:3.11-slim

# xgboost y scikit-learn necesitan la librería de OpenMP en tiempo de ejecución.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/*

ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Usuario sin privilegios para correr la API.
RUN useradd --create-home --uid 1000 appuser

COPY --from=build /opt/venv /opt/venv

WORKDIR /srv/api
COPY app ./app
COPY migrations ./migrations
COPY alembic.ini ./alembic.ini
COPY artifacts ./artifacts

USER appuser
EXPOSE 8000

# El puerto puede cambiarse con la variable PORT (por ejemplo, en plataformas que lo asignan).
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
