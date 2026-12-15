# CardioPulse

Herramienta **educativa y preventiva** para estimar el riesgo cardiovascular a partir de un chequeo rutinario, con historial, gráficas, reportes en PDF y cuenta de Google. No sustituye el diagnóstico de un cardiólogo.

- **API:** FastAPI + SQLAlchemy + Alembic (PostgreSQL en Neon o SQLite en desarrollo).
- **Modelo:** Random Forest (scikit-learn) entrenado con 8 variables clínicas.
- **App:** Flutter (web y Android) con login de Google.

## Estructura del repositorio

```
.
├── api/            API FastAPI, migraciones, tests y Dockerfile
│   └── artifacts/  Modelo entrenado (random_forest-v1.joblib)
├── cardio_pulse/   App Flutter
├── ml/             Datos y scripts de entrenamiento del modelo
├── contracts/      Contrato OpenAPI (openapi.json)
└── docs/           Decisiones de arquitectura (ADR)
```

## Requisitos

| Herramienta | Para qué | Versión sugerida |
|---|---|---|
| Docker Desktop | Ejecutar la API en contenedor | Reciente |
| Python | Ejecutar la API sin Docker | 3.11 o 3.12 |
| Flutter SDK | Ejecutar la app | Canal estable |
| Android Studio / SDK | Compilar el APK | Con cmdline-tools |
| Cuenta de Google Cloud | Login con Google | Proyecto propio |

## 1. Clonar el repositorio

```bash
git clone https://github.com/Twokarma/Dispos_Riverpood_carpulse.git
cd Dispos_Riverpood_carpulse
```

## 2. Configurar las variables de entorno

Los archivos `.env` **no se suben al repositorio** (están en `.gitignore`). Cada carpeta trae un `.env.example` que debes copiar y completar.

### API

```bash
# Linux / macOS / Git Bash
cp api/.env.example api/.env

# PowerShell
Copy-Item api/.env.example api/.env
```

Abre `api/.env` y rellena los valores que indica el ejemplo. Normalmente incluye:

- La **URL de la base de datos** (SQLite para desarrollo o PostgreSQL/Neon).
- El **Client ID de Google** (tipo Web) para validar los tokens de inicio de sesión.
- La **clave de Gemini**, si quieres consejos generados con IA (opcional).

> Nunca subas el `.env` real ni compartas tu cadena de conexión a la base de datos.

### App Flutter

```bash
cp cardio_pulse/.env.example cardio_pulse/.env
```

```dotenv
# Elige UNA según dónde pruebes
API_BASE_URL=http://127.0.0.1:8000        # navegador / emulador de escritorio
#API_BASE_URL=http://192.168.0.173:8000   # celular físico: IP de tu PC en la WiFi
GOOGLE_SERVER_CLIENT_ID=TU_CLIENT_ID_WEB.apps.googleusercontent.com
#REPORTE_BASE_URL=http://192.168.0.173:8000  # opcional: dirección del enlace para el médico
```

Notas importantes:

- `GOOGLE_SERVER_CLIENT_ID` es el ID del cliente **Web** de Google Cloud, no el de Android.
- El `.env` de la app va **empaquetado dentro del APK**. Cada vez que lo cambies, debes reconstruir la app (hot restart `R` en web, o `flutter build apk` de nuevo).
- Para obtener la IP de tu PC en Windows: `ipconfig` y copia la **Dirección IPv4** del adaptador WiFi.
- `REPORTE_BASE_URL` es la dirección que va dentro del enlace del reporte para el médico. Si falta, se usa `API_BASE_URL`, que con el emulador (`10.0.2.2`) no abre en otro dispositivo. Usa la IP de tu PC (con la API en `--host 0.0.0.0` y el otro dispositivo en la misma WiFi) o la URL pública de la API. Al abrir el enlace en un navegador, la API muestra una página legible; la app y otros clientes siguen recibiendo JSON.

## 3. Levantar la API

### Opción A: con Docker (recomendada)

Desde la raíz del repositorio:

```bash
docker build -t cardiopulse-api ./api
docker run --rm -p 8000:8000 --env-file api/.env cardiopulse-api
```

Cuando veas `Uvicorn running on http://0.0.0.0:8000`, abre la documentación interactiva en <http://localhost:8000/docs>.

Comandos útiles:

```bash
docker ps                      # ver contenedores activos
docker stop <CONTAINER_ID>     # detener la API (usa el ID o nombre del contenedor, no el de la imagen)
```

Si aparece `port is already allocated`, ya hay algo usando el puerto 8000. Detén ese contenedor o cambia el puerto: `-p 8001:8000`.

### Opción B: sin Docker (entorno virtual)

```bash
cd api
python -m venv .venv

# Windows PowerShell
.venv\Scripts\Activate.ps1
# Linux / macOS
source .venv/bin/activate

pip install -r requirements.txt
python -m uvicorn app.main:app --reload
```

Para exponerla a otros dispositivos de tu red (por ejemplo un celular), agrega `--host 0.0.0.0`.

### Migraciones de base de datos

Si usas PostgreSQL, aplica las migraciones de Alembic:

```bash
cd api
alembic upgrade head
```

## 4. Ejecutar la app Flutter

```bash
cd cardio_pulse
flutter pub get
```

**En el navegador:**

```bash
flutter run -d web-server --web-hostname localhost --web-port 45097
```

Abre <http://localhost:45097>. Fijar el puerto es importante: debe coincidir con el origen autorizado en Google Cloud.

**En un celular o emulador Android:**

```bash
flutter run
```

## 5. Configurar el login con Google

1. En [Google Cloud Console](https://console.cloud.google.com), crea un proyecto y configura la **pantalla de consentimiento OAuth**. Si está en modo *Pruebas*, agrega tu cuenta en *Usuarios de prueba*.
2. En **Credenciales** crea un **ID de cliente OAuth de tipo Web**. Agrega `http://localhost:45097` en *Orígenes autorizados de JavaScript*. Su ID es el valor de `GOOGLE_SERVER_CLIENT_ID`.
3. Crea un **ID de cliente OAuth de tipo Android** con:
   - **Nombre del paquete:** `com.example.cardio_pulse` (el `applicationId` de `android/app/build.gradle.kts`).
   - **SHA-1:** el de la clave con la que firmas la app (ver abajo).
4. Espera unos minutos a que Google propague los cambios.

### Obtener el SHA-1

```bash
cd cardio_pulse/android
./gradlew signingReport      # en Windows: .\gradlew signingReport
```

Copia el valor `SHA1` de la variante `release` (o `debug`). Si cambias de PC o de clave de firma, el SHA-1 cambia y hay que registrar el nuevo.

## 6. Generar el APK y probarlo en un celular

1. Levanta la API (sección 3) y mantén la terminal abierta.
2. Conecta el celular a **la misma red WiFi** que tu PC.
3. En el navegador del celular, abre `http://IP_DE_TU_PC:8000/docs`. Si carga, la red funciona.
4. Si no carga, permite el puerto en el firewall de Windows (PowerShell como administrador):
   ```powershell
   New-NetFirewallRule -DisplayName "CardioPulse API 8000" -Direction Inbound -Protocol TCP -LocalPort 8000 -Action Allow
   ```
5. Pon `API_BASE_URL=http://IP_DE_TU_PC:8000` en `cardio_pulse/.env`.
6. Compila:
   ```bash
   cd cardio_pulse
   flutter build apk --release
   ```
7. Instala `build/app/outputs/flutter-apk/app-release.apk` en el celular.

Como la API usa `http://` y no `https://`, el `AndroidManifest.xml` necesita `android:usesCleartextTraffic="true"` dentro de `<application>` (solo para desarrollo).

> El APK de release de este proyecto se firma con la clave *debug*. Para publicar en Play Store necesitas tu propia clave de firma y registrar su SHA-1 en Google Cloud.

## 7. Pruebas de la API

```bash
cd api
pip install -r requirements-dev.txt
pytest
```

## 8. Reentrenar el modelo (opcional)

Los datos y scripts están en `ml/`. Consulta `ml/README.md`. El modelo resultante se guarda en `api/artifacts/`. Si lo reentrenas, fija en `api/requirements.txt` la misma versión de `scikit-learn` con la que lo entrenaste (por ejemplo `scikit-learn==1.8.0`) para evitar el aviso `InconsistentVersionWarning` al cargarlo.

## Solución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| App web: "No se pudo conectar con el servidor" | API apagada, URL incorrecta o CORS | Abre `/docs`, revisa `API_BASE_URL` y que la API permita el origen `http://localhost:45097` (CORS). Reinicia con `R` |
| `port is already allocated` | Puerto 8000 ocupado | `docker ps` y `docker stop <ID>`, o usa otro puerto |
| `Failed to bind web development server` (errno 10048) | Ya hay un `flutter run` en ese puerto | Usa esa terminal con `R`, o cierra el proceso |
| `No pubspec.yaml file found` | Comando ejecutado fuera de `cardio_pulse` | `cd cardio_pulse` |
| `./api not found` / `api/.env` no existe | Comando ejecutado desde otra carpeta | Ejecuta desde la raíz del repo |
| `sign_in_failed ... 10` en Android | Paquete o SHA-1 no registrados en Google Cloud | Crea el cliente Android con el paquete y el SHA-1 correctos |
| El celular no llega a la API | Firewall, otra WiFi o IP cambiada | Prueba `http://IP:8000/docs` desde el celular y revisa el firewall |
| Cambié el `.env` y no se nota | El `.env` va empaquetado | Hot restart (`R`) o reconstruye el APK |

## Seguridad

- No subas `.env`, keystores (`*.jks`, `*.keystore`) ni claves al repositorio.
- Si una clave se subió por error, **cámbiala**: queda en el historial de Git aunque borres el archivo.
- Los datos de salud usados en pruebas deben ser ficticios.
- En producción, restringe CORS a tus dominios reales y usa HTTPS.

## Aviso

CardioPulse es una herramienta educativa. Sus resultados son estimaciones y no constituyen diagnóstico médico.