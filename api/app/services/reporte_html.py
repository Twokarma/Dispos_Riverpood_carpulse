"""Página HTML del reporte compartido, para que el médico lo lea en el navegador."""

from __future__ import annotations

from datetime import datetime
from html import escape

from app.services.predictor import FEATURE_LABELS

# Mismos colores que la app (AppColors en Flutter).
_COLORES_CATEGORIA = {"bajo": "#6E9B4B", "moderado": "#E8A93A", "elevado": "#D2452F"}
_SEXO = {0: "Mujer", 1: "Hombre"}

_ESTILOS = """
* { box-sizing: border-box; }
body { margin: 0; background: #E6E8CB; color: #272723;
       font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; line-height: 1.45; }
main { max-width: 760px; margin: 0 auto; padding: 24px 16px 40px; }
header { background: #272723; color: #F3F1D5; border-radius: 24px; padding: 22px 24px; }
header h1 { margin: 0 0 4px; font-size: 24px; }
header p { margin: 0; opacity: .8; font-size: 14px; }
.marca { color: #EE6B3C; }
section { background: #FBF9DC; border-radius: 20px; padding: 18px 20px; margin-top: 14px; }
h2 { font-size: 17px; margin: 0 0 12px; }
.riesgo { display: flex; align-items: center; gap: 18px; flex-wrap: wrap; }
.porcentaje { font-size: 44px; font-weight: 800; }
.chip { display: inline-block; padding: 4px 12px; border-radius: 999px; color: #fff;
        font-weight: 700; font-size: 13px; text-transform: capitalize; }
table { width: 100%; border-collapse: collapse; font-size: 14px; }
th, td { text-align: left; padding: 8px 6px; border-bottom: 1px solid rgba(39,39,35,.12); }
th { font-size: 12px; text-transform: uppercase; letter-spacing: .03em; opacity: .7; }
ul { margin: 0; padding-left: 20px; }
li { margin-bottom: 6px; }
.vacio { opacity: .65; margin: 0; }
.aviso { font-size: 13px; opacity: .8; }
footer { text-align: center; font-size: 12px; opacity: .6; margin-top: 18px; }
"""


def _fecha(iso: str | None) -> str:
    """'2026-12-15T10:00:00+00:00' -> '15/12/2026'. Si no se puede leer, devuelve el texto tal cual."""
    if not iso:
        return "-"
    try:
        return datetime.fromisoformat(iso).strftime("%d/%m/%Y")
    except ValueError:
        return escape(iso)


def _porcentaje(probabilidad: float | None) -> str:
    return "-" if probabilidad is None else f"{round(probabilidad * 100)} %"


def _chip(categoria: str | None) -> str:
    if not categoria:
        return "-"
    color = _COLORES_CATEGORIA.get(categoria, "#8A8A80")
    return f'<span class="chip" style="background:{color}">{escape(categoria)}</span>'


def _pagina(titulo: str, cuerpo: str) -> str:
    return f"""<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>{escape(titulo)}</title>
<style>{_ESTILOS}</style>
</head>
<body>
<main>
{cuerpo}
<footer>Generado por <strong>CardioPulse</strong></footer>
</main>
</body>
</html>"""


def render_reporte(reporte: dict) -> str:
    """Convierte el diccionario de reportes.read_public_report en una página HTML.

    Todo texto que viene de la base (alias, motivos, profesionales) se escapa,
    porque lo escribe el usuario y se muestra en el navegador del médico.
    """
    perfil = reporte.get("perfil") or {}
    alias = escape(perfil.get("alias") or "Paciente")
    sexo = _SEXO.get(perfil.get("sexo"), "-")

    ultima = reporte.get("ultima_evaluacion")
    if ultima:
        factores = [escape(FEATURE_LABELS.get(v, v)) for v in ultima.get("factores_que_aumentan", [])]
        lista_factores = (
            "<ul>" + "".join(f"<li>{f}</li>" for f in factores) + "</ul>"
            if factores
            else '<p class="vacio">Ningún factor aumentó el riesgo.</p>'
        )
        bloque_ultima = f"""
<section>
  <h2>Última evaluación · {_fecha(ultima.get("fecha"))}</h2>
  <div class="riesgo">
    <span class="porcentaje">{_porcentaje(ultima.get("probabilidad"))}</span>
    {_chip(ultima.get("categoria"))}
  </div>
  <h2 style="margin-top:16px">Factores que aumentan el riesgo</h2>
  {lista_factores}
</section>"""
    else:
        bloque_ultima = """
<section>
  <h2>Última evaluación</h2>
  <p class="vacio">El paciente aún no tiene chequeos registrados.</p>
</section>"""

    historial = reporte.get("historial") or []
    if historial:
        filas = "".join(
            f"<tr><td>{_fecha(e.get('fecha'))}</td><td>{_porcentaje(e.get('probabilidad'))}</td>"
            f"<td>{_chip(e.get('categoria'))}</td></tr>"
            for e in historial
        )
        bloque_historial = f"""
<section>
  <h2>Historial de chequeos</h2>
  <table>
    <thead><tr><th>Fecha</th><th>Riesgo</th><th>Categoría</th></tr></thead>
    <tbody>{filas}</tbody>
  </table>
</section>"""
    else:
        bloque_historial = ""

    consultas = reporte.get("consultas") or []
    if consultas:
        filas = "".join(
            f"<tr><td>{_fecha(c.get('fecha'))}</td><td>{escape(c.get('profesional') or '-')}</td>"
            f"<td>{escape(c.get('motivo') or '-')}</td></tr>"
            for c in consultas
        )
        bloque_consultas = f"""
<section>
  <h2>Consultas registradas</h2>
  <table>
    <thead><tr><th>Fecha</th><th>Profesional</th><th>Motivo</th></tr></thead>
    <tbody>{filas}</tbody>
  </table>
</section>"""
    else:
        bloque_consultas = ""

    preguntas = reporte.get("preguntas_para_el_medico") or []
    bloque_preguntas = (
        "<section><h2>Preguntas que el paciente quiere hacer</h2><ul>"
        + "".join(f"<li>{escape(p)}</li>" for p in preguntas)
        + "</ul></section>"
        if preguntas
        else ""
    )

    cuerpo = f"""
<header>
  <h1><span class="marca">&#9829;</span> Reporte de {alias}</h1>
  <p>Sexo: {sexo} · Generado el {_fecha(reporte.get("generado_en"))}</p>
</header>
{bloque_ultima}
{bloque_historial}
{bloque_consultas}
{bloque_preguntas}
<section class="aviso">{escape(reporte.get("aviso") or "")}</section>"""
    return _pagina(f"Reporte CardioPulse · {perfil.get('alias') or 'Paciente'}", cuerpo)


def render_no_disponible() -> str:
    """Página para enlaces que no existen, vencieron o fueron revocados."""
    cuerpo = """
<header>
  <h1><span class="marca">&#9829;</span> Enlace no disponible</h1>
  <p>Este reporte no existe, ya venció o el paciente lo revocó.</p>
</header>
<section class="aviso">Pide al paciente que genere un enlace nuevo desde la app CardioPulse.</section>"""
    return _pagina("Reporte no disponible · CardioPulse", cuerpo)
