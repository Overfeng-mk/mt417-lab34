# Estado actual de las decisiones

Este archivo conserva la lista histórica. La respuesta de Manuel se incluye en DECISIONES_RECIBIDAS.md. El estado vigente de esta entrega está en PENDIENTES_HASTA_22.md y MATRIZ_REQUISITOS.md. No se desarrollaron P8–P13 ni se aprobaron cambios del contrato por inferencia.

---

# Decisiones y comprobaciones pendientes

El contrato recibido el 20 de octubre se respeta íntegramente. Esta lista identifica coordinaciones necesarias; ninguna propuesta ha sido aplicada como cambio del grupo.

| Punto | Lo que ya está fijado | Qué falta decidir o comprobar | Incisos afectados |
|---|---|---|---|
| Medición de ruido hasta 20 kHz | Grabación operativa 32 kHz | Nyquist=16 kHz. Proponer una captura específica de caracterización a 48 kHz o consultar cómo resolver la exigencia; mantener 32 kHz para operación. | P7(d) |
| Banda útil del INMP441 | Grabación 32 kHz | Considerar filtro digital: banda pasante 0.423 fs=13.536 kHz; no justificar con “plano hasta 15 kHz” sin esa salvedad. | P7(a) |
| Modo wavelet | fs = 16 kHz; J = 5; N = 1024 por guía | Señal preparada a 16 kHz o remuestreo correcto de canciones a 44.1 kHz; agrupación de cuatro bloques DSP si se usa N = 1024 sin otro esquema. | P13(b,c) |
| EQ en modo wavelet | High-shelf 8 kHz; Q = 0.707 | A 16 kHz cae en Nyquist. Definir si el EQ se desactiva en ese modo o se coordina otra solución explícita; no desplazar la frecuencia unilateralmente. | P9(b), P13 |
| Formato normalizado y margen | 256 float32 mono en [-1, 1) | Una ganancia positiva puede superar ese intervalo. Definir límites de la interfaz y margen/limitador; los estados internos float no se recortan sin justificación. | P9(c), P11 |
| Versión del framework | ESP-IDF 5.x | Fijar una versión concreta >=5.1 conforme a guía, junto a esp-dsp y Helix. | P8(b), P11(a) |
| Realización y coeficientes | Tres biquads IIR | Inspeccionar la función real; fijar orden, normalización y signos. No asumir forma II transpuesta sin comprobar el código. | P8(b), P9 |
| Filtros de P8 | Mínimo cuatro familias de la guía | Elegir cuáles, órdenes y cortes. El ensayo low-shelf P8(c) requiere ganancia y Q declarados. | P8(a,c) |
| Placa y memoria | ESP32; dos juegos idénticos | WROVER/WROOM y PSRAM efectiva; la memoria nominal no equivale a memoria libre. | P10(e), P12(c) |
| DMA, colas y salida | Núcleo 0 I2S RX/SD/UI; núcleo 1 DSP; colas | Prioridades, profundidades, ruta I2S TX, tamaños DMA, propiedad de buffers y estados al cambiar modo. | P11(c,d), P12 |
| Comparación de códecs | MP3 a 44.1 kHz; ADPCM a 32 kHz; wavelet a 16 kHz | Señal fuente común, banda comparable, amplitud, duración, retardo y contabilización de cabeceras. | P6, P10(d), P13(e) |
| Resultados | P<n>.txt | Acordar campos dentro del TXT: condición, unidades, script/revisión, valores y limitaciones. No usar CSV como formato oficial de resultados sin acuerdo. | Todos |
| Pines | Tabla 1 igual en protoboard/PCB | Contrastar hardware/conexiones.csv con la placa real y pines reservados/de arranque. | P7, hardware |
| Extensiones | LC3/Opus, M/S y PEAQ excluidos | Mantener interoperabilidad P5(c) porque el inciso la exige; aclarar exclusiones en discusión. | P5, P6, discusión |
| Calendario y metadatos | Plan interno hasta el 26 de octubre | Fechas oficiales de hitos/entrega, grupo y datos completos de portada. | Entrega |

La fuente del dato 0.423 fs es la hoja de datos INMP441, revisión 1.1, filtro digital (pp. 4 y 13):
https://product.tdk.cn/system/files/dam/doc/product/sw_piezo/mic/mems-mic/data_sheet/inmp441.pdf

Las duraciones calculadas del bloque son 8 ms, 5.805 ms y 16 ms para 32,44.1 y 16 kHz. No son la latencia total del dispositivo: faltan adquisición, colas, procesamiento y salida.

La grabación de 5 s a 32 kHz necesita 320000 bytes en int16 o 640000 bytes en float32 solo para audio. Es un cálculo de capacidad, no una aprobación de que la SRAM alcance; la ubicación debe justificarse con la placa y memoria libre reales.

## Criterio editorial

El reparto asigna 2+5+8+3+6+3+3=30 páginas, sin reserva explícita para referencias. Mantener esos valores como máximos por bloque, escribir con margen y comprobar el total del cuerpo incluyendo referencias. Confirmar cómo se cuentan portada e índice antes de la entrega. No compensar el exceso con texto ilegible.

La referencia [??] de la tabla de pines de la guía no se hereda como cita válida. Al documentar la placa se incorporará su fuente real.


## Precisiones del miércoles 21

- La orientación causal de la FIFO se define expresamente en la demostración. Manuel debe mantenerla o documentar el reindexado de su implementación.
- No se han transcrito tablas ISO de C[i], c_i, particiones, minval ni rangos de impredictibilidad. Los coeficientes artificiales de control no deben incorporarse al codificador.
- Las 16 parejas de ventanas tienen un control algebraico y numérico. Ocho resultan compatibles con TDAC; esa compatibilidad no sustituye la máquina de estados ni autoriza nuevas transiciones de P2(e).
- Los saltos de FFT N/2 en el ejemplo son condiciones de una prueba tonal aislada. No fijan el alineamiento ni el adelanto del modelo psicoacústico del codificador.
- Hay que ejecutar el archivo de control MATLAB en el entorno del grupo. La verificación que respalda esta entrega se ejecutó en Python/NumPy en float64.

## Precisiones para el jueves 22

- P4(a): preservar el -0.0946 indicado. La mejora de ECM depende de beta=b/Delta; beta=0.2 mejora 11.631%, beta=2 empeora 2.483%. Informar ambos y revisar la interpretación con Manuel/profesor antes del cierre. No solicitar cambiar el contrato por este resultado.
- P4(d): fijar alfabeto y unidades del cálculo de entropía; separar palabras Huffman, signos y linbits. No presentar una tabla fija como óptima para cualquier señal.
- P4(f): máximo de main_data_begin de 511 bytes para MPEG-1; comprobar también longitud por gránulo, alineación, drenaje y emisión diferida. La simulación contable no valida un flujo.
- P5(a): padding añade un byte y no aumenta el número de muestras. Declarar el estado real del CRC-16.
- P5(d): construir la máscara de bits elegibles con el analizador, conservar original y semillas; distinguir datos de una unidad lógica y trama física. No atribuir un daño indefinido a cualquier bit.
- P6(b): acordar alineamiento, ventanas, silencio y promedio de NMR; no mezclar suma/medio de energía ni unidades de umbral.
- P7(a): 120 dB SPL es entrada máxima de pico publicada; no inventar una condición de THD del 10%. 32 kHz conserva el contrato y tiene banda pasante digital hasta 13.536 kHz. P7(d) hasta 20 kHz continúa pendiente de coordinación.
- La versión MATLAB del jueves debe ejecutarse en el entorno del grupo. Python completó los controles internos, sin sustituir los bloques MATLAB exigidos.
