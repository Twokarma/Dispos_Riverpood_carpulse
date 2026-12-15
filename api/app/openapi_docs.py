"""Documentación de cada endpoint para Swagger y el contrato OpenAPI.

Las descripciones viven aquí, en un solo lugar, y se aplican a las rutas al arrancar la app.
Cada entrada indica si requiere token de Google (🔒) y qué consentimiento necesita.
"""

from fastapi.routing import APIRoute

API_DESCRIPTION = """
CardioPulse: estimación educativa del riesgo cardiovascular, con historial, gráficas y reportes para el médico.

**Cómo autenticarse.** Las rutas marcadas con 🔒 requieren el token de Google (ID token) en el botón **Authorize**, sin la palabra `Bearer`.

**Consentimientos.** Sincronización, compartir reportes y Gemini exigen aceptar el consentimiento correspondiente en `/v1/consentimientos`. Sin él, la API responde 403.

**Orden recomendado de prueba.** Ver el README de `api/` (sección *Flujo de prueba*).

**Aviso.** Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.
"""

# (método, ruta) -> (resumen, descripción). Se aplica con apply_docs(app).
ROUTE_DOCS: dict[tuple[str, str], tuple[str, str]] = {
    ("GET", "/health"): (
        "Estado del servicio",
        "Confirma que la API responde. No requiere autenticación.",
    ),
    ("GET", "/v1/model"): (
        "Información del modelo activo",
        "Versión del modelo, variables con sus rangos válidos, categorías de riesgo, métricas de validación y limitaciones. La app lo usa para validar el formulario.",
    ),
    ("POST", "/v1/predict"): (
        "Calcular el riesgo de un chequeo (sin guardar)",
        "Recibe los datos de un chequeo y devuelve la probabilidad, la categoría y los factores que más influyen. **No guarda nada.** Para guardar la evaluación, usa `POST /v1/evaluaciones`.",
    ),
    ("POST", "/v1/advice"): (
        "Consejos generales por reglas",
        "Devuelve hasta tres consejos según los factores que recibe. Usa solo reglas locales, sin cuenta y sin enviar datos a terceros. Para consejos personalizados con Gemini, usa `POST /v1/perfiles/{perfil_id}/recomendaciones`.",
    ),
    ("GET", "/v1/me"): (
        "🔒 Ver mi cuenta",
        "Devuelve tu identificador de cuenta. La primera vez que entras, la cuenta se crea automáticamente.",
    ),
    ("DELETE", "/v1/me"): (
        "🔒 Borrar mi cuenta y todos mis datos",
        "Borra la cuenta, perfiles, consultas, evaluaciones, consentimientos y reportes compartidos. Es inmediato y no tiene periodo de retención.",
    ),
    ("GET", "/v1/consentimientos"): (
        "🔒 Ver mis consentimientos",
        "Indica para cada consentimiento (sincronización, compartir reporte y Gemini) si está vigente y cuál es la versión actual.",
    ),
    ("POST", "/v1/consentimientos"): (
        "🔒 Aceptar o revocar un consentimiento",
        "Registra tu decisión. Aceptar y revocar se guardan como filas nuevas, así queda el historial. Responde 422 si la versión no es la vigente o el tipo no existe.",
    ),
    ("POST", "/v1/sync/push"): (
        "🔒 Enviar cambios del dispositivo (sincronización)",
        "Envía perfiles, consultas y evaluaciones del dispositivo. Requiere consentimiento de sincronización. Las evaluaciones son inmutables; perfiles y consultas se resuelven por fecha de cambio. Los rechazados (de otra cuenta o inconsistentes) vienen en `rechazados`.",
    ),
    ("GET", "/v1/sync/pull"): (
        "🔒 Recibir cambios del servidor (sincronización)",
        "Devuelve perfiles, consultas y evaluaciones modificados después de `desde`, incluidos los borrados. Sin `desde` devuelve todo. Requiere consentimiento de sincronización.",
    ),
    ("POST", "/v1/perfiles"): (
        "🔒 Crear un perfil",
        "Crea un perfil para tu cuenta. Requiere consentimiento de sincronización. Devuelve el `id` que usarás en los demás pasos.",
    ),
    ("POST", "/v1/consultas"): (
        "🔒 Registrar una consulta médica",
        "Registra una consulta en uno de tus perfiles. Es opcional: sirve para asociar evaluaciones a una visita. Requiere consentimiento de sincronización.",
    ),
    ("POST", "/v1/evaluaciones"): (
        "🔒 Evaluar y guardar un chequeo",
        "El servidor calcula la probabilidad y los factores con el modelo, y guarda la evaluación. Puedes asociarla a una consulta de ese mismo perfil. Requiere consentimiento de sincronización.",
    ),
    ("GET", "/v1/historial"): (
        "🔒 Historial de evaluaciones de un perfil",
        "Evaluaciones de un perfil propio, en orden cronológico, con sus factores. Filtra con `desde` y `hasta`.",
    ),
    ("GET", "/v1/historial/comparar"): (
        "🔒 Comparar dos evaluaciones",
        "Compara dos evaluaciones propias: diferencia de riesgo en puntos y variables que cambiaron. No importa el orden en que pidas `a` y `b`.",
    ),
    ("GET", "/v1/graficas/riesgo"): (
        "🔒 Serie de riesgo en el tiempo",
        "Puntos {fecha, probabilidad} para la gráfica de evolución del riesgo.",
    ),
    ("GET", "/v1/graficas/variables"): (
        "🔒 Serie de variables clínicas en el tiempo",
        "Valores de una o más variables (separadas por coma, p. ej. `chol,trestbps`) para graficarlas. 422 si el nombre no existe.",
    ),
    ("GET", "/v1/graficas/distribucion"): (
        "🔒 Cantidad de evaluaciones por categoría",
        "Cuántas evaluaciones hay en bajo, moderado y elevado. Para gráficas de pastel o barras.",
    ),
    ("GET", "/v1/perfiles/{perfil_id}/guia"): (
        "🔒 Guía de preguntas para la consulta",
        "Preguntas para llevar a la consulta médica, elegidas según los factores de la última evaluación del perfil. Son reglas fijas, no usan Gemini.",
    ),
    ("POST", "/v1/perfiles/{perfil_id}/recomendaciones"): (
        "🔒 Recomendaciones personalizadas (Gemini)",
        "Consejos a partir de los factores de la última evaluación. Requiere consentimiento de Gemini. Si hay clave de Gemini y la respuesta es válida, `fuente` es `gemini`; si no, `reglas`. Nada se guarda.",
    ),
    ("POST", "/v1/reportes"): (
        "🔒 Crear enlace de reporte para el médico",
        "Crea un enlace de solo lectura para un perfil propio, válido hasta 30 días. El `token` solo se muestra en esta respuesta. Requiere consentimiento de compartir reporte.",
    ),
    ("GET", "/v1/reportes"): (
        "🔒 Listar mis reportes activos",
        "Reportes no revocados y no vencidos.",
    ),
    ("GET", "/v1/reportes/publico/{token}"): (
        "Ver reporte compartido (médico, sin cuenta)",
        "Muestra el reporte con la última evaluación, el historial, las consultas y preguntas para el médico. No requiere cuenta: el enlace contiene el token secreto. 404 si expiró o fue revocado. Cada apertura queda registrada. Si el cliente pide `text/html` (un navegador), responde una página legible; si no, JSON.",
    ),
    ("GET", "/v1/reportes/{report_id}/accesos"): (
        "🔒 Ver cuándo se abrió un reporte",
        "Fechas de cada apertura de un reporte propio, con el total.",
    ),
    ("DELETE", "/v1/reportes/{report_id}"): (
        "🔒 Revocar un reporte",
        "Revoca un reporte propio. Después, el enlace responde 404.",
    ),
    ("GET", "/v1/export"): (
        "🔒 Exportar todos mis datos",
        "Devuelve en un solo JSON tus perfiles, consultas, evaluaciones con factores, consentimientos y reportes (sin los tokens).",
    ),
}


# Qué hace: asigna resumen y descripción a cada ruta documentada.
# Devuelve: nada; modifica las rutas de la aplicación en memoria.
def apply_docs(app) -> None:
    for route in app.routes:
        if not isinstance(route, APIRoute):
            continue
        for method in route.methods:
            doc = ROUTE_DOCS.get((method, route.path))
            if doc:
                route.summary, route.description = doc
                break
