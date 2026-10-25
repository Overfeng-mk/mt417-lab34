# Matriz de requisitos - MT417 Lab 3-4

Fecha del avance: 22 de octubre de 2026. Base: guía limpia, reparto y CONTRATO.md suministrados por Braulio.

Esta matriz cubre los 67 incisos de P1-P13. Un inciso corresponde a la extensión optativa P10(f), excluida por el reparto. Se han desarrollado los fundamentos del miércoles en P1(a,c), P2(a,b,c) y P3(a,b,c,d,e). El estado distingue demostración, comprobación interna e implementación: las mediciones del banco y el códec conservan sus pendientes. Se añaden P4(a,d,f), P5(a,d), P6(b) y P7(a). Véanse control/AVANCE_21.md y control/AVANCE_22.md.

## P1. Banco polifásico de análisis y síntesis (guía, pp. 3-4)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Demostrar equivalencia con filtrado/diezmado, relación h-C y reducción de multiplicaciones. | Braulio | Demostración y conteo con el método de comparación explícito. | Demostración y conteo completados; equivalencia comprobada con C artificial |
| b | Implementar entramado, FIFO, ventana, sumas y matriz M; salida 18 x 32 por gránulo. | Manuel | Código y verificación de dimensiones/estado. | Pendiente |
| c | Graficar prototipo y 32 subbandas; medir rechazo, transición y solapamiento; explicar pseudo-QMF. | Manuel + Braulio | Figuras, mediciones y justificación. | Justificación teórica completada; curvas y medidas del banco normativo pendientes |
| d | Probar 1, 5 y 10.5 kHz y su suma; energía por subbanda y fuga. | Manuel + Braulio | Figuras y tabla de concentración/fuga. | Pendiente |
| e | Implementar síntesis sin cuantificar; estimar retardo por correlación y error compensado. | Manuel + Braulio | Retardo y relación señal/error. | Pendiente |

## P2. Modelo psicoacústico II (guía, pp. 4-5)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Graficar Bark y umbral absoluto de 20 Hz a 20 kHz; justificar particiones críticas. | Braulio + Manuel | Desarrollo y curvas; script transferible a Braulio si se activa contingencia. | Desarrollo y curvas teóricas completados; incorporar al script principal del grupo |
| b | FFT Hann 1024/256; impredictibilidad, rango normativo y contraste tono/fase aleatoria. | Manuel + Braulio | Algoritmo y demostración c tendiendo a cero en tono. | Demostración tonal y contraste estadístico completados; rango normativo e integración pendientes |
| c | Energías, dispersión, tonalidad acotada y SNR requerida; interpretar 29/6 dB. | Manuel + Braulio | Derivación, implementación y explicación. | Ponderación, tonalidad y 29/6 dB explicados; implementación del modelo pendiente |
| d | Umbrales con memoria, ATH y transferencia a factores de escala; SMR y xmin. | Manuel + Braulio | Umbrales y normalización coherentes. | Pendiente |
| e | Entropía perceptual y estados larga/inicio/corta/parada con umbral de la guía. | Manuel + Braulio | PE, máquina de estados y reglas de transición. | Pendiente |
| f | Para tres señales: espectro, umbrales, tonalidad y evolución de PE/bloques. | Manuel + Braulio | Figuras con referencia de nivel documentada. | Pendiente |

## P3. MDCT, conmutación de ventanas y reducción de alias (guía, pp. 5-6)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Demostrar reconstrucción IMDCT/solapamiento bajo Princen-Bradley y cancelación de alias temporal. | Braulio | Derivación con normalización y alias explícitos. | Demostración completada y comprobación numérica interna satisfactoria |
| b | Derivar condición (8), escribir cuatro ventanas y verificar cada frontera legal. | Braulio + Manuel | Demostración y verificación numérica de ventanas alineadas. | Derivación, cuatro ventanas y 16 parejas verificadas en Python; ejecución MATLAB e integración pendientes |
| c | MDCT larga/corta e inversión de signo en índices impares; explicar origen espectral. | Manuel + Braulio | Implementación y argumento tras diezmado. | Origen espectral e índices explicados; integración MDCT y estados pendiente |
| d | Mariposas ortogonales e inversa transpuesta; barrer frontera con/sin reducción de alias. | Braulio + Manuel | Prueba algebraica y respuesta medida. | Ortogonalidad e inversa demostradas; barrido del banco real pendiente |
| e | Calcular resolución temporal/frecuencial larga y corta a 44.1 kHz y comparar con P2. | Braulio + Manuel | Cálculos y criterio de resolución declarado. | Cálculos y comparación completados; criterio de resolución declarado |
| f | A 64 kbit/s comparar bloques largos/adaptativos y error en 10 ms previos al ataque. | Manuel + Braulio | Energías y diferencia en dB; depende del códec completo. | Pendiente |

## P4. Cuantificación, lazos y Huffman (guía, pp. 6)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Explicar potencia 3/4 y -0.0946; verificar con distribución laplaciana. | Braulio + Manuel | Derivación y ensayo reproducible. | Derivación e integración/Monte Carlo completados; mejora condicionada por b/Delta; MATLAB e integración pendientes |
| b | Buscar global_gain con presupuesto de bits; comparar búsqueda binaria y lineal. | Manuel + Braulio | Iteraciones y condiciones de comparación. | Pendiente |
| c | Distorsión por banda, xmin, factores de escala, preflag/scalefac_scale y tres paradas. | Manuel + Braulio | NMR por banda antes/después y reglas de parada. | Pendiente |
| d | Regiones big_values/count1/ceros, tablas y linbits; optimalidad y redundancia por tabla. | Manuel + Braulio | Demostración y tablas de longitud/entropía. | Optimalidad demostrada y ejemplo verificado; tablas reales y redundancias pendientes |
| e | Implementar scfsi y cuantificar ahorro en música densa. | Manuel + Braulio | Bits ahorrados. | Pendiente |
| f | Reserva con main_data_begin y ocupación por trama junto a PE. | Manuel + Braulio | Figura y explicación de CBR. | Balance CBR y ejemplo trazable completados; implementación y curva con PE pendientes |

## P5. Flujo de bits y decodificador (guía, pp. 7)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Cabecera de 32 bits, información lateral/datos, CRC opcional y regla de padding. | Manuel + Braulio | Formateo y derivación de longitud; declarar CRC implementado o no. | Regla y cuatro patrones de relleno verificados; cabecera, datos y CRC pendientes |
| b | Implementar la cadena de decodificación en el orden de la guía. | Manuel | Código, sincronización y reconstrucción. | Pendiente |
| c | Comparar reconstrucción local y decodificador; validar con referencia externa. | Manuel + Braulio | Errores o ausencia de errores registrados. | Pendiente |
| d | Inyectar errores a tasas 10^-5 y 10^-4; describir escucha y propagación. | Manuel + Braulio | Ensayos y explicación de dependencia entre tramas. | Mecanismos y protocolo de ensayo explicados; corrupción del MP3 y escucha pendientes |

## P6. Tasa, distorsión, calidad y complejidad (guía, pp. 7)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Tres señales x cuatro tasas: tamaño, compresión frente a PCM16 y tasa efectiva. | Manuel + Braulio | Tabla de 12 condiciones. | Pendiente |
| b | SNR global/segmentada y NMR media frente a tasa; explicar límites de SNR. | Manuel + Braulio | Curvas, definición de métricas y análisis. | Límite de SNR demostrado con contraejemplo; métricas/curvas reales y protocolo definitivo pendientes |
| c | Espectrogramas original/64 kbit/s/error; asociar artefactos a bloques. | Manuel + Braulio | Figuras y diagnóstico de ancho de banda, birdies y preeco. | Pendiente |
| d | MUSHRA simplificada con mínimo cinco oyentes, referencia oculta y ancla 3.5 kHz. | Braulio; audio de Manuel | Puntuaciones reales y protocolo. PEAQ excluido por el reparto. | Pendiente |
| e | Comparar con codificador maduro a igual tasa. | Manuel + Braulio | Métricas y escucha de referencia. | Pendiente |
| f | Perfilador por bloque y factor de tiempo real; relación con decodificación ESP32. | Manuel + Braulio | Barras, tiempos y explicación. | Pendiente |

## P7. INMP441 y selección del muestreo (guía, pp. 9-10)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Hoja de datos: respuesta, sensibilidad, SNR, sobrecarga y relojes; justificar fs. | Braulio | Justificación del contrato y límites documentados. | Consulta documental y justificación desarrolladas; límites de banda y criterio de sobrecarga explícitos |
| b | I2S0 maestro RX; 24 bits en ranuras de 32 bits, conversión float y paso-alto de continua. | Manuel + Braulio | Formato comprobado y corte justificado. | Pendiente |
| c | Tonos acústicos 100 Hz-8 kHz, nivel/distancia controlados; respuesta en dBFS. | Erick; análisis Manuel; redacción Braulio | Datos y condiciones de calibración. | Pendiente |
| d | Silencio 10 s, Welch y ruido 20 Hz-20 kHz ponderado A; comparar especificación. | Erick + Manuel + Braulio | PSD/ruido y decisión pendiente para medir banda de 20 kHz. | Pendiente |

## P8. Filtros fundamentales y realización (guía, pp. 10)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Al menos cuatro familias: H(z), respuesta, diferencias; bilineal y predistorsión. | Braulio + Manuel | Derivaciones y coeficientes; familias/cortes definitivos pendientes. | Pendiente |
| b | Comparar formas I/II/transpuestas, memoria, operaciones y precisión; SOS; fuente esp-dsp. | Braulio + Manuel | Justificación con versión y signos de dsps_biquad_f32_ae32. | Pendiente |
| c | Low-shelf 200 Hz a 16/44.1 kHz: polos y error float32. | Manuel + Braulio | Resultados; fijar ganancia/Q del ensayo. | Pendiente |
| d | FIR de orden 64 con Hamming, fc = 4 kHz y fs = 16 kHz y Butterworth biquad; magnitud/fase/retardo. | Manuel + Braulio | Gráficas y cabecera C float32. | Pendiente |
| e | Ejecutar FIR/IIR esp-dsp, medir ciclos y comparar C genérico y barrido MATLAB. | Manuel + Erick + Braulio | Costos medidos y validación. | Pendiente |

## P9. Ecualizador paramétrico de tres bandas (guía, pp. 10-11)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Derivar coeficientes LS/PK/HS; cascada, suma dB, interacción, relación Q-S. | Braulio + Manuel | Demostración y cuantificación; distinguir 0.707 de 1/sqrt(2). | Pendiente |
| b | EQ a 200/1000/8000 Hz, Q = 0.707, ±12 dB; justificación IIR y degeneración Nyquist. | Manuel + Braulio | Implementación y recálculo por fs; caso de 16 kHz pendiente de coordinar. | Pendiente |
| c | Proponer y justificar margen frente a saturación. | Braulio + Manuel | Estrategia concreta y evidencia. | Pendiente |
| d | Ruido/barrido y estimación de H para tres configuraciones frente a teoría. | Manuel + Erick + Braulio | Curvas comparables. | Pendiente |
| e | Potenciómetros ADC1: calibración, filtrado y cambio de coeficientes sin clics. | Manuel + Erick + Braulio | Prueba del comportamiento; no basta afirmar cambio por bloque. | Pendiente |

## P10. WAV y compresión IMA ADPCM (guía, pp. 11-12)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | RIFF/WAV, escrituras en múltiplos de 512 B, cierre de tamaños; latencias de SD durante 60 s y buffer peor caso. | Manuel + Erick + Braulio | Registro de latencias y dimensionamiento. | Pendiente |
| b | Derivar Gp con a óptimo/fijo; condición de ganancia; rho1 de voz/música; Lloyd-Max. | Braulio + Manuel | Demostración y estimaciones; posible apoyo en script. | Pendiente |
| c | Codificador/decodificador C propio, referencia MATLAB/Python, bloques de 256 B y compresión. | Manuel + Braulio | 505 muestras/bloque mono; comparación de implementaciones. | Pendiente |
| d | Comparar PCM/ADPCM: tamaño, SNR, segmentada, ciclos y escucha; contrastar MP3. | Manuel + Braulio | Tabla y condiciones comparables. | Pendiente |
| e | Grabar al menos 5 s en RAM, EQ y reproducir; memoria int16/float y ubicación. | Manuel + Braulio | Prueba y presupuesto de SRAM/PSRAM. | Pendiente |
| f | LC3/Opus embebido y comparación adicional. | Excluido (optativo) | No implementado según reparto; no inventar resultados. | Excluido: optativo |

## P11. Reproducción en tiempo real (guía, pp. 12)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Integrar Helix y ubicar bloques de P5; explicar decisiones de punto fijo. | Manuel + Braulio | Versión/código fuente y mapa de funciones. | Pendiente |
| b | Decodificadores, filtro/EQ e I2S1; justificar mezcla estéreo/mono y estados. | Manuel + Braulio | Arquitectura real y costos. | Pendiente |
| c | Trama de 1152 muestras a 44.1 kHz: tiempos, CPU por núcleo, subdesbordamientos a 128/320 kbit/s y DMA. | Manuel + Braulio | Mediciones en canción completa; no exige codificador propio a 320 kbit/s. | Pendiente |
| d | Cambiar de 44.1 kHz a grabación a 32 kHz: I2S1 y coeficientes sin clics. | Manuel + Braulio | Prueba de transición. | Pendiente |
| e | Comparar tono de 1 kHz por MAX98357A y DAC de 8 bits; SNR ideal y THD acústica. | Erick + Manuel + Braulio | Mediciones y límites de la cadena acústica. | Pendiente |

## P12. Interfaz, integración y validación (guía, pp. 12)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Máquina de estados y tareas con prioridades, núcleos y sincronización. | Manuel + Braulio | Diagramas del firmware implementado. | Pendiente |
| b | Latencia de monitoreo desglosada y mitigación de realimentación acústica. | Erick + Manuel + Braulio | Medición y explicación. | Pendiente |
| c | Memoria SRAM/PSRAM/pilas y CPU por tarea/modo. | Manuel + Braulio | Presupuesto medido. | Pendiente |
| d | Resistencia de 30 min alternando modos; fallos, reinicios y desbordamientos. | Erick + Manuel + Braulio | Registro completo, incluso si no se observan fallos. | Pendiente |

## P13. Wavelets en el ESP32 (guía, pp. 13)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Multirresolución, filtros/wavelet y reconstrucción perfecta; comparar planos tiempo-frecuencia. | Braulio | Desarrollo teórico y comparación. | Pendiente |
| b | DWT/IDWT C Haar y db2 por lifting, J = 5; N = 1024; reconstrucción y ciclos frente a convolución. | Manuel + Braulio | Errores y costos en hardware. | Pendiente |
| c | Bandas por nivel a 16 kHz; energía en tiempo real mientras se reproduce canción. | Braulio + Manuel | Bandas nominales y ruta de señal a 16 kHz definida. | Pendiente |
| d | Umbralado suave, estimación MAD, bordes; comparar SNR/escucha con filtro lineal. | Manuel + Braulio | Ensayo; posible reasignación de referencia/script. | Pendiente |
| e | Compresor por umbralado, cuantificación y entropía; curva frente a ADPCM/MP3. | Manuel + Braulio | Tasa efectiva y distorsión con protocolo común. | Pendiente |

## Requisitos transversales

| Requisito | Responsable | Estado |
|---|---|---|
| Estructura de la sección 7 y apéndices A-F | Braulio | Preparada; apéndices G y H con demostraciones de miércoles y jueves |
| Marco teórico, máximo cinco páginas del reparto | Braulio + asistente | Redactado; cinco páginas verificadas en el PDF |
| Resumen de 200-250 palabras con cifras reales | Braulio | Pendiente de resultados |
| Ecuaciones numeradas y fuentes para afirmaciones técnicas | Braulio | Aplicado al avance; verificar al ampliar |
| Cuerpo sin apéndices de máximo 30 páginas | Braulio | Recuento de esta versión en control/verificacion_22/REVISION_DOCUMENTAL.txt; controlar al incorporar resultados |
| MATLAB R2021b o superior; bloques propios | Manuel | Pendiente de evidencia |
| Uso de herramientas externas solo para comparación/validación permitida | Manuel | Pendiente de revisión del código |
| Versión ESP-IDF compatible con mínimo 5.1, esp-dsp y Helix | Manuel | Falta versión concreta |
| Señales de prueba en datos/senales | Manuel | No recibidas en esta conversación |
| Resultados en datos/resultados/P<n>.txt | Manuel | Ruta fijada por contrato; archivos no recibidos |
| Figuras en informe/figuras/figP<n>_<tema>.pdf | Manuel; teoría de Braulio | Cinco figuras teóricas vectoriales; figuras experimentales no recibidas |
| Datos crudos y README en datos/mediciones | Erick | No recibidos |
| Pines de Tabla 1 y hardware/conexiones.csv | Manuel + Erick | CSV no recibido |
| Montaje final soldado, planos, BOM y gabinete | Erick + Manuel | Evidencia pendiente |
| Video de 3-5 min sin cortes en pruebas funcionales | Erick | Pendiente |
| main_parte1.m ejecutable desde otra carpeta | Manuel | Pendiente |
| Una rama por integrante, PR a main y aportes en historial | Todos | Repositorio no enlazado; proyecto preparado para copiar a informe/ |
| Hito 1: P1-P3 y adquisición/tono; Hito 2: sistema completo y defensa | Todos | Fechas oficiales no recibidas |
| Cada conclusión respaldada por un resultado concreto | Braulio | Pendiente de cierre |
| Defensa de las secciones entregadas | Todos | Preparación progresiva |

## Plantilla de entrega de resultados

Manuel conserva los valores oficiales en datos/resultados/P<n>.txt. Propuesta de contenido dentro de ese mismo formato, a coordinar sin cambiar la extensión contractual:

    Problema e inciso:
    Fecha y revisión del código:
    Señal, origen y duración:
    Frecuencia y número de canales:
    Configuración del ensayo:
    Método de cálculo y unidades:
    Resultados numéricos:
    Archivos crudos y figuras asociados:
    Limitaciones:
    Estado: preliminar / validado

Braulio verifica unidades y coherencia; si un resultado es inconsistente, se coordina la corrección del dato o script de origen. No se reemplaza una medición ausente por una cifra teórica.

