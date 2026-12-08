# API CardioPulse

Servicio FastAPI que calcula el riesgo cardiovascular educativo, guarda el historial del usuario (fuente única de datos), genera reportes para el médico y da consejos. La app no guarda datos de salud en el teléfono: los pide a esta API cada vez.

Documentación interactiva: `http://127.0.0.1:8000/docs` (con el servidor corriendo).
Contrato OpenAPI versionado: `../contracts/openapi.json`.

## Principios

- **El modelo no se entrena aquí.** La API carga `artifacts/random_forest-v1.joblib`, generado por `ml/src/train.py`.
- **La identidad la da Google.** No hay contraseñas. Las rutas protegidas reciben el ID token de Google.
- **Consentimiento antes de usar.** Sincronizar, compartir reportes y usar Gemini exigen aceptar el consentimiento correspondiente.
- **Solo tus datos.** Cada consulta filtra por el usuario autenticado. Otra cuenta recibe 404, nunca tus datos.
- **Las evaluaciones son inmutables.** Se crean o se marcan como eliminadas; nunca se editan.
- **Gemini solo recibe etiquetas.** Nunca valores exactos, identificadores ni nombres.

## Estructura

```
api/
├── app/
│   ├── main.py            arranque, lifespan y registro de routers
│   ├── config.py          configuración desde api/.env o variables de entorno
│   ├── db.py              conexión a la base (PostgreSQL o SQLite)
│   ├── deps.py            dependencias compartidas (modelo cargado)
│   ├── openapi_docs.py    descripciones de cada endpoint para Swagger
│   ├── time_utils.py      fechas en UTC
│   ├── auth/              verificación del token de Google
│   ├── models/            tablas: usuarios, perfiles, consultas, evaluaciones,
│   │                      consentimientos, reportes_compartidos, accesos_reporte
│   ├── schemas/           formas de entrada y salida (Pydantic)
│   ├── services/          lógica: predicción, sincronización, reportes, historial,
│   │                      consentimientos, recomendaciones, exportación
│   ├── routers/           endpoints HTTP
│   └── inference/         carga del modelo al arrancar
├── artifacts/             modelo y metadata.json (generados por ml/src/train.py)
├── migrations/            migraciones de Alembic
├── scripts/
│   ├── verificar_base.py          comprueba la conexión a la base y crea tablas
│   ├── exportar_openapi.py        genera ../contracts/openapi.json
│   └── obtener_token_google.html  página para obtener un ID token de prueba
├── tests/                 pruebas automáticas (88)
├── requirements.txt
└── .env.example
```

## Requisitos

- Python 3.11.
- Una cuenta de Google y un identificador de cliente OAuth (ver *Configurar Google*).
- Una base de datos PostgreSQL (Neon) o, para desarrollo, SQLite (automático).

## Instalación paso a paso

Ejecuta todo desde la carpeta `api/`.

**1. Crear el entorno virtual**

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Si PowerShell bloquea la activación, ejecuta una vez: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

**2. Instalar las dependencias**

```powershell
pip install -r requirements.txt
```

**3. Crear el archivo de configuración**

```powershell
Copy-Item .env.example .env
```

Abre `.env` y completa:

| Variable | Qué poner |
|---|---|
| `DATABASE_URL` | La URL de Neon con prefijo `postgresql+psycopg://`. Para desarrollo local puedes dejar la de SQLite. |
| `GOOGLE_CLIENT_ID` | El ID de cliente web de Google (termina en `.apps.googleusercontent.com`). |
| `GEMINI_API_KEY` | Opcional. Sin ella, los consejos salen de reglas locales. |
| `AUTO_CREATE_TABLES` | `false`. El esquema se cambia con migraciones. |

No subas `.env` a git: ya está excluido en `.gitignore`.

**4. Verificar la base de datos**

```powershell
python scripts/verificar_base.py
```

Debe mostrar `Conexión correcta` y la lista de tablas.

**5. Aplicar las migraciones**

En una base nueva:

```powershell
python -m alembic upgrade head
```

En una base que ya tiene las tablas (como producción), márcala primero como actualizada:

```powershell
python -m alembic stamp e640f8bea29a
python -m alembic upgrade head
```

Para confirmar que la base coincide con el código: `python -m alembic check`. Debe responder *No new upgrade operations detected*.

**6. Comprobar que existe el modelo**

Debe haber `artifacts/random_forest-v1.joblib` y `artifacts/metadata.json`. Si faltan, genéralos desde `ml/src/`:

```powershell
cd ..\ml\src
python train.py
cd ..\..\api
```

## Configurar Google (una sola vez)

1. En [console.cloud.google.com](https://console.cloud.google.com), crea o selecciona el proyecto **cardiopulse**.
2. **Pantalla de consentimiento de OAuth:** tipo **Externo**, nombre `CardioPulse`, tu correo. En **Usuarios de prueba**, agrega los correos que van a entrar.
3. **Clientes → Crear cliente:** tipo **Aplicación web**. En **Orígenes de JavaScript autorizados**, agrega `http://localhost:8080`.
4. Copia el **ID de cliente** y ponlo en `GOOGLE_CLIENT_ID` de `api/.env`.

## Obtener un token para probar

El token es un ID token de Google. Dura una hora.

1. Desde `api\scripts\`, ejecuta `python -m http.server 8080`.
2. Abre `http://localhost:8080/obtener_token_google.html`, inicia sesión y copia el texto bajo *Token (ID token)*.

La página necesita que `GOOGLE_CLIENT_ID` en el HTML coincida con el de la API.

## Ejecutar el servidor

```powershell
python -m uvicorn app.main:app --reload
```

Cuando veas `Application startup complete`, abre `http://127.0.0.1:8000/docs`.

Con `--reload`, los cambios en `api/` se aplican solos. Si cambias `.env`, reinicia el servidor con `Ctrl + C`.

## Pruebas automáticas

```powershell
python -m pytest -v
```

Las 88 pruebas usan una base SQLite temporal y un token de prueba. No tocan Neon ni Google. Cubren todos los endpoints.

## Contrato OpenAPI

Para regenerar `../contracts/openapi.json` después de cambiar endpoints:

```powershell
python scripts/exportar_openapi.py
```

El script falla si alguna ruta no tiene resumen.

## Endpoints

🔒 = requiere token. **Consentimiento** = requiere ese consentimiento vigente.

| Método | Ruta | Para qué | Requisitos |
|---|---|---|---|
| GET | `/health` | Estado del servicio | Ninguno |
| GET | `/v1/model` | Versión, variables, rangos, métricas | Ninguno |
| POST | `/v1/predict` | Calcular riesgo sin guardar | Ninguno |
| POST | `/v1/advice` | Consejos generales por reglas | Ninguno |
| GET | `/v1/me` | Ver mi cuenta (la crea la primera vez) | 🔒 |
| DELETE | `/v1/me` | Borrar mi cuenta y todos mis datos | 🔒 |
| GET | `/v1/consentimientos` | Ver mis consentimientos | 🔒 |
| POST | `/v1/consentimientos` | Aceptar o revocar un consentimiento | 🔒 |
| POST | `/v1/perfiles` | Crear un perfil | 🔒 · Sincronización |
| POST | `/v1/consultas` | Registrar una consulta | 🔒 · Sincronización |
| POST | `/v1/evaluaciones` | Evaluar un chequeo y guardarlo | 🔒 · Sincronización |
| POST | `/v1/sync/push` | Enviar cambios en lote (no usado por la app actual) | 🔒 · Sincronización |
| GET | `/v1/sync/pull` | Recibir cambios en lote (no usado por la app actual) | 🔒 · Sincronización |
| GET | `/v1/historial` | Historial de un perfil | 🔒 |
| GET | `/v1/historial/comparar` | Comparar dos evaluaciones | 🔒 |
| GET | `/v1/graficas/riesgo` | Serie de riesgo en el tiempo | 🔒 |
| GET | `/v1/graficas/variables` | Serie de variables clínicas | 🔒 |
| GET | `/v1/graficas/distribucion` | Evaluaciones por categoría | 🔒 |
| GET | `/v1/perfiles/{perfil_id}/guia` | Preguntas para la consulta | 🔒 |
| POST | `/v1/perfiles/{perfil_id}/recomendaciones` | Consejos personalizados (Gemini) | 🔒 · Gemini |
| POST | `/v1/reportes` | Crear enlace de reporte para el médico | 🔒 · Compartir reporte |
| GET | `/v1/reportes` | Listar mis reportes activos | 🔒 |
| DELETE | `/v1/reportes/{report_id}` | Revocar un reporte | 🔒 |
| GET | `/v1/reportes/{report_id}/accesos` | Ver cuándo se abrió un reporte | 🔒 |
| GET | `/v1/reportes/publico/{token}` | Ver el reporte (médico, sin cuenta) | Ninguno |
| GET | `/v1/export` | Exportar todos mis datos | 🔒 |

Los valores válidos del chequeo son: `age` 18–100, `sex` 0–1 (1 = hombre), `cp` 0–3, `trestbps` 80–250, `chol` 100–600, `fbs` 0–1, `thalach` 60–220, `exang` 0–1.

## Flujo de prueba paso a paso

Úsalo en Swagger, en este orden. Antes de empezar, pulsa **Authorize** y pega el token **sin** la palabra `Bearer`.

Ojo: `api/.env` apunta a tu base de datos. Todo lo que crees queda guardado. Al final borra tu cuenta con el paso 16.

**1. `GET /v1/me`**: crea tu cuenta. No necesita cuerpo.

**2. `POST /v1/consentimientos`**: repítelo tres veces, cambiando `tipo`: `sincronizacion`, `compartir_reporte` y `gemini`.

```json
{ "tipo": "sincronizacion", "version": "1.0", "aceptado": true }
```

**3. `GET /v1/consentimientos`**: confirma que los tres aparecen como vigentes.

**4. `POST /v1/perfiles`**: copia el `id` de la respuesta como `PERFIL_ID`.

```json
{ "alias": "Paciente de prueba", "fecha_nacimiento": "1964-03-15", "sexo": 1 }
```

**5. `POST /v1/consultas`**: copia el `id` como `CONSULTA_ID`.

```json
{
  "perfil_id": "PERFIL_ID",
  "fecha": "2026-10-20",
  "profesional": "Médico general",
  "motivo": "Control de rutina",
  "notas": "Refiere cansancio al subir escaleras."
}
```

**6. `POST /v1/evaluaciones`** (primera evaluación, moderada, ligada a la consulta). Copia el `id` como `EVAL1_ID`.

```json
{
  "perfil_id": "PERFIL_ID",
  "consulta_id": "CONSULTA_ID",
  "age": 62, "sex": 1, "cp": 1, "trestbps": 150, "chol": 230,
  "fbs": 0, "thalach": 130, "exang": 0
}
```

**7. `POST /v1/evaluaciones`** (segunda evaluación, de hoy, sin consulta). Copia el `id` como `EVAL2_ID`.

```json
{
  "perfil_id": "PERFIL_ID",
  "consulta_id": null,
  "age": 62, "sex": 1, "cp": 0, "trestbps": 165, "chol": 280,
  "fbs": 1, "thalach": 105, "exang": 1
}
```

La probabilidad y los factores los calcula el servidor. El resultado real puede diferir de lo que describe la guía.

**8. `GET /v1/historial`**: `perfil_id` = `PERFIL_ID`. Deben aparecer las dos evaluaciones, en orden.

**9. `GET /v1/historial/comparar`**: `a` = `EVAL1_ID`, `b` = `EVAL2_ID`. Muestra la diferencia de riesgo y las variables que cambiaron.

**10. Gráficas**, todas con `perfil_id` = `PERFIL_ID`:
- `GET /v1/graficas/riesgo`
- `GET /v1/graficas/variables` con `variables` = `chol,trestbps`
- `GET /v1/graficas/distribucion`

**11. `GET /v1/perfiles/{id}/guia`**: preguntas para la consulta, según los factores de la última evaluación. Son reglas fijas, no usan Gemini.

**12. `POST /v1/perfiles/{id}/recomendaciones`**: sin cuerpo. Con el consentimiento de Gemini y sin clave responde `fuente: reglas`. Con clave, puede responder `fuente: gemini`.

**13. `POST /v1/reportes`**: copia el `id` y el `token`. El token solo se muestra aquí.

```json
{ "perfil_id": "PERFIL_ID", "dias": 7 }
```

**14. `GET /v1/reportes/publico/{token}`**: no requiere token. Es lo que vería el médico. Debe mostrar la última evaluación y las preguntas.

**15. `GET /v1/reportes/{id}/accesos`**: debe mostrar una apertura. Luego `DELETE /v1/reportes/{id}` y repite el paso 14: debe responder 404.

**16. `DELETE /v1/me`**: borra tu cuenta y todos sus datos. Es el último paso.

Si aparece `Token de Google inválido`, el token caducó. Obtén uno nuevo, pulsa **Authorize → Logout** y pega el nuevo.

## Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| `Falta el token de acceso` | No pegaste el token en Authorize | Pulsa Authorize y pega el token |
| `Token de Google inválido` | El token caducó o tiene `Bearer` repetido | Obtén un token nuevo, sin `Bearer` |
| 503 en rutas de cuenta | Falta `GOOGLE_CLIENT_ID` | Revisa `.env` y reinicia |
| 403 `Falta el consentimiento` | No aceptaste ese consentimiento | Paso 2 del flujo |
| `ModuleNotFoundError` | Faltan dependencias en `.venv` | `pip install -r requirements.txt` |
| `relation ... already exists` al migrar | La base ya tiene las tablas | `alembic stamp` a la versión actual |
| Swagger no responde o tarda | Neon estaba suspendida | Espera 30 segundos y reintenta |

## Notas de seguridad

- Nunca pegues tokens ni claves en chats, commits o archivos del proyecto.
- Las rutas de producción deben ocultar `/docs` y limitar peticiones; esto aún no está hecho.
- El modelo es educativo. Las categorías de riesgo son provisionales hasta que las valide un profesional.
