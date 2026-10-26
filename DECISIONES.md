# Decisiones pendientes: respuesta de Manuel (20 de octubre)

Respuesta punto por punto a la lista de Braulio. El contrato (`CONTRATO.md`) no cambia hasta que los tres aprueben.

Estados:
- **Resuelto:** ya está en el código.
- **Propuesta:** necesita el visto bueno del grupo.
- **Medir:** se completa con el hardware.

| # | Punto | Estado | Qué se hizo o se propone | Quién |
| --- | --- | --- | --- | --- |
| 1 | Ruido hasta 20 kHz, P7(d) | Propuesta | La operación sigue a 32 kHz. Solo para caracterizar, el firmware cambia a 48 kHz sin reiniciar (comando `fs 48000`) y graba 8 tramos de 1.3 s (`herramientas/esp32_capturas.m`). Welch los promedia (`matlab/p7d_ruido.m`). A 48 kHz la banda útil del INMP441 es 0.423·48 = 20.3 kHz. | Erick mide; script listo |
| 2 | Banda útil del INMP441, P7(a) | Resuelto | De acuerdo: a 32 kHz el filtro de diezmado deja 0.423·fs = 13.5 kHz. No escribir "plano hasta 15 kHz". El agudo del EQ (8 kHz) queda dentro de la banda. | Braulio redacta |
| 3 | Modo wavelet, P13 | Propuesta | El micrófono se graba directamente a 16 kHz (ahora existe `fs 16000`). Las canciones se remuestrean en la PC con `resample` y se guardan a 16 kHz en la SD (no se remuestrea en el ESP32). N = 1024 se arma juntando 4 bloques de 256. | Manuel (P13) |
| 4 | EQ en modo wavelet | Resuelto | Opción B: si 8 kHz > 0.4·fs (modo wavelet a 16 kHz), el high-shelf de agudos se desplaza a 0.4·fs = 6.4 kHz (`EQ_AGUDOS_DESPLAZAR = 1`). A 16 kHz el shelf de 8 kHz cae en Nyquist y degenera en H = 1 (P9b), así que la perilla de agudos no haría nada. La guía permite desplazar la banda con justificación; 6.4 kHz sigue en la zona de las sibilantes. A 32 y 44.1 kHz los agudos quedan en 8 kHz. | Hecho (Manuel); Braulio justifica en P9 |
| 5 | Formato [−1, 1) y margen | Resuelto | Ganancias limitadas a ±12 dB. Preatenuación igual al máximo de \|H\| (ganancia compensada), recalculada en cada cambio. Limitador suave (tanh desde 0.9) a la salida. Los estados internos float no se recortan; float32 tiene margen de sobra. En simulación con música a 0 dBFS: 0 % de muestras recortadas. | Braulio redacta P9(c) |
| 6 | Versión del framework | Resuelto | ESP-IDF **v5.5.6** (instalado el 20/10). esp-dsp **1.8.2**, fijada en `parte2_firmware/dependencies.lock`, que se sube al repositorio. Helix: se fija al integrarlo en P11. | Manuel |
| 7 | Realización y signos | Resuelto | Revisado en el código fuente de esp-dsp: `modules/iir/biquad/dsps_biquad_f32_ansi.c` y `dsps_biquad_f32_ae32.S` son forma directa II, no transpuesta. coef = {b0, b1, b2, a1, a2} con a0 = 1. Denominador 1 + a1 z⁻¹ + a2 z⁻²: la resta está en el código. El FIR (`dsps_fir_f32`) multiplica coeffs[0] por la muestra más antigua. Detalle en `informe/notas/notas_P8_P9.md`. | Braulio redacta P8(b) |
| 8 | Filtros de P8 | Resuelto | (a) Butterworth PB N = 4 a 4 kHz, Chebyshev I PA N = 4 (0.5 dB) a 300 Hz, PB Butterworth 300-3400 Hz, notch 60 Hz Q = 10, peaking 1 kHz +6 dB Q = 1, low-shelf 200 Hz +6 dB, todos a 32 kHz. (c) Low-shelf 200 Hz, **+12 dB, Q = 0.707**. (d) Como pide la guía. | Hecho |
| 9 | Placa y memoria | Resuelto | ESP32-WROOM-32 sin PSRAM en una DevKit V1 de 30 pines (USB-C, CP2102, flash de 4 MB). Medido el 22/10 con `info`: 238 kB de RAM interna libre en modo Monitorear (bloque contiguo mayor 110 592 B) y 77.5 kB durante el modo RAM (bloque mayor 57 344 B). P10(e): 5 s a 32 kHz no caben en int16 (320 000 B) ni en float32 (640 000 B); en IMA ADPCM son 317 bloques de 256 B = 81 152 B, que sí caben en la SRAM interna (probado con `ram 5`). La captura por MATLAB queda limitada a 1.47 s. | Hecho (Manuel) |
| 10 | DMA, colas y salida | Resuelto | `i2s_rx` (prioridad 6), `sd_io` (4), `ui` y `botones` (3), `pots` (2) y `oled` (1) en el núcleo 0; `dsp` (5) en el núcleo 1. Cola de 8 bloques de 256 float, copiados por valor. DMA RX y TX: 6 descriptores × 256 tramas. Probado el 22/10: 0 bloques perdidos y 0 subdesbordes en régimen (solo hay subdesbordes al cambiar de modo, por el relleno con ceros); latencia parlante → micrófono por eco de 51.4 ms (máximo teórico 64 ms). La salida al MAX98357A usa la APLL: con el PLL de 160 MHz el divisor fraccional (19.53) metía jitter audible en tonos de 4-8 kHz. | Hecho (Manuel) |
| 11 | Comparación de códecs | Propuesta | Misma fuente (`musica.wav` y una voz grabada) y la misma duración (5 s). Cada códec trabaja a su fs a partir de la fuente remuestreada con `resample`. Se compara contra la fuente a esa misma fs, con el retardo alineado por correlación. Se reporta la SNR en banda completa y en una banda común de 20 Hz a 7 kHz (cabe en los tres). La tasa se mide como tamaño del archivo con todas sus cabeceras / duración. | Acordar; Manuel calcula |
| 12 | Formato de resultados | Propuesta | `P<n>.txt` sigue siendo el oficial. Ahora cada archivo empieza con una cabecera (script, fecha, versión de MATLAB). Las condiciones y unidades van en la descripción de cada línea, y las limitaciones en las notas. Los `.csv` son tablas largas complementarias (redundancia de Huffman, formas de realización, low-shelf, interacción del EQ) para el apéndice E. Si se prefiere, se vuelcan al TXT. | Braulio decide |
| 13 | Pines | Medir | Tabla 1 en `hardware/conexiones.csv`. Revisión hecha: no se usan los pines de flash (6-11) ni GPIO2/12/15; GPIO34-39 son solo entrada y se usan como entradas. GPIO5 (CS de la SD) es de arranque: el módulo SD no debe forzarlo a GND. Contrastado con la placa comprada (DevKit V1 de 30 pines): no saca el GPIO0, así que SEL pasó al GPIO16 (libre sin PSRAM) con un tercer pulsador de panel. Montaje final en perfboard de 12 × 18 cm (46 × 65 agujeros): `hardware/montaje.html`; el gabinete lo diseña Erick. | Hecho (Manuel) |
| 14 | Extensiones | Resuelto | La interoperabilidad de P5(c) se hace: ffmpeg y `audioread` solo verifican, nunca dentro del flujo de codificación (regla de la guía). LC3/Opus y PEAQ quedan fuera por ser optativos. M/S no aplica porque todo es mono. | Braulio redacta |
| 15 | Calendario y portada | Preguntar | Según la guía: Hito 1 en la sesión del Lab 3 (P1-P3 y P7 con adquisición y tono); Hito 2 en la sesión del Lab 4 (demostración y sustentación oral obligatoria, cada uno debe poder explicar todo); entrega final según el cronograma del curso. Falta la fecha oficial y los datos de portada (nombres y códigos). | Quien vea al profesor |
| 16 | Páginas | Preguntar | La guía dice "el cuerpo, sin apéndices, no debe exceder 30 páginas". Preguntar si las referencias cuentan. De acuerdo con no heredar la cita [??] de la tabla de pines. | Braulio |

## Pruebas que hace Manuel

1. MATLAB: `desde = 2;` y luego `main_parte1.m`. Después `main_parte2.m`. Reportar errores y comparar con los números de las notas.
2. Al instalar ESP-IDF: anotar `idf.py --version`, compilar y subir `dependencies.lock`.
3. Con el ESP32 (cuando lo compre Erick):
   - `info` (RAM libre) y `nivel`;
   - `tono 1000 -12`, `fs 48000` y `fs 32000`;
   - `eq 1` con `ganancias 12 0 0`;
   - `bench`;
   - las capturas de `prueba` del README del firmware.
