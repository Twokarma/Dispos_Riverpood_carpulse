from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict

# Carpeta api/ (la que contiene app/, artifacts/ y tests/).
API_ROOT = Path(__file__).resolve().parents[1]


class Settings(BaseSettings):
    """Configuración de la API. Se puede cambiar con variables de entorno o un archivo .env."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    # Nombre del artefacto sin extensión: <model_name>.joblib y metadata.json.
    model_name: str = "random_forest-v1"
    artifact_dir: Path = API_ROOT / "artifacts"

    # Base de datos. En desarrollo, un archivo SQLite; en producción, la URL de Neon:
    # postgresql+psycopg://usuario:clave@host/base?sslmode=require
    database_url: str = f"sqlite:///{API_ROOT / 'cardiopulse_dev.db'}"
    # Crear tablas al arrancar. Desactivado por defecto: el esquema se cambia con migraciones
    # (alembic upgrade head). Solo para desarrollo con una base vacía.
    auto_create_tables: bool = False

    # Identificador de cliente de Google (OAuth). Sin él, las rutas de cuenta responden 503.
    google_client_id: str | None = None

    # Solo vive en el servidor. La app Flutter nunca la recibe.
    # Si no está definida, los consejos salen de las reglas locales.
    gemini_api_key: str | None = None
    # Modelo de Gemini. Confirma el identificador vigente en la documentación de Google.
    gemini_model: str = "gemini-2.5-flash"
    gemini_timeout_seconds: float = 10.0


settings = Settings()
