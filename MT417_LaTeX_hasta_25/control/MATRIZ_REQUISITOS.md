# Matriz de requisitos — avance hasta el domingo 25

Teoría y evidencia P1–P13 contrastadas con la instantánea recibida. Ver ARCHIVOS_FALTANTES_MT417.md y ACTUALIZACION_HASTA_25.md. Los estados integrados no certifican nuevas mediciones ni ejecución MATLAB.

## P1. Banco polifásico de análisis y síntesis (guía, pp. 3-4)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Demostrar equivalencia con filtrado/diezmado, relación h-C y reducción de multiplicaciones. | Braulio | Demostración y conteo con el método de comparación explícito. | Derivación preservada; conteo 512/80 contrastado |
| b | Implementar entramado, FIFO, ventana, sumas y matriz M; salida 18 x 32 por gránulo. | Manuel | Código y verificación de dimensiones/estado. | Código recibido; salida 18 x 32 incorporada |
| c | Graficar prototipo y 32 subbandas; medir rechazo, transición y solapamiento; explicar pseudo-QMF. | Manuel + Braulio | Figuras, mediciones y justificación. | Figuras y medidas integradas desde P1.txt |
| d | Probar 1, 5 y 10.5 kHz y su suma; energía por subbanda y fuga. | Manuel + Braulio | Figuras y tabla de concentración/fuga. | Tonos y suma, energías y fugas integrados |
| e | Implementar síntesis sin cuantificar; estimar retardo por correlación y error compensado. | Manuel + Braulio | Retardo y relación señal/error. | 481 muestras / 84.7444 dB integrados; MATLAB no reejecutado |

## P2. Modelo psicoacústico II (guía, pp. 4-5)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Graficar Bark y umbral absoluto de 20 Hz a 20 kHz; justificar particiones críticas. | Braulio + Manuel | Desarrollo y curvas; script transferible a Braulio si se activa contingencia. | Curvas integradas; separación media de centros 0.394226 Bark aclarada |
| b | FFT Hann 1024/256; impredictibilidad, rango normativo y contraste tono/fase aleatoria. | Manuel + Braulio | Algoritmo y demostración c tendiendo a cero en tono. | Rango 0–5 / 6–205 / >=206 y resultados integrados |
| c | Energías, dispersión, tonalidad acotada y SNR requerida; interpretar 29/6 dB. | Manuel + Braulio | Derivación, implementación y explicación. | Código, teoría y figuras integrados |
| d | Umbrales con memoria, ATH y transferencia a factores de escala; SMR y xmin. | Manuel + Braulio | Umbrales y normalización coherentes. | SMR/xmin integrados; normalización y pisos de NMR declarados |
| e | Entropía perceptual y estados larga/inicio/corta/parada con umbral de la guía. | Manuel + Braulio | PE, máquina de estados y reglas de transición. | PE/estados integrados; >=1800 frente a >1800 declarado |
| f | Para tres señales: espectro, umbrales, tonalidad y evolución de PE/bloques. | Manuel + Braulio | Figuras con referencia de nivel documentada. | Tres señales graficadas; SPL convencional, no calibrado |

## P3. MDCT, conmutación de ventanas y reducción de alias (guía, pp. 5-6)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Demostrar reconstrucción IMDCT/solapamiento bajo Princen-Bradley y cancelación de alias temporal. | Braulio | Derivación con normalización y alias explícitos. | Demostración preservada; error TDAC 7.10543e-15 recibido |
| b | Derivar condición (8), escribir cuatro ventanas y verificar cada frontera legal. | Braulio + Manuel | Demostración y verificación numérica de ventanas alineadas. | Ventanas/condiciones integradas; controles previos preservados |
| c | MDCT larga/corta e inversión de signo en índices impares; explicar origen espectral. | Manuel + Braulio | Implementación y argumento tras diezmado. | Código e inversión integrados; líneas 4/12 |
| d | Mariposas ortogonales e inversa transpuesta; barrer frontera con/sin reducción de alias. | Braulio + Manuel | Prueba algebraica y respuesta medida. | Barrido integrado: -6.27809/-29.4401 dB |
| e | Calcular resolución temporal/frecuencial larga y corta a 44.1 kHz y comparar con P2. | Braulio + Manuel | Cálculos y criterio de resolución declarado. | Cálculos preservados y contrastados |
| f | A 64 kbit/s comparar bloques largos/adaptativos y error en 10 ms previos al ataque. | Manuel + Braulio | Energías y diferencia en dB; depende del códec completo. | Integrado P3f: 0.404254 dB en 10 ms; 4.78965 dB corresponde a otra ventana |

## P4. Cuantificación, lazos y Huffman (guía, pp. 6)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Explicar potencia 3/4 y -0.0946; verificar con distribución laplaciana. | Braulio + Manuel | Derivación y ensayo reproducible. | Ensayo MATLAB recibido integrado; apoyo previo separado |
| b | Buscar global_gain con presupuesto de bits; comparar búsqueda binaria y lineal. | Manuel + Braulio | Iteraciones y condiciones de comparación. | 8/137.222 iteraciones; falta vector de diferencias de global_gain |
| c | Distorsión por banda, xmin, factores de escala, preflag/scalefac_scale y tres paradas. | Manuel + Braulio | NMR por banda antes/después y reglas de parada. | Lazos/figura integrados; 6 bandas sobre máscara a 0 en ejemplo |
| d | Regiones big_values/count1/ceros, tablas y linbits; optimalidad y redundancia por tabla. | Manuel + Braulio | Demostración y tablas de longitud/entropía. | Tabla integrada; falta costo total de signos/linbits |
| e | Implementar scfsi y cuantificar ahorro en música densa. | Manuel + Braulio | Bits ahorrados. | 975 bits, 0.16011% de part2_3_length integrado |
| f | Reserva con main_data_begin y ocupación por trama junto a PE. | Manuel + Braulio | Figura y explicación de CBR. | Código/reserva/PE integrados; ejemplo didáctico separado |

## P5. Flujo de bits y decodificador (guía, pp. 7)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Cabecera de 32 bits, información lateral/datos, CRC opcional y regla de padding. | Manuel + Braulio | Formateo y derivación de longitud; declarar CRC implementado o no. | Cabecera/side info integrados; CRC opcional omitido; padding contrastado |
| b | Implementar la cadena de decodificación en el orden de la guía. | Manuel | Código, sincronización y reconstrucción. | Código recibido íntegro incluido |
| c | Comparar reconstrucción local y decodificador; validar con referencia externa. | Manuel + Braulio | Errores o ausencia de errores registrados. | Error local 0 recibido; 12 MP3 probados con FFmpeg sin errores |
| d | Inyectar errores a tasas 10^-5 y 10^-4; describir escucha y propagación. | Manuel + Braulio | Ensayos y explicación de dependencia entre tramas. | Ensayo numérico integrado; escucha formal pendiente |

## P6. Tasa, distorsión, calidad y complejidad (guía, pp. 7)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Tres señales x cuatro tasas: tamaño, compresión frente a PCM16 y tasa efectiva. | Manuel + Braulio | Tabla de 12 condiciones. | 12 condiciones integradas; tamaños y tasas auditados |
| b | SNR global/segmentada y NMR media frente a tasa; explicar límites de SNR. | Manuel + Braulio | Curvas, definición de métricas y análisis. | Métricas/protocolo integrados; media negativa no garantiza todas las bandas |
| c | Espectrogramas original/64 kbit/s/error; asociar artefactos a bloques. | Manuel + Braulio | Figuras y diagnóstico de ancho de banda, birdies y preeco. | Espectrogramas e indicadores incorporados con límites |
| d | MUSHRA simplificada con mínimo cinco oyentes, referencia oculta y ancla 3.5 kHz. | Braulio; audio de Manuel | Puntuaciones reales y protocolo. PEAQ excluido por el reparto. | 24 estímulos auditados y protocolo preparado; mínimo cinco oyentes reales pendientes |
| e | Comparar con codificador maduro a igual tasa. | Manuel + Braulio | Métricas y escucha de referencia. | Métricas LAME integradas; escucha y versiones originales pendientes |
| f | Perfilador por bloque y factor de tiempo real; relación con decodificación ESP32. | Manuel + Braulio | Barras, tiempos y explicación. | Perfil/RTF integrado; CPU/SO y perfil crudo pendientes |

## P7. INMP441 y selección del muestreo (guía, pp. 9-10)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Hoja de datos: respuesta, sensibilidad, SNR, sobrecarga y relojes; justificar fs. | Braulio | Justificación del contrato y límites documentados. | Fundamentación preservada y contrastada con hoja de datos |
| b | I2S0 maestro RX; 24 bits en ranuras de 32 bits, conversión float y paso-alto de continua. | Manuel + Braulio | Formato comprobado y corte justificado. | Formato, normalización y HP 20 Hz desarrollados desde código; sin captura física específica |
| c | Tonos acústicos 100 Hz-8 kHz, nivel/distancia controlados; respuesta en dBFS. | Erick; análisis Manuel; redacción Braulio | Datos y condiciones de calibración. | Falta barrido acústico con condiciones |
| d | Silencio 10 s, Welch y ruido 20 Hz-20 kHz ponderado A; comparar especificación. | Erick + Manuel + Braulio | PSD/ruido y decisión pendiente para medir banda de 20 kHz. | Faltan 10 s útiles y condiciones; script por tramos a 48 kHz no prueba registro continuo |

## P8. Filtros fundamentales y realización (guía, pp. 10)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Al menos cuatro familias: H(z), respuesta, diferencias; bilineal y predistorsión. | Braulio + Manuel | Derivaciones y coeficientes; seis familias/cortes recibidos. | Seis familias, H(z), diferencias y derivación integradas |
| b | Comparar formas I/II/transpuestas, memoria, operaciones y precisión; SOS; fuente esp-dsp. | Braulio + Manuel | Justificación con versión y signos de dsps_biquad_f32_ae32. | Cuatro estructuras, SOS y fuente oficial integrados; falta biblioteca compilada exacta |
| c | Low-shelf 200 Hz a 16/44.1 kHz: polos y error float32. | Manuel + Braulio | Resultados a +12 dB y Q=0.7071. | 200 Hz, +12 dB, Q=0.7071: radios/desviaciones CSV integrados |
| d | FIR de orden 64 con Hamming, fc = 4 kHz y fs = 16 kHz y Butterworth biquad; magnitud/fase/retardo. | Manuel + Braulio | Gráficas y cabecera C float32. | FIR/IIR y cabecera recibidos; se declara corte FIR que escala con fs |
| e | Ejecutar FIR/IIR esp-dsp, medir ciclos y comparar C genérico y barrido MATLAB. | Manuel + Erick + Braulio | Costos medidos y validación. | Ciclos y cinco MAT P8/P9 recibidos; contexto/revisión/log numérico de error por completar |

## P9. Ecualizador paramétrico de tres bandas (guía, pp. 10-11)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Derivar coeficientes LS/PK/HS; cascada, suma dB, interacción, relación Q-S. | Braulio + Manuel | Demostración y cuantificación; distinguir 0.707 de 1/sqrt(2). | Coeficientes desde prototipos, suma dB, tabla de interacción y Q/S desarrollados |
| b | EQ a 200/1000/8000 Hz, Q = 0.707, ±12 dB; justificación IIR y degeneración Nyquist. | Manuel + Braulio | Implementación y recálculo por fs; caso de 16 kHz pendiente de coordinar. | Derivación y código integrados; 6.4 kHz en wavelet pendiente de acuerdo documentado |
| c | Proponer y justificar margen frente a saturación. | Braulio + Manuel | Estrategia concreta y evidencia. | Estrategia y ensayo recibidos; límite de la cota sinusoidal aclarado |
| d | Ruido/barrido y estimación de H para tres configuraciones frente a teoría. | Manuel + Erick + Braulio | Curvas comparables. | Tres MAT/figura recibidos, teoría y simulación diferenciadas |
| e | Potenciómetros ADC1: calibración, filtrado y cambio de coeficientes sin clics. | Manuel + Erick + Braulio | Prueba del comportamiento; no basta afirmar cambio por bloque. | Cinco puntos y controles integrados; polinomio no aplicado, validación/clics pendientes |

## P10. WAV y compresión IMA ADPCM (guía, pp. 11-12)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | RIFF/WAV, escrituras en múltiplos de 512 B, cierre de tamaños; latencias de SD durante 60 s y buffer peor caso. | Manuel + Erick + Braulio | Registro de latencias y dimensionamiento. | Log 60 s, máximo 43.53 ms, circular 512 ms integrados; no cota universal |
| b | Derivar Gp con a óptimo/fijo; condición de ganancia; rho1 de voz/música; Lloyd-Max. | Braulio + Manuel | Demostración y estimaciones; posible apoyo en script. | Derivación completa; rho de ejemplos integrado; voz propia pendiente |
| c | Codificador/decodificador C propio, referencia MATLAB/Python, bloques de 256 B y compresión. | Manuel + Braulio | 505 muestras/bloque mono; comparación de implementaciones. | C/MATLAB recibidos y cálculo exacto desarrollado; ejecución cruzada original sin log |
| d | Comparar PCM/ADPCM: tamaño, SNR, segmentada, ciclos y escucha; contrastar MP3. | Manuel + Braulio | Tabla y condiciones comparables. | Tamaño/SNR/ciclos integrados; escucha y voz propia pendientes |
| e | Grabar al menos 5 s en RAM, EQ y reproducir; memoria int16/float y ubicación. | Manuel + Braulio | Prueba y presupuesto de SRAM/PSRAM. | Reserva IMA y estado de reproducción en log; evidencia del cambio EQ audible pendiente |
| f | LC3/Opus embebido y comparación adicional. | Excluido (optativo) | No implementado según reparto; no inventar resultados. | Excluido: optativo |

## P11. Reproducción en tiempo real (guía, pp. 12)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Integrar Helix y ubicar bloques de P5; explicar decisiones de punto fijo. | Manuel + Braulio | Versión/código fuente y mapa de funciones. | Helix incluido y mapa de funciones/punto fijo desarrollado |
| b | Decodificadores, filtro/EQ e I2S1; justificar mezcla estéreo/mono y estados. | Manuel + Braulio | Arquitectura real y costos. | Ruta y mezcla del código justificadas; prueba funcional completa pendiente |
| c | Trama de 1152 muestras a 44.1 kHz: tiempos, CPU por núcleo, subdesbordamientos a 128/320 kbit/s y DMA. | Manuel + Braulio | Mediciones en canción completa; no exige codificador propio a 320 kbit/s. | DMA calculado; faltan canciones completas/CPU y contador validado |
| d | Cambiar de 44.1 kHz a grabación a 32 kHz: I2S1 y coeficientes sin clics. | Manuel + Braulio | Prueba de transición. | Mecanismo descrito desde código; capturas de transición/escucha pendientes |
| e | Comparar tono de 1 kHz por MAX98357A y DAC de 8 bits; SNR ideal y THD acústica. | Erick + Manuel + Braulio | Mediciones y límites de la cadena acústica. | SNR ideal derivada; dos capturas acústicas y THD pendientes |

## P12. Interfaz, integración y validación (guía, pp. 12)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Máquina de estados y tareas con prioridades, núcleos y sincronización. | Manuel + Braulio | Diagramas del firmware implementado. | Diagrama, estados, prioridades, núcleos y sincronización integrados |
| b | Latencia de monitoreo desglosada y mitigación de realimentación acústica. | Erick + Manuel + Braulio | Medición y explicación. | Contribuciones explicadas; 51.4 ms solo en notas, medición pendiente |
| c | Memoria SRAM/PSRAM/pilas y CPU por tarea/modo. | Manuel + Braulio | Presupuesto medido. | Reservas/costos aislados integrados; matriz medida por modo pendiente |
| d | Resistencia de 30 min alternando modos; fallos, reinicios y desbordamientos. | Erick + Manuel + Braulio | Registro completo, incluso si no se observan fallos. | Sin log completo de 30 min; no completado |

## P13. Wavelets en el ESP32 (guía, pp. 13)

| Inciso | Requisito | Responsable/aportes | Evidencia para cerrar | Estado |
|---|---|---|---|---|
| a | Multirresolución, filtros/wavelet y reconstrucción perfecta; comparar planos tiempo-frecuencia. | Braulio | Desarrollo teórico y comparación. | Multirresolución, PR y comparación tiempo-frecuencia desarrolladas |
| b | DWT/IDWT C Haar y db2 por lifting, J = 5; N = 1024; reconstrucción y ciclos frente a convolución. | Manuel + Braulio | Errores y costos en hardware. | Haar/db2 lifting y db2 convolución en bench; Haar convolución sin registro |
| c | Bandas por nivel a 16 kHz; energía en tiempo real mientras se reproduce canción. | Braulio + Manuel | Bandas nominales y ruta de señal a 16 kHz definida. | Bandas/figura MATLAB integradas; falta telemetría con canción identificada |
| d | Umbralado suave, estimación MAD, bordes; comparar SNR/escucha con filtro lineal. | Manuel + Braulio | Ensayo; posible reasignación de referencia/script. | Teoría y ensayo sintético integrados; voz real/escucha pendientes; suave no mejora SNR |
| e | Compresor por umbralado, cuantificación y entropía; curva frente a ADPCM/MP3. | Manuel + Braulio | Tasa efectiva y distorsión con protocolo común. | Compresor MATLAB y curva recibidos; contenedor y tasa común pendientes; no compresor C |

## Requisitos transversales

| Requisito | Responsable | Estado |
|---|---|---|
| Estructura de la sección 7 y apéndices A-F | Braulio | Integrada; apéndices de código, datos, planos, teoría miércoles–viernes, MUSHRA y figuras |
| Marco teórico, máximo cinco páginas del reparto | Braulio + asistente | Redactado; cinco páginas verificadas en el PDF |
| Resumen de 200-250 palabras con cifras reales | Braulio | Redactado: 237 palabras, cifras trazables y límites explícitos |
| Ecuaciones numeradas y fuentes para afirmaciones técnicas | Braulio | Referencias cruzadas y ecuaciones revisadas; compilación final sin referencias indefinidas |
| Cuerpo sin apéndices de máximo 30 páginas | Braulio | Ver control/verificacion_25/REVISION_DOCUMENTAL.txt de esta versión |
| MATLAB R2021b o superior; bloques propios | Manuel | TXT declaran R2025b y código propio recibido; falta reejecución reproducible |
| Uso de herramientas externas solo para comparación/validación permitida | Manuel | Referencias externas limitadas a evaluación; fuente recibido conservado |
| Versión ESP-IDF compatible con mínimo 5.1, esp-dsp y Helix | Manuel | Notas IDF 5.5/esp-dsp 1.8.2; faltan log, sdkconfig y lock |
| Señales de prueba en datos/senales | Manuel | Tres señales recibidas, auditadas e integradas |
| Resultados en datos/resultados/P<n>.txt | Manuel | TXT P1–P6/P8–P10/P13 integrados; P7/P11/P12 pendientes de mediciones |
| Figuras en informe/figuras/figP<n>_<tema>.pdf | Manuel; teoría de Braulio | Integradas; correcciones de ejes, stem, leyendas y colorbar identificadas en REVISION_CUMPLIMIENTO_25.md |
| Datos crudos y README en datos/mediciones | Erick | Datos parciales recibidos; falta README de condiciones |
| Pines de Tabla 1 y hardware/conexiones.csv | Manuel + Erick | CSV recibido; discrepancia SEL GPIO16 pendiente de acuerdo |
| Montaje final soldado, planos, BOM y gabinete | Erick + Manuel | Inventario preliminar integrado; faltan fotos, costos y planos finales. STL recibidos obsoletos; geometría y condensadores por conciliar |
| Video de 3-5 min sin cortes en pruebas funcionales | Erick | Pendiente |
| main_parte1.m ejecutable desde otra carpeta | Manuel | Pendiente |
| Una rama por integrante, PR a main y aportes en historial | Todos | Instantánea ZIP sin historial Git; falta URL/historial y revisión del grupo |
| Hito 1: P1-P3 y adquisición/tono; Hito 2: sistema completo y defensa | Todos | Fechas oficiales no recibidas |
| Cada conclusión respaldada por un resultado concreto | Braulio | Siete conclusiones numeradas, con cifras y referencias a resultados |
| Defensa de las secciones entregadas | Todos | Preparación progresiva |
| Discusión integradora y tabla de costos | Braulio | Redactadas; comparación exploratoria por tasas/referencias distintas; no se inventa LC3/Opus |
| Manual, apéndice F | Erick + Braulio | Borrador contrastado con código; falta validación por Erick y fotografías |
| Materiales, apéndice D | Erick + Braulio | Inventario del diseño por aparato; gastos y cantidades reales pendientes |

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

