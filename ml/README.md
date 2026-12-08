# ML · CardioPulse

Análisis de datos, comparación de modelos y entrenamiento del modelo de riesgo. Solo produce el artefacto que consume `api/`; no se ejecuta en producción.

## Estructura

```
ml/
├── data/raw/heart.csv           CSV original (no se modifica)
├── src/
│   ├── features.py              lista única de variables y rangos
│   ├── data.py                  carga, limpieza, validación y etiqueta `enfermedad`
│   ├── eda.py                   análisis exploratorio completo (imprime en consola)
│   ├── experiment_features.py   compara 8 contra 13 variables (imprime en consola)
│   └── train.py                 compara Random Forest y XGBoost, y exporta el ganador
└── reports/
    └── resumen.md               hallazgos del EDA y del experimento
```

`eda.py` y `experiment_features.py` no escriben archivos: imprimen en consola. Los hallazgos se resumen en `reports/resumen.md`.

## Cómo ejecutar

Desde `ml/src/`, con el entorno virtual de `api/` activo (tiene pandas, scikit-learn y xgboost):

```powershell
python data.py                  # comprueba la limpieza (302 registros tras eliminar 1 duplicado)
python eda.py                   # análisis exploratorio completo
python experiment_features.py   # 8 contra 13 variables
python train.py                 # entrena y exporta el modelo a ../api/artifacts/
```

`train.py` genera:

- `api/artifacts/random_forest-v1.joblib`: el modelo calibrado.
- `api/artifacts/metadata.json`: versión, variables, rangos, umbrales, métricas y datos para explicar.

Si `train.py` elige XGBoost en otra ejecución, el artefacto será `xgboost-v1.joblib`, y la API debe apuntar a ese nombre en `api/.env` (`MODEL_NAME`).

## Decisiones

- **8 variables de chequeo rutinario**, no 13: las que faltan requieren pruebas diagnósticas. Ver [ADR 0002](../docs/adr/0002-modelo-8-variables.md).
- **La etiqueta del CSV está invertida:** `target = 1` significa sin enfermedad. El modelo usa `enfermedad = 1 - target`. Ver [ADR 0003](../docs/adr/0003-etiqueta-invertida.md).
- **Random Forest es el modelo final**, con XGBoost como mejora evaluada. La regla es elegir el de mayor AUC en validación cruzada sobre el 80 %, y evaluar una sola vez en el 20 % restante.
- **Umbrales de categoría provisionales:** bajo < 20 %, moderado 20–49 %, elevado ≥ 50 %. Los valida un profesional clínico.

## Reglas

- **Sin datos de pacientes fuera de `ml/`.** El CSV solo vive aquí.
- **Deduplicar antes de dividir.** Un duplicado en entrenamiento y prueba infla las métricas.
- **Una sola lista de variables.** `features.py` es la fuente; la API lee el mismo orden desde `metadata.json`.
- **Verificar la etiqueta antes de entrenar.** El EDA (sección 3) confirma la codificación.

## Fuente

Heart Disease Dataset, subconjunto Cleveland (UCI). 303 registros, 14 columnas.

**Códigos fuera de la documentación:** `ca = 4` (5 filas en el CSV original) y `thal = 0` (2 filas). Se tratan como faltantes y se imputan dentro de cada pliegue del experimento.

**Pendiente:** confirmar la codificación de `cp` y `slope` en la fuente de Kaggle. Su correlación con la enfermedad no coincide con la codificación UCI.

## Resultados principales

Detalle completo en [`reports/resumen.md`](reports/resumen.md).

| Modelo | AUC (validación cruzada) | Brier |
|---|---|---|
| Random Forest (final) | 0.847 ± 0.002 | 0.158 |
| XGBoost | 0.823 ± 0.008 | 0.171 |

En el 20 % de prueba, Random Forest obtiene AUC 0.869.
