"""Genera el contrato OpenAPI de la API en contracts/openapi.json (raíz del repositorio).

No necesita base de datos: solo construye la descripción de las rutas.

Uso desde api/:
    python scripts/exportar_openapi.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

API_ROOT = Path(__file__).resolve().parents[1]
OUTPUT = API_ROOT.parent / "contracts" / "openapi.json"

sys.path.insert(0, str(API_ROOT))

from app.main import app  # noqa: E402


# Qué hace: escribe el esquema OpenAPI completo en contracts/openapi.json.
# Devuelve: 0 si se escribió bien; 1 si alguna ruta no tiene resumen.
def main() -> int:
    schema = app.openapi()
    missing = [
        f"{method.upper()} {path}"
        for path, methods in schema["paths"].items()
        for method, operation in methods.items()
        if not operation.get("summary")
    ]
    if missing:
        print("Rutas sin documentar:", ", ".join(missing))
        return 1

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(schema, ensure_ascii=False, indent=2), encoding="utf-8")
    total = sum(len(methods) for methods in schema["paths"].values())
    print(f"Contrato escrito en {OUTPUT} ({total} operaciones).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
