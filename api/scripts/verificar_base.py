"""Verifica la conexión a la base de PostgreSQL (Neon) y crea las tablas.

No guarda ni lee datos de personas. Solo comprueba que la base responde
y que el esquema se puede crear.

Uso desde api/, con DATABASE_URL en api/.env (plantilla en api/.env.example):
    python scripts/verificar_base.py
"""

from __future__ import annotations

import sys
from pathlib import Path

# Permite importar el paquete app/ desde scripts/.
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from sqlalchemy import create_engine, inspect, text  # noqa: E402

from app.config import settings  # noqa: E402  lee DATABASE_URL del entorno o de api/.env
from app.db import Base  # noqa: E402
from app.models import clinico, reporte, user  # noqa: E402,F401  registra las tablas


# Qué hace: conecta a la base indicada, crea las tablas y muestra cuáles existen.
# Devuelve: 0 si todo funciona, 1 si falta la URL o la conexión falla.
def main() -> int:
    url = settings.database_url
    if not url.startswith("postgresql"):
        print("DATABASE_URL no apunta a PostgreSQL. Revisa api/.env (ver api/.env.example).")
        return 1

    engine = create_engine(url, pool_pre_ping=True)
    try:
        with engine.connect() as connection:
            version = connection.execute(text("select version()")).scalar_one()
            print(f"Conexión correcta: {version.split(',')[0]}")
    except Exception as error:  # noqa: BLE001  mostramos el motivo tal cual
        print(f"No se pudo conectar: {type(error).__name__}: {error}")
        return 1

    Base.metadata.create_all(engine)
    tables = sorted(inspect(engine).get_table_names())
    print("Tablas en la base:", ", ".join(tables))
    return 0


if __name__ == "__main__":
    sys.exit(main())
