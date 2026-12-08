# Resumen de hallazgos · EDA y experimento de variables

Documento de hallazgos del análisis exploratorio (`ml/src/eda.py`) y del experimento de 8 contra 13 variables (`ml/src/experiment_features.py`). Las cifras salen de la salida en consola de `eda.py` y `experiment_features.py`. Ningún script guarda archivos.

## 1. Conclusiones principales

1. **La etiqueta del CSV está invertida.** En `target`, 1 significa **sin** enfermedad. El modelo usa `enfermedad = 1 - target`. Si no se corrige, el modelo daría riesgo alto a personas sanas.
2. **El modelo usa 8 variables de chequeo rutinario**, según el [ADR 0002](../../docs/adr/0002-modelo-8-variables.md). Pierde ~0.055 de AUC frente a usar las 13, porque las que faltan requieren pruebas diagnósticas.
3. **Entre las 8, la regresión logística rinde igual que Random Forest** (AUC 0.855 en ambos). Se elige la logística por ser más simple de calibrar y explicar.
4. **El dataset tiene pocos problemas de calidad.** Un duplicado, sin faltantes y dos códigos fuera de la documentación. No hay variables redundantes.
5. **El modelo rinde peor en hombres y en personas de 55 años o más**, y eso debe declararse en la model card.

## 2. Hallazgos del EDA

### Duplicados y calidad
- El CSV tiene 303 registros; **1 par de filas idénticas** (302 registros únicos).
- No hay columnas idénticas entre sí ni valores faltantes.
- **Códigos fuera de la documentación UCI:**
  - `ca = 4`: 5 filas en el CSV original (4 tras eliminar el duplicado).
  - `thal = 0`: 2 filas.
  - Tratamiento: se marcan como faltantes y el experimento los imputa dentro de cada pliegue.

### Etiqueta
- **9 de 9 variables** de riesgo van en sentido contrario si `target = 1` fuera enfermedad.
- Con la etiqueta corregida, **138 de 302 registros (45.7 %) tienen enfermedad**.
- Pendiente: confirmar la codificación de `cp` en la documentación de Kaggle. Su correlación con enfermedad (−0.46) indica que el código 0 se asocia con enfermedad, lo que no coincide con la codificación UCI.

### Varianza, atípicos y distribución
- Ninguna variable es casi constante. `fbs` tiene 85 % de ceros, así que aporta poca información.
- Atípicos (regla 1.5 × IQR): `trestbps` (9), `chol` (5), `oldpeak` (5) y `thalach` (1). Son valores clínicamente posibles; **se mantienen**.
- `chol` tiene asimetría de 1.14 y `oldpeak` de 1.26. Conviene estandarizar para la logística.

### Dependencia entre variables
- **Ninguna correlación de Spearman supera 0.7.** La mayor es `thalach`–`oldpeak` (−0.43).
- **Ninguna asociación categórica supera V de Cramér 0.5.** La mayor es `cp`–`exang` (0.47), ambas en el modelo.
- **Conclusión:** no hay redundancia que obligue a eliminar variables.

### Relación con la enfermedad
Información mutua (13 variables), con estabilidad medida por bootstrap de 200 remuestreos:

| Variable | Información mutua | Rango estable (IC 95 %) | En el modelo |
|---|---|---|---|
| chol | 0.185 | 0.113 – 0.252 | Sí |
| thalach | 0.169 | 0.095 – 0.239 | Sí |
| thal | 0.150 | 0.096 – 0.209 | No |
| cp | 0.146 | 0.099 – 0.204 | Sí |
| oldpeak | 0.146 | 0.083 – 0.209 | No |
| ca | 0.134 | 0.090 – 0.181 | No |
| exang | 0.097 | 0.058 – 0.139 | Sí |
| age | 0.088 | 0.035 – 0.163 | Sí |
| slope | 0.083 | 0.049 – 0.134 | No |
| trestbps | 0.071 | 0.004 – 0.135 | Sí |
| sex | 0.042 | 0.016 – 0.072 | Sí |
| restecg | 0.021 | 0.005 – 0.042 | No |
| fbs | 0.002 | 0.000 – 0.008 | Sí |

- `thal`, `oldpeak` y `ca` **tienen señal alta y estable**, y no están en el modelo porque requieren pruebas diagnósticas.
- `fbs` **no aporta señal** y es candidata a quitarse en una versión futura.
- `age` y `trestbps` tienen estimaciones inestables. Con 302 registros no conviene decidir solo con esa métrica.

### Prevalencia por subgrupos
| Grupo | Registros | Con enfermedad | Tasa |
|---|---|---|---|
| Hombres | 206 | 114 | 55.3 % |
| Mujeres | 96 | 24 | 25.0 % |
| < 45 años | 55 | 14 | 25.5 % |
| 45–54 años | 88 | 30 | 34.1 % |
| 55–64 años | 118 | 74 | 62.7 % |
| ≥ 65 años | 41 | 20 | 48.8 % |

- El dataset tiene **más hombres que mujeres** (206 frente a 96), y la prevalencia es más del doble en hombres.
- La tasa sube con la edad hasta los 55–64 años.

### Interacciones
- De 28 pares de variables del modelo, **ninguno es significativo** tras corrección Bonferroni.
- El más cercano es `age × thalach` (p = 0.016 sin corregir; p ajustado = 0.45).
- Esto es exploratorio y en la muestra completa. No justifica añadir términos de interacción.

## 3. Hallazgos del experimento: 8 contra 13 variables

Ambos conjuntos con la misma validación: 5 pliegues estratificados, repetidos 5 veces. La desviación indica variación entre repeticiones de la partición, **no** el intervalo de confianza de la población.

### Rendimiento global

| Conjunto | Modelo | AUC | Brier | Sensibilidad | Especificidad |
|---|---|---|---|---|---|
| 8 variables | Regresión logística | 0.855 ± 0.002 | 0.153 | 0.726 | 0.833 |
| 8 variables | Random Forest | 0.855 ± 0.003 | 0.155 | 0.722 | 0.801 |
| 13 variables | Regresión logística | 0.910 ± 0.003 | 0.116 | 0.777 | 0.904 |
| 13 variables | Random Forest | 0.910 ± 0.003 | 0.123 | 0.764 | 0.894 |

Umbral de clasificación: 0.5.

### Rendimiento por subgrupos (AUC, regresión logística)

| Subgrupo | 8 variables | 13 variables |
|---|---|---|
| Mujeres | 0.890 | 0.935 |
| Hombres | 0.819 | 0.883 |
| < 55 años | 0.881 | 0.930 |
| ≥ 55 años | 0.804 | 0.880 |

### Lectura de los resultados
- **Con 8 variables el AUC es 0.855**, suficiente para un triaje, pero no para diagnóstico.
- **Con 0.5 como umbral, el modelo detecta 73 % de los casos con enfermedad** y deja escapar 27 %. En triaje, ese porcentaje de casos perdidos es el riesgo más importante. **El umbral debe elegirse con el equipo**, y no quedarse en 0.5 por defecto.
- **El Brier de 0.153 indica que las probabilidades aún no están calibradas.** La calibración es el siguiente paso antes de mostrar porcentajes al usuario.
- **El modelo de 8 variables es más débil en hombres y en mayores de 55**, que son justamente los grupos con mayor prevalencia. Hay que reportarlo.

## 4. Limitaciones

- **Tamaño de muestra:** 302 registros. Los intervalos de confianza son amplios, y la desviación del experimento no los captura.
- **Antigüedad y origen de los datos:** el dataset proviene de hospitales de los años 80. Su población de referencia no es la población general de consulta.
- **Desbalance por sexo:** 68 % hombres. Las métricas por sexo tienen menos casos en mujeres.
- **Sin validación externa:** todas las métricas son de validación cruzada sobre el mismo dataset.
- **Interacciones en la muestra:** los resultados de la sección 9 del EDA son exploratorios.
- **Codificación no verificada:** `cp` y `slope` no coinciden con la documentación UCI, y la del dataset de Kaggle no se ha confirmado.

## 5. Pendientes

1. **Elegir el modelo final entre regresión logística y Random Forest.** Con 8 variables son equivalentes, así que la decisión por ahora es la logística (ADR 0002).
2. **Comparar con XGBoost** si el equipo lo quiere incluir. No se ha probado.
3. **Calibrar las probabilidades** con `CalibratedClassifierCV` y reportar la curva de calibración.
4. **Elegir el umbral** de categorías (bajo, moderado, elevado) con criterio de sensibilidad.
5. **Verificar la codificación de `cp` y `slope`** en la fuente de Kaggle.
6. **Entrenar y exportar** el artefacto a `api/artifacts/` con `metadata.json`.
7. **Redactar la model card** con estas limitaciones.

## 6. Cómo reproducir

Desde `ml/src`:

```
python eda.py
python experiment_features.py
```

Ambos imprimen en consola y no generan archivos. Para guardar una salida, usa la redirección de tu terminal fuera de `ml/reports/`.
