# app_cardibascular (CardioPulse): guía de carpetas y archivos

Guía de revisión a fondo del proyecto Flutter **app_cardibascular**, tal como llegó en `app_cardibascular.zip` (versión con **GetX**, tema naranja/carbón/crema). Describe qué hace cada carpeta y cada archivo, cómo se conectan, y al final deja una lista de hallazgos para revisar.

> No reemplaza al `README.md` del proyecto (instalación, configuración y ejecución). Complementa su sección "Estructura del proyecto", que quedó desactualizada: no incluye consulta, cuenta ni reportes, ni los modelos `comparacion_model` y `reporte_model`, ni `panel_pantalla.dart`.

---

## 1. Qué es la app

App móvil de seguimiento de riesgo cardiovascular. El usuario inicia sesión con Google, crea un perfil (nombre, fecha de nacimiento, sexo) y registra **chequeos** con 6 datos clínicos. Una API (FastAPI, repositorio aparte en `api/`) calcula la probabilidad de riesgo con un modelo de Machine Learning y devuelve los factores que más influyeron. La app muestra historial, gráficas, consejos, un PDF de registros y enlaces temporales para que un médico vea un reporte.

**Arquitectura:** tres capas dentro de `lib/`:

| Capa | Carpeta | Responsabilidad |
|---|---|---|
| Presentación | `presentation/` | Pantallas y widgets. Solo dibujan y reaccionan al estado. |
| Aplicación | `application/` | Controllers de GetX (estado y lógica de pantalla), rutas y dependencias. |
| Datos | `data/` + `models/` | Llamadas a la API, inicio de sesión, PDF y modelos de datos. |

---

## 2. Mapa rápido

```
app_cardibascular/
├── .env                        Configuración local (URL de la API y client ID de Google)
├── .gitignore                  Ignora build, .dart_tool, .env, etc.
├── .metadata                   Generado por Flutter
├── analysis_options.yaml       Reglas de lint (flutter_lints) y carpetas excluidas
├── pubspec.yaml / pubspec.lock Dependencias
├── README.md                   README del proyecto
├── android/ ios/ web/ …        Plataformas nativas
└── lib/
    ├── main.dart
    ├── assets/                 (images/example.jpg y docs/ vacío)
    ├── models/                 registro, comparación, reporte
    ├── data/
    │   ├── services/           auth, api, pdf
    │   └── repositories/       registro_repository
    ├── application/
    │   ├── bindings/           initial_binding
    │   ├── controllers/        10 controllers + sesión
    │   └── routes/             app_routes, app_pages
    └── presentation/
        ├── theme/              app_theme
        ├── *.dart              10 pantallas
        └── widgets/            8 widgets reutilizables
```

---

## 3. Raíz del proyecto

| Elemento | Qué es / para qué sirve |
|---|---|
| `.env` | Dos claves: `API_BASE_URL` y `GOOGLE_SERVER_CLIENT_ID`. Se carga con `flutter_dotenv` en `main.dart`. Está en `.gitignore`. **Ojo:** también está declarado como *asset* en `pubspec.yaml`, así que viaja dentro del APK (ver hallazgo 1). |
| `.gitignore` | Ignora `build/`, `.dart_tool/`, `.idea/`, `.env`, `.env.*` (permite `.env.example`) y archivos de símbolos. |
| `.metadata` | Lo genera Flutter para saber con qué versión se creó el proyecto. No se edita. |
| `.flutter-plugins-dependencies` | Generado por `flutter pub get`. No se versiona. |
| `analysis_options.yaml` | Activa `flutter_lints` y excluye del análisis `build/`, `android/`, `ios/`, `web/`, `windows/`, `macos/` y `linux/`. |
| `pubspec.yaml` | Nombre, versión `0.1.0+1`, dependencias y assets (solo `.env`). |
| `pubspec.lock` | Versiones exactas resueltas. |
| `app_cardibascular.iml`, `.idea/` | Archivos de IntelliJ/Android Studio. No hacen falta en git. |
| `README.md` | README original del proyecto. |
| `build/`, `.dart_tool/`, `.git/` | Salida de compilación (~1 GB), caché del analizador y repositorio. **No deberían ir en un zip de revisión.** |

### Plataformas nativas

| Carpeta | Contenido |
|---|---|
| `android/` | Proyecto Gradle (Kotlin DSL). `applicationId` y `namespace`: `com.example.app_cardibascular`. Permiso `INTERNET`, `usesCleartextTraffic="true"` y etiqueta de la app `app_cardibascular`. La compilación release usa la firma **debug**. |
| `ios/`, `macos/` | Proyectos Xcode generados por Flutter. |
| `web/` | `index.html`, `manifest.json`, iconos. |
| `windows/`, `linux/` | Runners de escritorio generados. |

No existe carpeta `test/`: el proyecto no tiene pruebas.

---

## 4. `lib/main.dart`

Punto de entrada.
1. `WidgetsFlutterBinding.ensureInitialized()`.
2. Carga `.env` con `dotenv.load`.
3. Pone la barra de estado transparente con iconos oscuros (las pantallas oscuras lo cambian por su cuenta).
4. Lanza `GetMaterialApp` con título `CardioPulse`, tema `AppTheme.claro()`, transición `fadeIn` de 350 ms, `InitialBinding`, ruta inicial `/login` y la lista `AppPages.pages`.

---

## 5. `lib/models/` (datos puros, sin lógica de pantalla)

| Archivo | Clases | Qué hace |
|---|---|---|
| `registro_model.dart` | `FactorModel`, `RegistroModel`, `ConsejoModel` | **`FactorModel`**: variable que influyó en el resultado (SHAP), con etiqueta en español, dirección (`aumenta`/`disminuye`) e impacto; trae el diccionario `nombres` de las 8 variables. **`RegistroModel`**: una evaluación (id, fecha, probabilidad 0 a 1, categoría `bajo`/`moderado`/`elevado`, factores y los valores clínicos del chequeo); `porcentaje` redondea la probabilidad. Su `fromJson` acepta la respuesta directa o anidada en `evaluacion`. **`ConsejoModel`**: par área + texto. |
| `comparacion_model.dart` | `CambioVariable`, `ComparacionModel` | Resultado de comparar dos chequeos: fechas, probabilidades, diferencia en puntos porcentuales y variables que cambiaron (antes/después). |
| `reporte_model.dart` | `ReporteModel`, `ReporteCreado`, `AccesosReporte` | Enlace de reporte para el médico. `ReporteCreado` incluye el `token`, que solo llega al crearlo. `AccesosReporte` trae cuántas veces y cuándo se abrió. |

---

## 6. `lib/data/` (acceso a servicios externos)

### `data/services/`

| Archivo | Clase | Qué hace |
|---|---|---|
| `auth_service.dart` | `AuthService` (GetxService) | Inicio de sesión con Google (`google_sign_in` v6). Guarda el usuario en `usuario` (observable), guarda `ultimoError`, y entrega el **idToken** con `idToken()` (con `forzar` descarta el caché; dura ~1 h). `logout()` cierra sesión. Necesita `serverClientId`; sin él el idToken llega nulo en Android. |
| `api_service.dart` | `ApiService` (GetxService) | Cliente HTTP único con **Dio**. `baseUrl` sale de `API_BASE_URL` (por defecto `http://10.0.2.2:8000`, válido solo para el emulador Android). Un interceptor agrega `Authorization: Bearer <idToken>` a cada petición y, ante un **401**, renueva el token y reintenta **una vez**. Expone `get`, `post`, `delete` y `mensaje(e)`, que convierte errores de Dio y el `detail` de FastAPI en texto legible. |
| `pdf_service.dart` | `PdfService` | Genera el PDF de registros con `pdf`: A4 horizontal, encabezado con nombre/edad/sexo, tabla de chequeos (fecha, riesgo, categoría, presión, colesterol, FC máx., glucosa, angina, dolor torácico), factores del chequeo más reciente y aviso legal. Devuelve los bytes. |

### `data/repositories/registro_repository.dart`

`RegistroRepository` (GetxService) concentra **todas** las llamadas a la API (contrato v0.4.0). Los controllers no usan Dio directamente.

| Grupo | Método | Endpoint |
|---|---|---|
| Cuenta y perfil | `pull`, `me`, `borrarCuenta`, `exportar`, `crearPerfil` | `GET /v1/sync/pull`, `GET /v1/me`, `DELETE /v1/me`, `GET /v1/export`, `POST /v1/perfiles` |
| Consentimientos | `consentimientos`, `decidirConsentimiento` | `GET/POST /v1/consentimientos` |
| Consultas y chequeos | `crearConsulta`, `evaluar`, `historial` | `POST /v1/consultas`, `POST /v1/evaluaciones`, `GET /v1/historial` |
| Comparación y gráficas | `comparar`, `variables`, `riesgo`, `distribucion` | `GET /v1/historial/comparar`, `/v1/graficas/variables`, `/riesgo`, `/distribucion` |
| Guía de consulta | `guia`, `recomendaciones` | `GET /v1/perfiles/{id}/guia`, `POST /v1/perfiles/{id}/recomendaciones` |
| Consejos | `consejos` | `POST /v1/advice` |
| Reportes al médico | `crearReporte`, `reportes`, `revocarReporte`, `accesosReporte` | `POST/GET /v1/reportes`, `DELETE /v1/reportes/{id}`, `GET /v1/reportes/{id}/accesos` |

Los métodos de gráficas aceptan un `desde` (se envía en UTC ISO-8601) y son tolerantes con el formato de respuesta (`probabilidad`, `riesgo` o `valor`).

---

## 7. `lib/application/` (lógica y navegación)

### `bindings/initial_binding.dart`
Registra las dependencias globales al arrancar, **en este orden** (importa, porque cada una usa `Get.find` de la anterior): `AuthService`, `ApiService`, `RegistroRepository`, `SesionController` (todas `permanent`) y `HomeController` (`lazyPut` con `fenix`, se recrea si se destruye).

### `routes/`

| Archivo | Qué hace |
|---|---|
| `app_routes.dart` | Constantes de ruta: `/login`, `/cargando`, `/perfil`, `/home`, `/evaluacion`, `/resultado`, `/graficas`, `/cuenta`, `/reportes`, `/consulta`. |
| `app_pages.dart` | Une cada ruta con su página y el binding que crea su controller. Las pantallas que se abren desde otra se envuelven en `ConSkeleton` (muestran un esqueleto ~450 ms al entrar). |

| Ruta | Página | Controller | Skeleton al entrar |
|---|---|---|---|
| `/login` | `LoginPage` | `LoginController` | no |
| `/cargando` | `CargandoPage` | `CargandoController` | es el skeleton |
| `/perfil` | `PerfilPage` | `PerfilController` | no |
| `/home` | `HomePage` | `HomeController` (global) | no (viene de `/cargando`) |
| `/evaluacion` | `EvaluacionPage` | `EvaluacionController` | formulario |
| `/resultado` | `ResultadoPage` | `ResultadoController` | resultado |
| `/graficas` | `GraficasPage` | `GraficasController` | gráficas |
| `/cuenta` | `CuentaPage` | `CuentaController` | lista |
| `/reportes` | `ReportesPage` | `ReportesController` | lista |
| `/consulta` | `ConsultaPage` | `ConsultaController` | formulario |

### `controllers/`

| Archivo | Estado principal | Qué hace |
|---|---|---|
| `sesion_controller.dart` | `perfilId`, `alias`, `nacimiento`, `sexo` (solo en memoria) | Perfil activo. `iniciar()` descarga el perfil (`pull`): devuelve `true` (hay perfil), `false` (hay que crearlo) o `null` (error). `crearPerfil()` lo registra. Calcula `edad` y `sexoTexto`. **`conConsentimiento(accion, tipo)`**: envuelve cualquier llamada; si la API responde **403** muestra el diálogo del consentimiento (`sincronizacion`, `compartir_reporte` o `gemini`), lo registra y reintenta una vez. Es el manejador central de errores. |
| `login_controller.dart` | `cargando` | `entrarConGoogle()`: inicia sesión y va a `/cargando`. Contiene `correoCtrl`, `passCtrl` y `entrar()` que **no se usan** (resto de un login por correo). |
| `cargando_controller.dart` | – | Decide a dónde ir: sin perfil en memoria llama a `sesion.iniciar()` → `/login` si hay error, `/perfil` si es primera vez; si todo va bien carga el historial y abre `/home`. Impone un mínimo de 600 ms para que se vea el skeleton. |
| `perfil_controller.dart` | `nombreCtrl`, `nacimiento`, `sexo`, errores, `cargando` | Formulario de primer uso. Valida nombre, edad entre 18 y 100 años y sexo; guarda con `sesion.crearPerfil()` y vuelve a `/cargando`. |
| `home_controller.dart` | `registros` (más reciente primero), `ultimo`, `cargando` | `cargar()` baja el historial; `evaluar()` envía un chequeo, recarga y deja el resultado en `ultimo`; `cerrarSesion()` y `cambiarCuenta()` cierran Google y limpian el estado. |
| `evaluacion_controller.dart` | `presion`, `colesterol`, `frecuencia`, `cp`, `glucosaAlta`, `anginaEjercicio`, `enviando` | Valida rangos (presión 80–250, colesterol 100–600, FC máx. 60–220), arma el JSON de 8 variables (edad y sexo vienen del perfil) y llama a `home.evaluar`. Si sale bien, abre `/resultado`. |
| `resultado_controller.dart` | `registro` (= `home.ultimo`), `consejos`, `cargando` | Pide consejos a `/v1/advice` según los factores. Son opcionales: si fallan, el resultado se ve igual. |
| `graficas_controller.dart` | `periodo` (semana/mes/año), `serie`, `distribucion`, `variables`, `comparacion`, `generandoPdf` | Carga riesgo, distribución, variables (`chol`, `trestbps`, `thalach`) y la comparación entre los dos últimos chequeos. Limita la serie a los **8 últimos** puntos. `descargarPdf()` genera el PDF y abre el menú de compartir (`printing`). |
| `consulta_controller.dart` | `fecha`, `profesional`, `motivo`, `notas`, `preguntas`, `consejos`, `fuenteConsejos` | Registra una consulta médica, carga la guía de preguntas y pide recomendaciones (IA si hay consentimiento `gemini`, reglas fijas si no). |
| `cuenta_controller.dart` | `creadaEn`, `consentimientos`, `exportando` | Muestra fecha de creación y permisos vigentes; revoca consentimientos; exporta todos los datos en JSON al portapapeles; borra la cuenta (con diálogo de confirmación). |
| `reportes_controller.dart` | `dias` (7/15/30), `reportes`, `creando` | Crea el enlace para el médico (el token se copia al portapapeles y se muestra **una sola vez**), lista enlaces, los revoca y muestra cuántas veces se abrieron. |

---

## 8. `lib/presentation/` (lo que ve el usuario)

### `theme/app_theme.dart`
- **`AppColors`**: paleta (naranja `#EE6B3C`, carbón, crema, salvia) y colores de riesgo (bajo verde, moderado ámbar, elevado rojo); `categoria(String)` devuelve el color de una categoría.
- **`Fmt`**: formato de fechas en español (`fechaCorta`, `fechaLarga`, `fechaHoy`, `mesCorto`).
- **`AppTheme`**: `claro()` y `oscuro()` (Material 3, tipografía Bricolage Grotesque vía `google_fonts`, botón con esquinas de 16 px) y `campo()`, la decoración común de los campos de texto.

### Pantallas

| Archivo | Pantalla |
|---|---|
| `login_page.dart` | Portada con anillos, titular y botón "Continuar con Google". |
| `cargando_page.dart` | Solo muestra `PantallaSkeleton` mientras el controller decide el destino. |
| `perfil_page.dart` | Formulario de primer uso: nombre, fecha de nacimiento y sexo (dos opciones). |
| `home.dart` | Inicio (tema oscuro): saludo, tres tarjetas resumen (chequeos, último riesgo, categoría), historial, menú lateral, botón "+" y barra con Inicio/Gráficas. Contiene `_TarjetaChequeo`. |
| `evaluacion_page.dart` | Chequeo: selector de dolor torácico (0–3), tres campos numéricos y dos interruptores. Contiene `_Campo` y `_Interruptor`. |
| `resultado_page.dart` | Anillo con el porcentaje, categoría, factores que influyeron (`_FilaFactor`) y consejos. |
| `graficas_page.dart` | Pestañas semana/mes/año; tarjetas de último riesgo, evolución, distribución, comparación con el chequeo anterior, valores clínicos y botón de PDF. Cada tarjeta tiene un botón "i" que abre una hoja explicando el cálculo. |
| `consulta_page.dart` | Registro de consulta, preguntas para el médico y recomendaciones. |
| `cuenta_page.dart` | Datos de cuenta, permisos (revocar), exportar datos y eliminar cuenta. |
| `reportes_page.dart` | Vigencia del enlace (7/15/30 días), crear enlace y lista con "Ver accesos" y "Revocar". |

### `widgets/` (reutilizables)

| Archivo | Qué es |
|---|---|
| `encabezado.dart` | Cabecera con flecha atrás, título grande y subtítulo. |
| `panel_pantalla.dart` | Estructura común de pantallas oscuras con panel salvia redondeado (`PanelPantalla`), más `TarjetaPanel` y `NotaPanel`. La usan Cuenta, Reportes y Consulta. |
| `menu_usuario.dart` | Menú lateral (Drawer): datos del usuario, accesos a consulta/reportes/cuenta, cambiar cuenta y cerrar sesión. |
| `skeleton.dart` | Efecto shimmer, cajas y filas de carga, `PantallaSkeleton` (pantalla completa por tipo) y `ConSkeleton` (lo muestra un instante al abrir una pantalla). |
| `grafica_rueda.dart` | Anillo de porcentaje dibujado con `CustomPaint`. |
| `grafica_lineal.dart` | Gráfica de línea de evolución dibujada con `CustomPaint`. |
| `tarjeta_dato.dart` | Tarjeta pequeña con icono, valor y etiqueta. |
| `chip_categoria.dart` | Etiqueta en píldora con el color de la categoría de riesgo; expone `colorCategoria()`. |

### `lib/assets/`
Contiene `images/example.jpg` (283 KB) y `docs/` (vacía). Ningún archivo del código los usa y `pubspec.yaml` no los declara.

---

## 9. Flujos clave

**Arranque y sesión**
`/login` → Google → `/cargando` → `sesion.iniciar()`:
- error de red o consentimiento rechazado → `/login`
- sin perfil → `/perfil` → guardar → `/cargando`
- con perfil → `home.cargar()` → `/home`

**Consentimiento (403)**
Cualquier llamada pasa por `conConsentimiento`. La API responde 403 si falta un permiso → diálogo → se registra con `POST /v1/consentimientos` → se repite la llamada una vez.

**Chequeo**
`/evaluacion` → validar rangos → `home.evaluar()` → `POST /v1/evaluaciones` → recarga historial → `/resultado` → `POST /v1/advice` para los consejos.

**Reporte para el médico**
`/reportes` → crear (pide consentimiento `compartir_reporte`) → token copiado al portapapeles y mostrado una vez → el médico lo abre → se puede ver cuántas veces y revocar.

---

## 10. Dependencias (`pubspec.yaml`) y su uso real

| Paquete | Uso en `lib/` |
|---|---|
| `get` | Estado, DI y navegación (toda la app). |
| `dio` | `api_service.dart`, `sesion_controller.dart`. |
| `flutter_dotenv` | `main.dart`, `api_service.dart`, `auth_service.dart`. |
| `google_sign_in` (6.3.0) | `auth_service.dart`. |
| `google_fonts` | `app_theme.dart`. |
| `pdf` | `pdf_service.dart`. |
| `printing` | `graficas_controller.dart` (`Printing.sharePdf`). |
| `fl_chart` | **Sin uso** (las gráficas son `CustomPaint`). |
| `get_storage` | **Sin uso.** |
| `flutter_secure_storage` | **Sin uso.** |
| `share_plus` | **Sin uso.** |

---

## 11. Hallazgos para la revisión a fondo

Ordenados por importancia.

**Seguridad y configuración**
1. **`.env` empaquetado en la app.** Está en `flutter: assets:` y cualquiera puede extraerlo del APK. Hoy solo contiene la URL de la API y un client ID (no son secretos), pero **nunca debe llevar claves privadas**.
2. **Firma release con la clave debug** (`android/app/build.gradle.kts`) y `applicationId` de ejemplo (`com.example.…`). Hay que cambiarlos antes de publicar.
3. **`usesCleartextTraffic="true"` y URL por defecto `http://10.0.2.2:8000`.** Sirve para desarrollo; en producción debe ser HTTPS.
4. **Falta `.env.example`.** `.gitignore` y el README lo mencionan, pero no está en el zip.
5. **Un 403 siempre se interpreta como "falta consentimiento"** (`conConsentimiento`). Si la API devolviera 403 por otro motivo, se mostraría un diálogo engañoso.

**Arquitectura y calidad**
6. **La capa `application` toca la interfaz**: los controllers llaman a `Get.snackbar` (17 veces), `Get.dialog` y `showDatePicker`, y reciben `BuildContext`. Dificulta las pruebas y la migración a Riverpod.
7. **No hay `domain/` ni pruebas** (no existe `test/`).
8. **Código muerto**: `correoCtrl`, `passCtrl` y `entrar()` en `login_controller.dart`; las cuatro dependencias sin uso; `lib/assets/images/example.jpg`.
9. **Lógica duplicada**: el cálculo de edad está en `SesionController.edad` y en `PerfilController._edad`; el formato `yyyy-MM-dd` y `dd/MM/yyyy` se repite en varios controllers. Candidatos a `Fmt`.
10. **Un solo perfil**: `iniciar()` toma `lista.first`; si la API devolviera varios perfiles, se ignora el resto.
11. **`ResultadoPage` lee `controller.registro.value` fuera de un `Obx`**, así que no reacciona a cambios (hoy funciona porque el valor se fija antes de navegar).
12. **Esperas artificiales**: 600 ms en `CargandoController` y 450 ms en `ConSkeleton`.
13. **Los modelos ocultan errores de formato**: si una fecha no se puede leer, `fromJson` usa `DateTime.now()` sin avisar.

**Mantenimiento**
14. **`withOpacity` obsoleto** (47 usos); la forma actual es `withValues(alpha: …)`.
15. **`google_sign_in` 6.3.0**: existe la 7.x con API distinta; actualizar implica reescribir `auth_service.dart`.
16. **`app_theme.dart` importa `material.dart` dos veces** (con y sin alias). Es inofensivo.
17. **El `README.md` está desactualizado** (ver el aviso al inicio).
18. **El zip incluye `build/` (~1 GB), `.dart_tool/` y `.git/`.** Para futuras revisiones basta con `lib/`, `pubspec.yaml`, `.env` sin valores y `README.md`.

---

## 12. Referencia para la migración GetX → Riverpod

| GetX (actual) | Riverpod (equivalente) |
|---|---|
| `GetxService` (`AuthService`, `ApiService`, `RegistroRepository`) | `Provider` simples en `providers/` |
| `SesionController` (estado de sesión + `conConsentimiento`) | `NotifierProvider` de sesión; `conConsentimiento` como método que recibe un callback para mostrar el diálogo |
| `HomeController` (`registros`, `ultimo`) | `AsyncNotifierProvider` para el historial + `StateProvider` para el resultado seleccionado |
| Controllers de formulario (`perfil`, `evaluacion`, `consulta`) | `Notifier` con estado inmutable; los `TextEditingController` se quedan en el widget |
| `Rx`/`Obx` | `ref.watch` en un `ConsumerWidget` |
| `Get.find` | `ref.read` / `ref.watch` |
| `Get.snackbar`, `Get.dialog` | `ScaffoldMessenger` y `showDialog` desde la pantalla, o un `Provider` de mensajes |
| `Get.toNamed`, `Get.offAllNamed` | `Navigator` o `go_router` |
| `InitialBinding`, `GetPage` | `ProviderScope` en `main.dart` y tabla de rutas |

Los archivos de `models/`, `data/services/pdf_service.dart` y casi todo `registro_repository.dart` no dependen de la interfaz y pasan sin cambios, salvo que dejan de ser `GetxService`.