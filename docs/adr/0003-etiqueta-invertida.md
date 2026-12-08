# ADR 0003 · La etiqueta del CSV está invertida; el modelo usa `enfermedad = 1 - target`

**Estado:** aceptada
**Fecha:** 2026-11-29

## Contexto

El archivo `ml/data/raw/heart.csv` (copia del dataset de Kaggle, 303 registros) tiene una columna `target`. La documentación del dataset UCI dice que `target` (o `num`) vale 0 cuando no hay enfermedad y mayor que 0 cuando sí la hay.

En la versión de Kaggle, `target = 1` aparece en 165 registros y `target = 0` en 138. Si `target = 1` significara enfermedad, las variables de riesgo deberían correlacionar positivamente con `target`. No lo hacen.

Evidencia (`ml/src/eda.py`, sección 3, resumida en `ml/reports/resumen.md`):

| Variable | Dirección clínica esperada | Spearman con `target` | Coincide con `target = 1` como enfermedad |
|---|---|---|---|
| age | aumenta | −0.235 | No |
| sex | aumenta | −0.284 | No |
| trestbps | aumenta | −0.123 | No |
| chol | aumenta | −0.117 | No |
| fbs | aumenta | −0.027 | No |
| exang | aumenta | −0.436 | No |
| oldpeak | aumenta | −0.420 | No |
| ca | aumenta | −0.467 | No |
| thalach | reduce | +0.426 | No |

Las 9 variables van en sentido contrario. Además, las mujeres (`sex = 0`) tienen tasa de `target = 1` de 75 %, y los hombres, 45 %. Es el patrón de un grupo sano.

Este hallazgo coincide con una advertencia sobre la versión de Kaggle del dataset.

## Decisión

1. **`target` se conserva tal como viene en el CSV.** No se modifica el archivo original.
2. **El modelo predice `enfermedad = 1 - target`**, donde `1` significa presencia de enfermedad coronaria. La columna se crea en `ml/src/data.py` con `add_disease_label()`.
3. **Ningún script puede usar `target` directamente como enfermedad.** Esto está documentado en `ml/src/features.py` y en `ml/README.md`.
4. **La API y el artefacto usan solo `enfermedad`.** Así la probabilidad que ve el usuario corresponde a enfermedad.

## Consecuencias

- Si la etiqueta no se invierte, el modelo daría riesgo alto a personas sanas y riesgo bajo a enfermos. El error sería grave y silencioso, porque las métricas AUC serían casi las mismas con el signo cambiado.
- La distribución que reporta el modelo es: 138 casos con enfermedad (45.7 %) y 164 sin ella, tras eliminar el duplicado.
- Cualquier dataset nuevo debe pasar por la misma comprobación de consistencia antes de entrenar. El EDA sirve para eso.
- Pendiente: confirmar la codificación de `cp` y `slope`. Su correlación con enfermedad no coincide con la codificación UCI original, y no está verificada en la fuente de Kaggle.

## Referencias

- Función de conversión: `ml/src/data.py` (`add_disease_label`).
- Comprobación de consistencia: `ml/src/eda.py` (sección 3).
- Hallazgos: `ml/reports/resumen.md`.
- Decisión sobre variables: [ADR 0002](0002-modelo-8-variables.md).
