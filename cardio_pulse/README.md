# CardioPulse — guía del código

Aplicación Flutter de **estimación educativa del riesgo cardiovascular**. Permite crear un perfil, registrar chequeos con 8 variables clínicas, ver historial y gráficas, preparar consultas médicas y compartir un reporte con el médico mediante un enlace temporal.

> Herramienta educativa y preventiva. No sustituye el diagnóstico de un profesional de la salud.

Esta guía explica **qué hace cada carpeta y cada archivo de `lib/`**, cómo se conectan entre sí y cómo fluyen los datos. Está escrita para la versión migrada de **GetX a Riverpod**.

---

## Índice

1. [Mapa general](#mapa-general)
2. [Flujo de datos](#flujo-de-datos)
3. [Raíz del proyecto](#raíz-del-proyecto)
4. [`lib/main.dart`](#libmaindart)
5. [`lib/core/`](#libcore)
6. [`lib/data/`](#libdata)
7. [`lib/domain/`](#libdomain)
8. [`lib/application/`](#libapplication)
9. [`lib/presentation/`](#libpresentation)
10. [Cómo agregar una pantalla nueva](#cómo-agregar-una-pantalla-nueva)

---

## Mapa general

```
cardio_pulse/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── router/      → navegación y avisos globales
│   │   └── theme/       → colores, tipografía, formato de fechas
│   ├── data/
│   │   ├── models/      → clases que representan respuestas de la API
│   │   ├── services/    → HTTP, Google Sign-In, PDF
│   │   └── repositories/→ implementación de las llamadas a la API
│   ├── domain/
│   │   └── repositories/→ contrato (interfaz) del repositorio
│   ├── application/
│   │   ├── providers/   → providers de Riverpod (dependencias y estado de login)
│   │   └── notifiers/   → estado y lógica de cada pantalla
│   └── presentation/
│       ├── screens/     → pantallas completas
│       └── widgets/     → componentes reutilizables
├── .env                 → variables de entorno (no subir con credenciales)
├── .env.example         → plantilla de .env
├── pubspec.yaml         → dependencias y assets
└── README.md            → esta guía
```

La app está organizada en capas. Cada capa depende solo de las de abajo:

```
presentation  →  application  →  domain  ←  data
   (UI)          (estado)      (contrato)   (API / Google / PDF)
```

- **presentation** no llama a la API: lee el estado de los notifiers y dispara acciones.
- **application** contiene la lógica de cada pantalla. Usa el repositorio a través del contrato de `domain`.
- **data** implementa el contrato y habla con el servidor.

---

## Flujo de datos

Ejemplo: el usuario toca **Calcular riesgo** en un chequeo nuevo.

1. `EvaluacionPage` (presentation) recoge los valores de los campos y llama a `registroProvider.notifier.evaluar(datos)`.
2. `RegistroNotifier.evaluar` (application) pide el historial a `registroRepositoryProvider`, que devuelve la implementación `RegistroRepositoryImpl`.
3. `RegistroRepositoryImpl.evaluar` (data) hace `POST /v1/evaluaciones` mediante `ApiService`.
4. `ApiService` (data) agrega el token de Google en el encabezado `Authorization` con ayuda de `AuthService`.
5. La respuesta se convierte en `RegistroModel` y el notifier actualiza su `state`.
6. Riverpod avisa a las pantallas que observan ese estado (`ref.watch`), y `EvaluacionPage` navega a `/resultado`.

Si la API responde **403**, el notifier pide el consentimiento correspondiente con un diálogo (`mostrarDialogo`), guarda la decisión con `decidirConsentimiento` y reintenta la misma llamada una vez.

---

## Raíz del proyecto

| Archivo | Qué hace |
|---|---|
| `.env` | Variables de entorno cargadas al iniciar: `API_BASE_URL` (dirección de la API) y `GOOGLE_SERVER_CLIENT_ID` (Client ID web de Google). Se incluye como asset en `pubspec.yaml`, así que **no debe tener credenciales reales en un repositorio público**. |
| `.env.example` | Plantilla con los mismos nombres de variables y valores de ejemplo. |
| `pubspec.yaml` | Nombre del paquete, versión, dependencias y la lista de assets (`.env`). Se quitaron `get` y `get_storage` en la migración. |
| `analysis_options.yaml` | Reglas de análisis estático (lints) de Dart/Flutter. |
| `README.md` | Descripción general del proyecto y pasos para ejecutarlo. |

---

## `lib/main.dart`

Punto de entrada de la aplicación.

- **`main()`**: inicializa Flutter (`WidgetsFlutterBinding.ensureInitialized`), carga `.env` con `dotenv.load`, fija el estilo de la barra de estado (iconos oscuros por defecto) y arranca la app dentro de un `ProviderScope`. El `ProviderScope` es obligatorio para que Riverpod funcione.
- **`CardioPulseApp`**: `MaterialApp` con:
  - `theme: AppTheme.claro()`: tema general claro. Las pantallas oscuras (inicio, gráficas, menú) se pintan con `AppTheme.oscuro()` localmente.
  - `navigatorKey` y `scaffoldMessengerKey` de `app_router.dart`: permiten mostrar diálogos y avisos desde los notifiers, que no tienen `BuildContext`.
  - `initialRoute: Routes.login` y `onGenerateRoute: generarRuta`: la navegación se resuelve con las rutas de `app_router.dart`.

---

## `lib/core/`

Código transversal que no depende de la lógica de negocio.

### `core/router/app_routes.dart`

Clase `Routes` con las constantes de nombres de ruta (`/login`, `/home`, `/evaluacion`, etc.). Se usa en todas partes para evitar escribir cadenas a mano.

### `core/router/app_router.dart`

Centro de navegación y avisos globales.

- **`navigatorKey`** y **`scaffoldMessengerKey`**: claves globales asignadas en `main.dart`. Permiten acceder al `Navigator` y al `ScaffoldMessenger` aunque no haya un `BuildContext` disponible.
- **`_paginas`**: mapa de nombre de ruta → constructor de pantalla. Las pantallas de detalle (evaluación, resultado, gráficas, cuenta, reportes, consulta) se envuelven en `ConSkeleton` para mostrar un skeleton mientras cargan.
- **`generarRuta(RouteSettings)`**: función que `MaterialApp` llama para cada navegación. Construye un `PageRouteBuilder` con transición de desvanecimiento de 350 ms. Devuelve `null` si la ruta no existe.
- **`avisar(titulo, mensaje)`**: muestra un `SnackBar` flotante usando `scaffoldMessengerKey`. Sustituye a `Get.snackbar`.
- **`mostrarDialogo<T>(builder)`**: abre un `showDialog` usando el contexto de `navigatorKey`. Devuelve `null` si la app aún no tiene navegador. Sustituye a `Get.dialog`.

### `core/theme/app_theme.dart`

Diseño visual de la app.

- **`AppColors`**: paleta de la referencia visual (naranja `naranja`, carbón `carbon`, crema `cremaClaro`, salvia `salvia`, texto claro) y colores de categoría de riesgo (`bajo`, `moderado`, `elevado`). Incluye `categoria(String)` que devuelve el color según el texto de la categoría.
- **`AppTheme`**:
  - `claro()` y `oscuro()`: construyen un `ThemeData` completo (colores, botones, tarjetas, campos de texto). Se basan en `ColorScheme.fromSeed` con el naranja como semilla.
  - `campo(...)`: devuelve un `InputDecoration` estándar para los formularios (etiqueta, icono, sufijo, mensaje de error).
- **`Fmt`**: utilidades de fecha en español: `fechaHoy()` (ej. "Miércoles 9 de diciembre"), `fechaLarga(d)` (ej. "9 de diciembre de 2026") y `fechaCorta(d)` (ej. "9 dic").

---

## `lib/data/`

Todo lo que habla con el mundo exterior: servidor, Google y generación de archivos.

### `data/models/registro_model.dart`

Modelos de un chequeo y de sus factores.

- **`RegistroModel`**: un chequeo ya evaluado. Campos principales: `id`, `fecha`, `probabilidad` (0 a 1), `porcentaje` (probabilidad en %), `categoria` (texto), `factores` (lista de `FactorModel`). `fromJson` convierte la respuesta de la API.
- **`FactorModel`**: un factor que influye en el riesgo. `etiqueta` (nombre legible), `aumenta` (true si sube el riesgo) y `paraConsejos()`, que lo convierte al formato que espera `/v1/advice`. Tiene un mapa estático `nombres` que traduce el nombre técnico de cada variable (`chol`, `trestbps`, etc.) a texto legible.
- **`ConsejoModel`**: un consejo con `area` y `texto`.

### `data/models/comparacion_model.dart`

- **`ComparacionModel`**: resultado de comparar el último chequeo con el anterior. Contiene `diferenciaPuntos` (puntos porcentuales de cambio), `probAnterior`, `probReciente` y la lista `cambios` (variables que cambiaron, con valor antes y después). Lo usa la sección "Último frente al anterior" de gráficas.

### `data/models/reporte_model.dart`

- **`ReporteModel`**: un enlace para el médico ya creado (`id`, `expiraEn`, `vigente`).
- **`ReporteCreado`**: respuesta al crear un enlace. Incluye `token`, que **solo se muestra una vez** en el momento de crearlo.
- **`AccesosReporte`**: cuántas veces abrió el médico el reporte (`vecesAbierto`) y la lista de fechas de acceso (`accesos`).

### `data/services/api_service.dart`

Cliente HTTP único (`ApiService`), basado en **Dio**.

- **Constructor**: crea `Dio` con la URL base tomada de `API_BASE_URL` (o `http://localhost:8000` si no existe) y timeouts de 10 s de conexión y 20 s de respuesta.
- **Interceptor de petición**: antes de cada llamada pide el `idToken` de Google a `AuthService` y lo agrega como `Authorization: Bearer <token>`.
- **Interceptor de error**: si la respuesta es **401** (token vencido), pide un token nuevo con `forzar: true` y repite la petición **una sola vez** (marcada con `extra['retry']` para evitar bucles).
- **Métodos**: `get`, `post` y `delete`. Devuelven directamente el cuerpo de la respuesta (`.data`).
- **`ApiService.mensaje(e)`** (estático): convierte cualquier error en un texto para el usuario. Si FastAPI manda `detail`, lo muestra; si no hay conexión, dice "No se pudo conectar con el servidor".

### `data/services/auth_service.dart`

Inicio de sesión con Google (`AuthService`). Clase plana, sin estado de UI.

- **`googleSignIn`**: instancia de `GoogleSignIn` con los scopes `email` y `profile`. En Android usa `GOOGLE_SERVER_CLIENT_ID` como `serverClientId`; en web lo toma del `index.html`.
- **`signIn()`**: abre el selector de cuentas y devuelve la cuenta elegida, o `null` si el usuario cancela.
- **`idToken({forzar})`**: devuelve el token vigente. Si no hay sesión activa intenta `signInSilently`. Con `forzar` limpia la caché antes de pedir uno nuevo.
- **`logout()`**: cierra la sesión de Google.

### `data/services/pdf_service.dart`

- **`PdfService.generar(alias, edad, sexo, registros)`**: arma el PDF con el paquete `pdf` (datos del perfil y los chequeos del historial, usando `pw.Text`) y devuelve los bytes. La pantalla de gráficas lo comparte con `Printing.sharePdf`.

### `data/repositories/registro_repository_impl.dart`

Implementación de `RegistroRepository` (`RegistroRepositoryImpl`). **Es el único lugar donde se escriben las rutas de la API.** Cada método llama a `ApiService` y convierte la respuesta a un modelo.

Agrupado por tema:

- **Perfil y cuenta**: `pull` (`/v1/sync/pull`), `me` (`/v1/me`), `borrarCuenta`, `exportar` (`/v1/export`), `crearPerfil` (`/v1/perfiles`).
- **Consentimientos**: `consentimientos` y `decidirConsentimiento` (`/v1/consentimientos`).
- **Chequeos**: `evaluar` (`POST /v1/evaluaciones`), `historial` (`GET /v1/historial`).
- **Consultas**: `crearConsulta`, `guia` y `recomendaciones` de `/v1/perfiles/{id}/...`, y `consejos` (`/v1/advice`).
- **Gráficas**: `comparar`, `variables`, `riesgo` y `distribucion` (`/v1/graficas/...` y `/v1/historial/comparar`). Aceptan un parámetro opcional `desde` para filtrar por período.
- **Reportes**: `crearReporte`, `reportes`, `revocarReporte` y `accesosReporte`.

Las funciones auxiliares `_mapa` (convierte a `Map<String, dynamic>`) y las conversiones de `riesgo` toleran respuestas con distintos nombres de campo (`probabilidad`, `riesgo` o `valor`).

---

## `lib/domain/`

### `domain/repositories/registro_repository.dart`

Clase abstracta `RegistroRepository`: el **contrato** con todas las operaciones que necesita la app. Los notifiers dependen de esta interfaz, no de la implementación, lo que permite cambiar la fuente de datos o hacer pruebas con un repositorio falso sin tocar la lógica.

---

## `lib/application/`

Aquí vive el **estado** de la app. Cada pantalla que necesita datos tiene su notifier.

### `application/providers/auth_provider.dart`

- **`authServiceProvider`**: `Provider<AuthService>` que crea una instancia de `AuthService`.
- **`AuthState`**: estado del inicio de sesión: `cargando` y `error` (texto para mostrar).
- **`AuthNotifier` / `authProvider`**: método `loginGoogle()`. Pone `cargando` en `true`, llama a `signIn()` y devuelve `true` si el usuario eligió una cuenta. Si el usuario cancela o hay un error, deja el mensaje en `error`. Usa `ref.mounted` antes de cambiar el estado porque el provider es `autoDispose`.

La navegación no ocurre aquí: la pantalla de login decide a dónde ir según el resultado.

### `application/providers/registro_provider.dart`

Providers de infraestructura que el resto de la app consume:

- **`apiServiceProvider`**: crea `ApiService` con el `AuthService` que le da el token.
- **`registroRepositoryProvider`**: crea `RegistroRepositoryImpl` con el `ApiService`. Es lo que los notifiers leen para hablar con la API.

Si quieres sustituir la API por datos de prueba, basta con sobrescribir este provider en un `ProviderScope` de pruebas.

### `application/notifiers/registro_notifier.dart`

El notifier más importante. Maneja el **perfil activo, el historial y las evaluaciones**, y el flujo de consentimiento. Reemplaza a `SesionController` y `HomeController` de GetX.

- **`PerfilActivo`**: datos del perfil en memoria (`id`, `alias`, `nacimiento`, `sexo`). Calcula `edad` a partir de la fecha de nacimiento y `sexoTexto`. **No se guarda en el teléfono.**
- **`RegistroState`**: `perfil`, `registros` (ordenados del más reciente al más antiguo), `ultimo` (el chequeo que muestra la pantalla de resultado), `cargando`, y el getter `reciente`.
- **`RegistroNotifier`**:
  - `cargarPerfil()`: pide `/v1/sync/pull`. Devuelve `true` si ya hay perfil, `false` si hay que crearlo y `null` si hubo error.
  - `crearPerfil(nombre, nacimiento, sexo)`: crea el perfil en la API.
  - `cargarHistorial()`: pide el historial y lo ordena por fecha descendente.
  - `evaluar(datos)`: manda el chequeo, recarga el historial y deja el nuevo registro como `ultimo`.
  - `seleccionar(r)`: marca un chequeo del historial como `ultimo` para abrir su resultado.
  - `cambiarCuenta()` y `cerrarSesion()`: cierran la sesión de Google y limpian el estado. `cambiarCuenta` además abre el selector de cuentas.
  - `conConsentimiento(accion, tipo)`: **método central de la app**. Ejecuta una llamada; si la API responde 403 muestra el diálogo del tipo indicado (`sincronizacion`, `compartir_reporte` o `gemini`), guarda la decisión y repite la llamada. Cualquier otro error se muestra con `avisar`. Las demás notifiers lo usan para todas sus llamadas.
- **`registroProvider`**: `NotifierProvider` global (no `autoDispose`), porque el perfil y el historial deben sobrevivir a la navegación.

### `application/notifiers/resultado_notifier.dart`

- **`ResultadoState`**: lista de `consejos` y bandera `cargando`.
- **`ResultadoNotifier.cargarConsejos(registro)`**: pide consejos a `/v1/advice` a partir de los factores del chequeo. Si falla, deja la lista vacía sin mostrar error, porque los consejos son opcionales.
- **`resultadoProvider`**: `autoDispose`, se limpia al salir de la pantalla de resultado.

### `application/notifiers/graficas_notifier.dart`

Carga y prepara los datos de la pantalla de gráficas.

- **`GraficasState`**: `periodo` (0 semana, 1 mes, 2 año), `serie` (probabilidades para la línea), `distribucion` (conteo por categoría), `variables` (valores clínicos por variable), `comparacion`, y las banderas `cargando` y `generandoPdf`.
- **`cargar()`**: calcula la fecha de inicio según el período (`_dias = [7, 30, 365]`) y pide riesgo, distribución y variables clínicas (`chol`, `trestbps`, `thalach`). Si hay al menos dos chequeos, pide la comparación del último con el anterior. La serie se recorta a los **8 últimos** puntos.
- **`_valoresPorVariable`**: convierte la respuesta `{variable: [{fecha, valor}]}` en `{variable: [valor]}`, descartando los nulos.
- **`cambiarPeriodo(i)`**: cambia el período y vuelve a cargar.
- **`descargarPdf()`**: genera el PDF con todos los registros del historial y lo comparte. Si no hay registros, avisa.
- **`graficasProvider`**: `autoDispose`.

### `application/notifiers/consulta_notifier.dart`

Lógica de "Mi consulta".

- **Listas estáticas `doctores` y `motivos`**: opciones de los combos del formulario. Los nombres de doctores son de ejemplo.
- **`ConsultaState`**: fecha de la consulta, banderas de guardado y carga, `preguntas` y `avisoGuia` (guía para el médico), `consejos` y `fuenteConsejos` (`gemini` o `reglas`).
- **`cargarGuia()`**: pide preguntas sugeridas para el médico según el perfil.
- **`recomendar()`**: pide recomendaciones. Requiere consentimiento de tipo `gemini`; si no hay clave de IA en el servidor, la API usa reglas fijas (lo indica `fuenteConsejos`).
- **`guardar(profesional, motivo, notas)`**: registra la visita en `/v1/consultas`. Los campos vacíos se envían como `null`.
- **`consultaProvider`**: `autoDispose`.

### `application/notifiers/reportes_notifier.dart`

Enlaces para el médico.

- **`ReportesState`**: días de vigencia elegidos (`dias`), lista de `reportes`, y banderas `cargando` y `creando`.
- **`crear()`**: pide un enlace con consentimiento de tipo `compartir_reporte`. El token se copia al portapapeles y se muestra en un diálogo **una sola vez**, porque la API no lo vuelve a entregar.
- **`revocar(rep)`**: pide confirmación y revoca el enlace.
- **`verAccesos(rep)`**: muestra cuántas veces abrió el médico el reporte y cuándo.
- **`reportesProvider`**: `autoDispose`.

### `application/notifiers/cuenta_notifier.dart`

Pantalla "Mi cuenta".

- **`CuentaState`**: fecha de creación de la cuenta, mapa de `consentimientos` (cada uno con su bandera `vigente`), y banderas de carga y exportación.
- **`vigente(tipo)`**: indica si un permiso está activo.
- **`cargar()`**: pide datos de la cuenta y consentimientos.
- **`exportar()`**: pide `/v1/export` y copia el JSON completo al portapapeles.
- **`borrarCuenta()`**: pide confirmación, borra la cuenta en el servidor y cierra la sesión local. Devuelve `true` si se borró para que la pantalla navegue a login.
- **`revocar(tipo)`**: desactiva un permiso (guarda una fila nueva con `aceptado: false`) y recarga.
- **`cuentaProvider`**: `autoDispose`.

---

## `lib/presentation/`

Todo lo que se ve. Las pantallas leen el estado con `ref.watch` y disparan acciones con `ref.read(...notifier)`.

### `presentation/screens/login_page.dart`

`ConsumerWidget`. Muestra la portada (anillos concéntricos con un corazón) y el botón **Continuar con Google**.

- Al tocar el botón llama a `_entrar`, que usa `authProvider.notifier.loginGoogle()`.
- Si el login funciona, navega a `/cargando` reemplazando toda la pila.
- Si falla, muestra el error con `avisar`.

### `presentation/screens/cargando_page.dart`

`ConsumerStatefulWidget`. Muestra solo un skeleton mientras decide a dónde ir. Después del primer frame:

1. Si no hay perfil en memoria, pide `cargarPerfil()`:
   - `null` (error o consentimiento rechazado) → `/login`.
   - `false` (no hay perfil) → `/perfil`.
2. Si hay perfil, carga el historial.
3. Espera un mínimo de 600 ms para que el skeleton no parpadee, y va a `/home`.

### `presentation/screens/perfil_page.dart`

`ConsumerStatefulWidget`. Formulario del primer ingreso: nombre (obligatorio, mínimo 2 letras), fecha de nacimiento (la edad debe estar entre 18 y 100) y sexo. Los errores se validan en `_validar()`. Al guardar llama a `crearPerfil` y navega a `/cargando`.

Los campos (`_nombre`, `_nacimiento`, `_sexo`) viven en el `State` del widget, porque son estado de formulario y no hace falta compartirlos.

### `presentation/screens/home.dart`

`ConsumerWidget`. Pantalla principal con tema oscuro:

- Cabecera con fecha, contador de chequeos y botón de menú (abre el `MenuUsuario` como drawer derecho).
- Saludo con el alias.
- Panel salvia con tres tarjetas de resumen (chequeos, último riesgo, categoría) y la lista del historial.
- Tirar hacia abajo recarga el historial.
- Tocar un chequeo lo marca como `ultimo` y abre `/resultado`.
- Barra inferior con Inicio y Gráficas, y botón **+** para un chequeo nuevo.

Las clases auxiliares `_Contenido` y `_TarjetaChequeo` separan el panel y cada fila del historial.

### `presentation/screens/evaluacion_page.dart`

`ConsumerStatefulWidget`. Formulario del **nuevo chequeo**. Edad y sexo vienen del perfil y solo se muestran. Las demás variables:

| Campo | Control | Rango |
|---|---|---|
| Dolor torácico (`cp`) | 4 botones 0–3 | — |
| Presión en reposo (`trestbps`) | número | 80–250 |
| Colesterol (`chol`) | número | 100–600 |
| Frecuencia máxima (`thalach`) | número | 60–220 |
| Glucosa en ayunas (`fbs`) | interruptor | 0 o 1 |
| Angina por ejercicio (`exang`) | interruptor | 0 o 1 |

`_entero(...)` valida cada número y avisa si está fuera de rango. `_enviar()` arma el mapa con los nombres que espera la API, llama a `evaluar` y, si funciona, reemplaza la pantalla por `/resultado`.

Las clases `_Campo` (tarjeta con icono, título, descripción y el control) y `_Interruptor` son solo presentación.

### `presentation/screens/resultado_page.dart`

`ConsumerStatefulWidget`. Muestra el resultado de `registroProvider.ultimo`:

- Anillo con la probabilidad (`GraficaRueda`) y chip de categoría.
- Sección **Qué influyó más** con los factores (flecha y etiqueta "AUMENTA" o "DISMINUYE").
- Sección **Consejos**, que carga `resultadoProvider`. Muestra un skeleton mientras espera.
- Botón **Volver al inicio**, que regresa con `popUntil` a `/home`.

Al abrir la pantalla pide los consejos en `addPostFrameCallback`, para no cambiar estado durante la construcción.

### `presentation/screens/graficas_page.dart`

`ConsumerStatefulWidget`. Pantalla de gráficas con tema oscuro:

- Pestañas **Semana / Mes / Año** que llaman a `cambiarPeriodo`.
- **Último riesgo**: anillo con la probabilidad más reciente.
- **Evolución de mi riesgo**: línea con hasta 8 puntos (`GraficaLineal`). Pide al menos dos chequeos.
- **Distribución por categoría**: chips con el conteo por categoría.
- **Último frente al anterior**: diferencia en puntos y variables que cambiaron. Solo aparece si hay comparación.
- **Mis valores clínicos**: último valor y número de registros de cada variable.
- **Reporte en PDF**: botón que llama a `descargarPdf`.

Cada tarjeta tiene un botón **i** que abre una hoja inferior (`showModalBottomSheet`) con la explicación de cómo se calcula. Esos textos están en el propio código, junto a cada tarjeta.

### `presentation/screens/consulta_page.dart`

`ConsumerStatefulWidget`. Tres tarjetas:

1. **Registrar consulta**: fecha, profesional y motivo (combos con `CampoCombo`), y notas. Los `TextEditingController` viven aquí y se liberan en `dispose`. Al guardar con éxito limpia los campos.
2. **Preguntas para tu médico**: lista generada desde la guía de la API.
3. **Recomendaciones**: botón que pide consejos (con IA si hay consentimiento, o reglas fijas). Muestra de qué fuente vienen.

### `presentation/screens/reportes_page.dart`

`ConsumerStatefulWidget`. Pantalla "Para mi médico":

- Chips para elegir 7, 15 o 30 días de vigencia.
- Botón **Crear enlace**.
- Lista de enlaces con estado (activo o vencido), fecha de vencimiento y botones **Ver accesos** y **Revocar**.

`_TarjetaReporte` recibe los callbacks ya preparados, así no conoce el notifier.

### `presentation/screens/cuenta_page.dart`

`ConsumerStatefulWidget`. Cuatro tarjetas:

1. **Cuenta**: fecha de creación.
2. **Permisos**: lista de los tres consentimientos, cada uno con **Revocar** si está activo.
3. **Mis datos**: exportar a JSON.
4. **Eliminar cuenta**: botón rojo. Tras confirmar, navega a login.

### `presentation/screens/perfil_page.dart` y `presentation/widgets/menu_usuario.dart`

El menú lateral (`MenuUsuario`) muestra la foto, nombre y correo de la cuenta de Google, y la edad, fecha de nacimiento y sexo del perfil. Desde aquí se va a consulta, reportes y cuenta, y se puede **cambiar de cuenta** o **cerrar sesión**.

Antes de cerrar el menú, el código guarda el `Navigator` y el notifier en variables. Esto evita usar `ref` después de que el widget se destruye, que es uno de los errores típicos al migrar de GetX.

### `presentation/widgets/`

Componentes reutilizables, sin lógica de negocio:

| Archivo | Componente | Uso |
|---|---|---|
| `barra_inferior.dart` | `BarraInferior` | Barra flotante negra con tres botones circulares (Inicio, Nuevo chequeo, Gráficas). El botón activo se resalta en amarillo. |
| `campo_combo.dart` | `CampoCombo` | Campo de texto con sugerencias de una lista, usado en consulta. |
| `chip_categoria.dart` | `ChipCategoria`, `colorCategoria()` | Etiqueta con el color de la categoría de riesgo. `colorCategoria` devuelve el color según el texto. |
| `encabezado.dart` | `Encabezado` | Cabecera de pantalla: botón atrás redondo, título grande, subtítulo y acciones opcionales. |
| `grafica_rueda.dart` | `GraficaRueda` | Anillo que muestra un porcentaje, dibujado con `CustomPainter` (`_RuedaPainter`). |
| `grafica_lineal.dart` | `GraficaLineal` | Línea con los puntos de la evolución del riesgo, dibujada con `CustomPainter` (`_LineaPainter`). |
| `panel_pantalla.dart` | `PanelPantalla`, `TarjetaPanel`, `NotaPanel` | Estructura común de las pantallas de cuenta, reportes y consulta: fondo salvia, título, lista con refresco, tarjetas y notas de aviso. |
| `skeleton.dart` | `Shimmer`, `SkeletonBox`, `SkeletonFila`, `SkeletonLista`, `SkeletonTarjeta`, `PantallaSkeleton`, `ConSkeleton`, `SkeletonTipo` | Esqueletos de carga con efecto de brillo (`Shimmer`) y bloques reutilizables. `ConSkeleton` muestra el esqueleto del tipo indicado mientras la pantalla carga. |
| `tarjeta_dato.dart` | `TarjetaDato` | Tarjeta pequeña con icono, valor y etiqueta, usada en el resumen de inicio. |

---

## Cómo agregar una pantalla nueva

1. **Ruta**: agrega la constante en `core/router/app_routes.dart` y su entrada en `_paginas` dentro de `app_router.dart`.
2. **Llamadas a la API**: si necesita un endpoint nuevo, agrégalo a `RegistroRepository` (contrato) y a `RegistroRepositoryImpl`.
3. **Estado**: crea un notifier en `application/notifiers/`, con su `State` y su `NotifierProvider.autoDispose`. Para las llamadas usa `registroProvider.notifier.conConsentimiento(...)` si requiere permiso.
4. **Pantalla**: en `presentation/screens/` usa `ConsumerWidget` o `ConsumerStatefulWidget`. Lee el estado con `ref.watch` y dispara acciones con `ref.read`.
5. **Navegación**: usa `Navigator.of(context).pushNamed(Routes.nueva)`. Para avisos o diálogos desde un notifier usa `avisar` y `mostrarDialogo`.