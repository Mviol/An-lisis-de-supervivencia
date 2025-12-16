# Carga de los paquetes

if(!require(pacman)) {
  install.packages("pacman")
}

pacman::p_load(
  tidyverse, 
  readxl, 
  survival, 
  ggfortify, 
  survminer, 
  ggsurvfit
)

# Dataset Diabetic

?survival:: diabetic

datos <- readxl::read_excel("C:\\Users\\Administrador\\Documents\\ME\\Dados_R\\Análise sobrevivência.xlsx")

glimpse(datos)

datos$Tempo <- as.numeric(difftime(datos$`Data Final`, datos$`Data Inicial`, units = "days"))

datos[, c(2, 4:5)] <- lapply(datos[,c(2,4:5)], factor)

# Curva de superviviencia
## Kaplan-Meier

ekm <- surv_fit(Surv(Tempo, Status) ~ 1, data = datos)

ekm

summary(ekm)

##Curva 

ggsurvfit(ekm) +
  add_confidence_interval(alpha = 0.3, fill = "cadetblue") +
  add_censor_mark(color = "cadetblue") +
  coord_cartesian(ylim = c(0, 1)) +
  scale_x_continuous(breaks = seq(0, 2250, by = 250)) +
  labs(x = "Tempo (dias)", y = "Probabilidade de sobrevivência") +
  theme_bw()

# ----------------------------------------------------
# 1. Eje X: Tiempo en días (0 a 2250)
# 2. Eje Y: Probabilidad de supervivencia (0 a 1 = 0-100%)
# 3. Línea azul: Estimación de Kaplan-Meier
# 4. Área sombreada: Intervalo de confianza del 70%
# 5. Marcas azules verticales: Pacientes censurados (sin evento en tiempo de seguimiento)
# 6. Tendencia: La probabilidad disminuye con el tiempo (eventos ocurren)
# 7. En ~750 días: Supervivencia ≈ 75% (3 de cada 4 pacientes siguen vivos)
# ----------------------------------------------------

# ----------------------------------------------------
# ANÁLISIS DE SUPERVIVENCIA - TRATAMIENTO OCULAR
# ----------------------------------------------------

# 1. CARGA DE PAQUETES
if(!require(pacman)) install.packages("pacman")
pacman::p_load(tidyverse, survival, survminer, ggsurvfit, janitor)

# 2. CARGA Y PREPARACIÓN DE DATOS
datos <- readxl::read_excel("C:\\Users\\Administrador\\Documents\\ME\\Dados_R\\Análise sobrevivência.xlsx") %>%
  clean_names() %>%
  mutate(
    tiempo = as.numeric(difftime(data_final, data_inicial, units = "days")),
    evento = ifelse(status == 1, 1, 0),
    laser = factor(laser),
    olho = factor(olho),
    tratamento = factor(tratamento)
  )

# 3. ESTADÍSTICAS DESCRIPTIVAS
estadisticas <- data.frame(
  Observaciones = nrow(datos),
  Eventos = sum(datos$evento),
  Censuras = sum(datos$evento == 0),
  Tiempo_medio = mean(datos$tiempo, na.rm = TRUE),
  Tiempo_mediano = median(datos$tiempo, na.rm = TRUE)
)

print("=== ESTADÍSTICAS DESCRIPTIVAS ===")
print(estadisticas)

# 4. CURVA DE KAPLAN-MEIER GLOBAL
ekm_global <- survfit(Surv(tiempo, evento) ~ 1, data = datos)

print("=== RESUMEN KAPLAN-MEIER GLOBAL ===")
print(summary(ekm_global))

# 5. COMPARACIÓN POR LÁSER
ekm_laser <- survfit(Surv(tiempo, evento) ~ laser, data = datos)
prueba_laser <- survdiff(Surv(tiempo, evento) ~ laser, data = datos)

print("=== PRUEBA LOGRANK (LÁSER) ===")
print(prueba_laser)

# 6. GRÁFICOS
# Curva global
p1 <- ggsurvfit(ekm_global) +
  add_confidence_interval(alpha = 0.2, fill = "steelblue") +
  add_censor_mark(color = "gray40", size = 1.5) +
  scale_x_continuous(breaks = seq(0, 2500, 250)) +
  labs(
    x = "Tiempo (días)",
    y = "Probabilidad de supervivencia",
    title = "Curva de Kaplan-Meier - Global"
  ) +
  theme_minimal()

# Curva por láser
p2 <- ggsurvfit(ekm_laser) +
  add_confidence_interval(alpha = 0.2) +
  add_censor_mark(size = 1.5) +
  scale_x_continuous(breaks = seq(0, 2500, 250)) +
  labs(
    x = "Tiempo (días)",
    y = "Probabilidad de supervivencia",
    title = "Supervivencia por tipo de láser",
    color = "Láser"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom")

# 7. MODELO DE COX
modelo_cox <- coxph(
  Surv(tiempo, evento) ~ laser + idade + tratamento,
  data = datos
)

print("=== MODELO DE REGRESIÓN DE COX ===")
print(summary(modelo_cox))

# 8. PRUEBA DE RIESGOS PROPORCIONALES
prueba_rp <- cox.zph(modelo_cox)

print("=== PRUEBA DE RIESGOS PROPORCIONALES ===")
print(prueba_rp)

# 9. TABLA RESUMEN POR GRUPO
tabla_resumen <- surv_summary(ekm_laser, datos) %>%
  group_by(strata) %>%
  summarise(
    n = n(),
    eventos = sum(n.event),
    tiempo_mediano = median(time),
    supervivencia_final = last(surv),
    .groups = "drop"
  )

print("=== RESUMEN POR GRUPO DE LÁSER ===")
print(tabla_resumen)

# 10. EXPORTAR RESULTADOS
resultados <- list(
  estadisticas = estadisticas,
  modelo_cox = summary(modelo_cox),
  prueba_laser = prueba_laser,
  prueba_proporcionalidad = prueba_rp,
  tabla_resumen = tabla_resumen
)

# Mostrar gráficos
print(p1)
print(p2)

# Mostrar resumen final
print("=== ANÁLISIS COMPLETADO ===")

# ====================================================================
# INTERPRETACIÓN DE RESULTADOS - ANÁLISIS DE SUPERVIVENCIA
# ====================================================================

# 1. INTERPRETACIÓN DE LAS ESTADÍSTICAS DESCRIPTIVAS
# ---------------------------------------------------------------
# Observaciones: 394 ojos tratados
# Eventos: 155 (39.3% tuvieron el evento de interés)
# Censuras: 239 (60.7% no tuvieron evento durante el seguimiento)
# Tiempo medio de seguimiento: 1.067 días (≈ 2.9 años)
# Tiempo mediano de seguimiento: 1.155 días (≈ 3.2 años)
# 
# Interpretación: Muestra considerable con tasa de eventos moderada
# y tiempo de seguimiento adecuado para análisis de supervivencia.

# 2. INTERPRETACIÓN DE LA CURVA DE KAPLAN-MEIER GLOBAL
# ---------------------------------------------------------------
# Supervivencia en tiempo 0: 99.2% (casi todos comienzan sin evento)
# A los 90 días: 93.6% (pérdida de 6.4% en los primeros 3 meses)
# A los 365 días (1 año): 82.7%
# A los 1.095 días (3 años): aproximadamente 63-64%
# Supervivencia final: 53.4%
# 
# Interpretación: Declive progresivo en la probabilidad de 
# "supervivencia" (ausencia del evento) a lo largo del tiempo.
# La curva muestra que el riesgo está distribuido a lo largo de todo
# el período de seguimiento, no concentrado en un momento específico.

# 3. EXPLICACIÓN SOBRE EL VALOR-P (p-value)
# ---------------------------------------------------------------
# El valor-p es una medida estadística que indica la probabilidad de
# observar resultados tan extremos como los obtenidos, asumiendo que
# la hipótesis nula (no hay efecto/diferencia) sea verdadera.
# 
# INTERPRETACIÓN DE LOS NIVELES DE SIGNIFICANCIA:
# - p < 0.001: Altamente significativo (***)
# - p < 0.01: Muy significativo (**)
# - p < 0.05: Significativo (*)
# - p < 0.1: Marginalmente significativo (.)
# - p ≥ 0.05: No significativo
# 
# REGLA PRÁCTICA: Si p < 0.05, rechazamos la hipótesis nula y concluimos
# que hay evidencia estadística de un efecto/diferencia.
# Si p ≥ 0.05, no tenemos evidencia suficiente para rechazar la hipótesis nula.

# 4. COMPARACIÓN ENTRE TIPOS DE LÁSER
# ---------------------------------------------------------------
# Resultado de la prueba logrank: χ² = 0, p = 0.9
# 
# Interpretación del valor-p (0.9): 
# - p = 0.9 > 0.05 → NO significativo
# - Hay 90% de probabilidad de observar estas diferencias (o mayores)
#   por azar, si realmente no hubiera diferencia entre los láseres
# - Conclusión: NO hay evidencia estadística de diferencia en la supervivencia
#   entre los tratamientos con láser argón y xenón.

# 5. MODELO DE REGRESIÓN DE COX - INTERPRETACIÓN DE LOS COEFICIENTES
# ---------------------------------------------------------------
# Variable SIGNIFICATIVA:
# - tratamientoSim: HR = 0.457 (p < 0.001)
#   * p < 0.001: Altamente significativo
#   * Riesgo 54.3% menor para pacientes con tratamiento "Sí"
#   * EFECTO PROTECTOR estadísticamente comprobado
#   * Probabilidad de observar este efecto por azar: < 0.1%
# 
# Variables NO SIGNIFICATIVAS:
# - laserxenon: HR = 1.142, p = 0.646
#   * p = 0.646 > 0.05 → NO significativo
#   * 14.2% mayor riesgo vs argón, pero puede ser debido al azar
#   * Probabilidad de observar esta diferencia por azar: 64.6%
# - edad: HR = 1.008, p = 0.417
#   * p = 0.417 > 0.05 → NO significativo
#   * Aumento de 0.8% en el riesgo por año de edad no es estadísticamente válido
#   * Probabilidad de observar este efecto por azar: 41.7%
# 
# Calidad del modelo:
# - Concordancia = 0.596 (capacidad predictiva MODESTA)
# - Todas las pruebas globales: p < 0.001 (modelo significativo)
#   * Prueba de razón de verosimilitud: p = 4e-05 (0.00004)
#   * Probabilidad de que el modelo no sea mejor que el nulo: 0.004%

# 6. SUPUESTO DE RIESGOS PROPORCIONALES
# ---------------------------------------------------------------
# Todos los p-valores > 0.05:
# - láser: p = 0.36 (> 0.05 → no viola el supuesto)
# - edad: p = 0.59 (> 0.05 → no viola el supuesto)  
# - tratamiento: p = 0.45 (> 0.05 → no viola el supuesto)
# - GLOBAL: p = 0.66 (> 0.05 → supuesto cumplido globalmente)
# 
# Interpretación de los valores-p: 
# - Como todos p > 0.05, NO rechazamos la hipótesis nula de que
#   los riesgos son proporcionales a lo largo del tiempo
# - El modelo de Cox es VÁLIDO para estos datos
# - El mayor p-valor (0.66) indica 66% de probabilidad de observar
#   estos resultados por azar si el supuesto fuera verdadero

# 7. RESUMEN POR GRUPO DE LÁSER
# ---------------------------------------------------------------
# Láser argón: 
# - Mediana de tiempo = 1.080 días
# - Supervivencia final = 49.7%
# 
# Láser xenón:
# - Mediana de tiempo = 1.155 días  
# - Supervivencia final = 55.3%
# 
# Interpretación: Aunque el xenón presenta mejores resultados
# numéricos (mayor supervivencia final y mayor mediana), la diferencia
# NO es estadísticamente significativa (p = 0.9). La alta probabilidad
# (90%) indica que estas diferencias probablemente se deben al azar.

# ====================================================================
# RESUMEN DE LAS CONCLUSIONES BASADAS EN LOS VALORES-P
# ====================================================================
cat("
RESUMEN DE LAS CONCLUSIONES BASADAS EN LOS VALORES-P:

1. TRATAMIENTO (p < 0.001): 
   - ALTAMENTE SIGNIFICATIVO
   - Evidencia estadística fuerte de efecto protector
   - Riesgo reducido en 54.3%

2. LÁSER (p = 0.646):
   - NO SIGNIFICATIVO  
   - Sin evidencia estadística de diferencia entre argón y xenón
   - Diferencias observadas probablemente debido al azar

3. EDAD (p = 0.417):
   - NO SIGNIFICATIVO
   - Sin evidencia estadística de que la edad afecte el riesgo

4. SUPUESTO DE RIESGOS PROPORCIONALES (p = 0.66):
   - NO SIGNIFICATIVO (esto es BUENO)
   - Modelo de Cox válido para estos datos

5. MODELO GLOBAL (p < 0.001):
   - ALTAMENTE SIGNIFICATIVO
   - El modelo en su conjunto es mejor que el modelo nulo

RECOMENDACIONES CLÍNICAS BASADAS EN LA EVIDENCIA ESTADÍSTICA:

- RECOMENDADO: Implementar tratamiento (evidencia fuerte: p < 0.001)
- NO RECOMENDADO: Elegir láser basado en la supervivencia (sin evidencia: p = 0.646)
- NO RECOMENDADO: Considerar edad como factor de riesgo (sin evidencia: p = 0.417)
- RECOMENDADO: Usar modelo de Cox para predicciones (supuestos válidos: p = 0.66)

LIMITACIONES:
- Capacidad predictiva modesta (Concordancia = 0.596)
- Otros factores no medidos pueden influir en los resultados
")