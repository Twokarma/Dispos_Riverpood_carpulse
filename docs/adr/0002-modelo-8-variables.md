# ADR 0002 · El modelo usa 8 variables de chequeo rutinario

**Estado:** aceptada, con actualización del 2026-11-29 sobre el algoritmo final
**Fecha original:** 2026-11-29

## Contexto

El dataset tiene 13 variables. El formulario de la app solo puede pedir datos que existen en un chequeo rutinario. Cinco variables (`restecg`, `oldpeak`, `slope`, `ca`, `thal`) requieren pruebas de diagnóstico como electrocardiograma de esfuerzo, fluoroscopia o prueba de talio.

El experimento `ml/src/experiment_features.py` midió ambas opciones con la misma validación (5 pliegues × 5 repeticiones), con regresión logística y Random Forest:

| Conjunto | Modelo | AUC | Brier | Sensibilidad | AUC en ≥55 años |
|---|---|---|---|---|---|
| 8 variables | Regresión logística | 0.855 | 0.153 | 0.726 | 0.804 |
| 8 variables | Random Forest | 0.855 | 0.155 | 0.722 | 0.793 |
| 13 variables | Regresión logística | 0.910 | 0.116 | 0.777 | 0.880 |
| 13 variables | Random Forest | 0.910 | 0.123 | 0.764 | 0.867 |

## Decisión

El modelo usa las 8 variables de chequeo rutinario: `age`, `sex`, `cp`, `trestbps`, `chol`, `fbs`, `thalach` y `exang`. La lista vive en `ml/src/features.py`.

**Algoritmo final: Random Forest calibrado (modelo base).** XGBoost se compara como mejora. La regla es elegir el modelo con mayor AUC en validación cruzada sobre el 80 % de los datos, y evaluar una sola vez en el 20 % restante. Esa regla está implementada en `ml/src/train.py`.

Resultados de `train.py`:

| Modelo | AUC (validación cruzada) | Brier | Sensibilidad (≥ 50 %) |
|---|---|---|---|
| Random Forest (base) | 0.847 ± 0.002 | 0.158 | 0.735 |
| XGBoost (mejora) | 0.823 ± 0.008 | 0.171 | 0.711 |

En la prueba del 20 %, Random Forest obtuvo AUC 0.869. XGBoost no superó al base con los parámetros actuales, así que no se usa.

### Historial de la decisión

1. **Primera versión:** se eligió regresión logística porque rendía igual que Random Forest y era más simple de calibrar y explicar.
2. **Actualización:** el equipo pidió usar Random Forest como base y XGBoost como mejora. El modelo final pasó a ser Random Forest.

**Punto abierto:** en el experimento, la regresión logística rindió igual que Random Forest (AUC 0.855), y no está incluida en `train.py`. Si el equipo quiere priorizar la explicabilidad y la calibración, puede volver a incluirla en la comparación.

## Consecuencias

- **Se pierde ~0.055 de AUC** frente al modelo de 13 variables. Es el costo de que la app use datos de consulta, no de diagnóstico.
- **Las variables excluidas tienen señal real.** `thal`, `ca` y `oldpeak` son de las más informativas (sección 7 de `ml/reports/resumen.md`). No se descartan porque no sirvan, sino porque requieren pruebas que el usuario no tiene.
- **La explicación de Random Forest es aproximada.** SHAP explica la probabilidad del modelo base, no la probabilidad calibrada. Con XGBoost la explicación sería exacta, porque SHAP explica el margen y el calibrador es una transformación lineal de ese margen.
- **El modelo rinde peor en hombres y en personas de 55 años o más.** La model card debe declararlo.
- **El modelo estima riesgo a partir de datos de consulta.** No reemplaza a una prueba diagnóstica.

## Referencias

- Entrenamiento y selección: `ml/src/train.py`; artefacto en `api/artifacts/random_forest-v1.joblib` y `metadata.json`.
- Experimento: `ml/src/experiment_features.py` (salida en consola).
- EDA: `ml/src/eda.py` (salida en consola); hallazgos en `ml/reports/resumen.md`.
- Etiqueta invertida en el CSV: sección 3 del EDA, resumida en `ml/reports/resumen.md`.
