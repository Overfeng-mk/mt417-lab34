# Archivos faltantes para completar MT417 — avance hasta el domingo 25

Se pudieron abrir los cuatro archivos originales. Se incorporaron código, figuras y resultados existentes; no hace falta volver a enviar el ZIP, la guía, la división ni el RAR de Prism. Esta lista distingue datos que realmente faltan, resultados que pueden generarse después y tareas de cierre. Los nombres marcados «propuesto» sirven para organizar la entrega; no se afirma que la guía exija esos nombres exactos.

## Avance del domingo ya incorporado

- Resumen de 237 palabras, introducción y contribuciones, discusión integradora con figura conjunta y tabla de costos, y siete conclusiones numeradas con respaldo concreto.
- Inventario preliminar de materiales por aparato, derivado del diseño recibido, sin precios inventados.
- Manual operativo preliminar contrastado con README y código, pendiente de prueba por Erick.
- Revisión de estructura, extensión, referencias, coherencia de cifras, requisitos de figuras y discrepancias del hardware. Detalle en `REVISION_CUMPLIMIENTO_25.md` y apéndice M.

No se recibieron mediciones nuevas. La redacción del domingo ya no es un pendiente por iniciar; falta cerrar los ensayos y actualizarla si la evidencia cambia.

## 1. Datos que bloquean la evaluación

| Punto | Archivos que faltan | Contenido mínimo / límite actual | Aporta |
|---|---|---|---|
| P6(d): MUSHRA | Al menos cinco `datos/mediciones/P6d_mushra_Oxx.csv`; `P6d_contexto.md` (propuesto) | 21 filas por oyente, 3 señales × 7 condiciones, 3 referencias ocultas, puntuaciones reales 0–100. Contexto de equipo, volumen, recinto y entrenamiento. Si hay exclusiones, conservarlas y obtener al menos cinco sesiones válidas para el análisis previsto. Protocolo ya preparado. | Braulio con oyentes; Manuel corrige validación del script si procede |
| P7(c): respuesta acústica | `P7c_tono_<frecuencia>.wav` y tabla de niveles/distancias (nombre `P7c_niveles.csv` propuesto) | Tonos entre 100 Hz y 8 kHz, fs real, nivel SPL por tono, altavoz, distancia fija, orientación, sala y calibración. Los WAV genéricos no identifican este ensayo. | Erick; análisis Manuel |
| P7(d): ruido | WAV de silencio de 10 s a 48 kHz, identificado y con registro de captura; o los `P7d_silencio_48k_XX.wav` que espera el script, declarados como tramos separados | Se necesita banda 20 Hz–20 kHz. Verificar duración real porque la RAM sin PSRAM recorta capturas; no dar por hecho que «captura 10» guardó 10 s. Los tramos del script no equivalen a 10 s continuos y deben explicarse; preferir registro continuo a microSD para cumplir literalmente. Tras descartar arranque, documentar tiempo útil. | Erick; Manuel valida adquisición/análisis |
| Todas las mediciones | `datos/mediciones/README.md` | Fecha, placa, revisión del firmware, fs/canales, estímulo, duración, condiciones, equipo y archivo asociado. No existe en la instantánea. | Erick + Manuel |
| P9(e): ADC y clics | Barrido independiente por los tres canales; captura/log del cambio de ganancias (`P9e_validacion.csv`, `P9e_cambios.wav` y contexto, propuestos) | Cinco puntos ya existen; falta validación fuera del ajuste. El polinomio de 19.11 mV no está integrado; firmware usa calibración de fábrica. Para cerrar, confirmar estrategia elegida y medir control/clics. | Erick + Manuel |
| P10(b,d): voz propia | WAV originales del micrófono, con ruta/método (`datos/grabaciones/*.wav` es la ruta que busca `p10_adpcm.m`), y grabaciones PCM/IMA de SD del ensayo | La tabla recibida solo tiene música sintética, mtlb y handel. `prueba_mic.wav`/`prueba_voz.wav` ya existen: basta identificarlos con condiciones y obtener los resultados correspondientes si son aptos; no es necesario duplicarlos. Guardar entradas y salidas comparables, no tomas acústicas distintas presentadas como idénticas. | Erick + Manuel |
| P10(e): RAM | Registro de `ram 5` con cambios EQ y reproducción; audio/video breve identificados (nombres propuestos `P10e_ram.txt/.mp4`) | Reserva y entrada en reproducción ya constan en bench.txt. Falta demostrar efecto audible del EQ y finalización del flujo; no falta el cálculo de memoria. | Erick + Manuel |
| P11(c): tiempo real | Logs completos de reproducción a 128 y 320 kbit/s (`P11c_128.txt`, `P11c_320.txt`, propuestos); archivos de prueba o identificación/hash/duración | Canción completa a cada tasa; decodificación y DSP media/máximo, errores, carga por núcleo, comienzo/fin, contadores por intervalo. No basta el valor de 2.43 ms de las notas. `on_send_q_ovf` mide un evento de cola: validar instrumentación de underruns antes de usarla para certificar audio. No hace falta ampliar el codificador propio a 320 kbit/s: puede usarse un archivo de referencia. | Manuel; ejecución Erick |
| P11(d): cambio de fs | Log y captura de transición 44.1→32→44.1 kHz (`P11d_transiciones.txt/.wav`, propuestos) | Configuración, rampas, reloj y observación de clics. El código de cambio ya está documentado. | Erick + Manuel |
| P11(e): MAX vs DAC | Dos capturas identificadas (`P11e_MAX_1k.wav`, `P11e_DAC_1k.wav`, propuestos), circuito real y contexto | Mismo micrófono/distancia, niveles comparables, frecuencia real del tono DAC, alimentación y altavoz; espectro/THD calculables. La SNR ideal ya está derivada, pero no mide el circuito. Documentar ruta DAC→PAM8403 y selección de salida. | Erick; análisis Manuel |
| P12(b): latencia | Captura de entrada/salida con marcas temporales o traza de instrumento y log (`P12b_latencia.*`, propuesto) | Medición en Monitor; método, fs, tamaño/ocupación de buffers, distancia acústica y repetición. `eco` mide emisión/detección acústica y no aísla automáticamente el retardo de monitoreo. El valor 51.4 ms carece del log original. | Erick + Manuel |
| P12(c): recursos por modo | Salidas `info` y `carga 5` en los seis modos (`P12c_recursos_<modo>.txt`, propuesto), `.map` del firmware ensayado | CPU por tarea/núcleo, heap libre/mínimo, bloque mayor, pila mínima, PSRAM y configuración. Ya se han calculado reservas; faltan máximos medidos y memoria estática real. | Manuel |
| P12(d): resistencia | Log continuo de 30 min (`P12d_resistencia_30min.txt`, propuesto) | Hora inicio/fin, modos y acciones, fallos, reinicios, pérdidas y contadores interpretados correctamente. No existe una ejecución completa en los archivos recibidos. | Erick + Manuel |
| P13(c): canción y energías | WAV realmente remuestreado a 16 kHz y log/vídeo de `reproducir`, `wavelet 1`, `energias 1` (`P13c_energias.txt`, propuesto) | Identificar canción, fs y umbral. Ya hay figura MATLAB y telemetría sin canción identificada; no prueban este ensayo. | Manuel + Erick |
| P13(d): voz y ruido reales | Grabaciones originales y salidas de umbral suave/lineal (`P13d_*.wav`, propuesto), parámetros, escucha; referencia limpia si se reporta SNR | El ensayo recibido usa mtlb y ruido sintético. Sin señal limpia de referencia no se puede inventar SNR de una toma acústica; describir otra métrica justificada y su límite. | Erick + Manuel |

## 2. Reproducibilidad y validaciones de código

| Punto | Archivo o salida faltante | Para qué se necesita | Aporta |
|---|---|---|---|
| Tablas normativas P1–P5 | Registro persistente de `validar_tablas.m` y origen/revisión/hash de dist10 o de la fuente normativa utilizada | Las tablas y el transcriptor ya están incluidos; falta acreditar su procedencia exacta. No se solicita reenviar una norma comercial completa. | Manuel |
| P4(b) | Vector/log de diferencias de `global_gain` entre búsquedas (`P4b_busquedas.csv`, propuesto) | El TXT guarda promedios de iteraciones, pero no la diferencia entre soluciones. | Manuel |
| P4(d) | Estadística Huffman con signos/linbits y alfabeto común (`P4d_huffman_completo.csv`, propuesto) | La redundancia publicada cuenta palabras de magnitudes truncadas, no todo el costo. | Manuel |
| P5(d), P6(e) y escucha P10 | Registro de posiciones de bits alterados y observaciones de escucha identificadas (`P5d_errores.csv`, `escucha_P5_P6_P10.md`, propuestos) | Semillas y WAV ya existen. Faltan trazabilidad persistida y escucha real; no inferir preferencias desde SNR. | Manuel + Braulio |
| P6(f) | Perfil MATLAB crudo (`P6f_profile.mat` o exportación equivalente), CPU/SO y versiones MATLAB/toolboxes/FFmpeg/LAME del ensayo | Las barras y RTF ya están integrados; falta entorno y perfil fuente. | Manuel |
| P8(e), P9(d) | Salida de consola de los análisis y contexto de los MAT (`P8e_analisis.txt`, `P9d_analisis.txt`, propuestos) | Los cinco MAT, figuras y ciclos ya existen. Los errores 0.014 dB/−140 dB están solo en notas. También identificar revisión de firmware y si preatenuación/limitador estaban activos. | Manuel |
| Compilación ESP32 | `dependencies.lock`, `sdkconfig`, log `idf.py build`, `.map` y revisión/commit del firmware ensayado | No están en el ZIP. `idf_component.yml` admite varias versiones; no prueba IDF 5.5 / esp-dsp 1.8.2 de las notas. Si se corrigieron instrumentación o ADC, enviar el código final correspondiente. | Manuel |
| P13(b) | Benchmark de convolución Haar, si se pretende cerrar comparación de ambas wavelets | Ya existe benchmark de Haar lifting y db2 lifting/convolución. No falta repetir esos datos salvo cambio de código. | Manuel |
| P13(e) y comparación conjunta | Flujo wavelet serializado y decodificación verificable; tabla con bytes/longitudes/duración/métricas para todos los puntos y figuras finales corregidas | Compresor MATLAB y siete puntos ya existen. No hay contenedor autónomo ni integración C del compresor. Uniformar tasa de archivo completo/duración (LAME nominal, IMA asintótica y wavelet por conteo actualmente difieren). Documentar duración común o recortes y referencia remuestreada. Confirmar alcance embebido exigido con la guía: el firmware actual solo implementa DWT/umbral/energías. No se implementa una función nueva dentro del trabajo de informe de Braulio. | Manuel; análisis Braulio |
| Ejecución desde otra carpeta | Log de `main_parte1.m` y `main_parte2.m` desde una carpeta distinta (`reproducibilidad_matlab.txt`, propuesto) | No hay MATLAB/Octave en este entorno; las verificaciones documentales no sustituyen esa ejecución. Conservar errores y versiones. | Manuel |
| Historial y revisión | URL o exportación Git con commits/ramas/PR del grupo | El ZIP no conserva `.git` ni prueba autoría de cada commit. La entrega local no equivale a publicar o fusionar en GitHub/Prism. | Los tres |

## 3. Hardware y entrega final — evidencia todavía pendiente

| Archivo o dato | Qué debe aportar | Responsable |
|---|---|---|
| Borrador final de hardware y fotos identificadas de ambas caras/gabinete | Correspondencia del esquema con el aparato ensayado, soldadura, cableado de potencia/I2S, desacoplo, micrófono, altavoz y pruebas. Los HTML son diseños, no prueba de fabricación. `guia_pcb.md` declara obsoletos los STL recibidos, correspondientes a 9 × 15 cm: se necesita el gabinete actualizado para la placa de 12 × 18 cm. | Erick |
| Planos finales y decisión PCB/placa perforada | La documentación elige placa perforada: falta plano final de ambas caras, fotos y justificación de equivalencia; no se piden Gerber de una PCB que no se fabricó. Enviar el esquema editable EasyEDA (`.json`/`.epro`) o equivalente; el PDF y los HTML ya existen. Resolver 46 × 64 frente a 46 × 65 agujeros. Solo si se cambia a PCB: capas, vista 3D y Gerber. | Manuel + Erick |
| `hardware/lista_materiales.csv` (nombre propuesto) | Designador, fabricante/modelo, cantidad, costo unitario/total, moneda, fecha y soporte de compra. Ya hay inventario preliminar en el apéndice D; faltan costos reales y cantidades compradas/instaladas. Conciliar C1 (10/16 V), el condensador de 10 µF junto a ESP32 y C10/C11 de PAM8403/microSD entre documentos. | Erick |
| Manual final validado | Encendido, alimentación, botones, modos, archivos SD, limitaciones y solución de problemas; confirmar con el aparato. El borrador ya está redactado en el apéndice F; falta su validación en el aparato y fotos del panel. | Erick |
| Vídeo 3–5 min | Mostrar todos los modos, sin cortes en cada prueba funcional; archivo o enlace accesible. | Erick |
| Acuerdo del grupo sobre diferencias (`ACUERDOS.md`, propuesto) | SEL GPIO16 frente a GPIO0; high-shelf a 6.4 kHz en modo 16 kHz frente a 8 kHz contractual; correspondencia de ambos aparatos y firmware. Documentar aviso/acuerdo sin reescribir retroactivamente el contrato. | Los tres |
| Datos de portada (`DATOS_GRUPO.md`, propuesto, o texto) | Grupo, códigos, apellidos completos de Manuel y Erick, fecha oficial de entrega. | Los tres |

Resumen, introducción, discusión y conclusiones ya están redactados con la evidencia disponible. La figura conjunta sigue siendo exploratoria: no se han inventado tasas uniformes ni resultados perceptuales. Los optativos LC3/Opus, M/S y PEAQ permanecen excluidos por el reparto.

## 4. Figuras y formato pendientes en origen

Manuel debe exportar los PDF corregidos desde los datos existentes; no es necesario repetir los ensayos para cambios puramente gráficos. Se conservan los originales y se indica la limitación en el informe.

| Archivos | Corrección concreta |
|---|---|
| `figP8_predistorsion.pdf`, `figP8_fir_iir.pdf`, `figP8_esp32_respuesta.pdf` | Eje logarítmico en las frecuencias positivas de las respuestas de banda amplia; preservar los datos y tratar continua por separado. En FIR/IIR, repetir o compartir explícitamente la leyenda entre paneles. |
| `figP1_subbandas.pdf` | Identificación por índice de las 32 curvas; el pie del informe explica su orden, pero falta leyenda/rotulado dentro de la figura. |
| `figP2_xmin.pdf` | Usar `stem` para las bandas discretas cortas manteniendo la escala logarítmica vertical y las tres series. |
| `figP13_umbralado.pdf` | Añadir ordenada «Amplitud normalizada (adimensional)». |
| `figP6_espectrogramas.pdf`, `figP6_preeco.pdf` | Rotular la barra de color como magnitud STFT y declarar la referencia; el script calcula `20*log10(abs(S)+1e-9)` sin normalizar a dBFS. El pie del informe ya lo explica. |
| Figuras multipanel, incluida `figP4_reserva.pdf` | Completar títulos/leyendas compartidos de manera explícita; el panel inferior de PE no tiene título propio. |
| Nombre y portada finales | Falta grupo, códigos, apellidos y fecha oficial para nombrar `MT417_L34_<GRUPO>.pdf`. No se inventa el identificador. |


## Entrega mínima que más desbloquea

Primero: CSV reales MUSHRA, capturas P7/THD, logs completos P11/P12, identificación de grabaciones propias y README de mediciones. Después: validaciones de código/entorno y paquete final de hardware. Los resultados y figuras ya incluidos no se solicitan otra vez; las correcciones se conservan junto a su fuente y contexto.
