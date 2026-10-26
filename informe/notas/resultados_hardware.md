# Resultados de firmware y hardware (Manuel)

Firmware, MATLAB y perfboard listos y verificados en hardware: micrófono INMP441, MAX98357A, OLED, microSD, reproducción MP3, potenciómetros y los 3 pulsadores.

## Dónde está cada cosa

- `DECISIONES.md`: decisiones de diseño justificadas (reloj APLL en la salida I²S, reparto de tareas por núcleo, banda de agudos desplazada a 0.4 fs, uso de memoria, etc.).
- `datos/mediciones/`:
  - `bench.txt`: tiempos de los filtros (ae32 vs ansi).
  - `P10a_latencia.txt`: latencia de escritura en la microSD.
  - `P9e_adc.txt` y `P9e_adc.csv`: calibración del ADC contra el multímetro.
  - `P8e_*.mat` y `P9d_*.mat`: respuestas medidas en la ESP32 frente a MATLAB.
- `hardware/`:
  - `perfboard.md` y `montaje.html`: distribución en la perfboard 12×18.
  - `guia_soldadura.html`: uniones pin a pin.
  - `ensamble3d.html`: cómo entra la placa en el gabinete.
  - `conexiones.csv`: tabla de conexiones.
- `parte2_firmware/README.md`: lista de comandos del monitor serie.

## Resultados clave

| Medición | Resultado |
|---|---|
| Latencia de audio (comando `eco`) | 51.4 ms (máximo teórico 64 ms) |
| Escritura en microSD (P10a, 60 s) | media 8.73 ms, máximo 43.53 ms; buffer de 512 ms (≈12× de margen) |
| ADC (P9e), error máximo | 19 mV con ajuste polinomial vs 169 mV con la calibración de fábrica |
| Biquad ESP32 vs MATLAB (P8e) | 0.014 dB de error máximo |
| FIR ESP32 vs MATLAB (P8e) | −140 dB de error en el tiempo |
| Aceleración ae32 vs ansi | 2.6× (biquad), 4.9× (FIR) |
| Decodificación MP3 (Helix) | 2.43 ms por trama de 26.12 ms (≈10 % de un núcleo en mono); 0 subdesbordes |

## Limitación observada

En la perfboard aparecen clics esporádicos que dependen de la posición de los cables del MAX98357A. Se atribuyen al acople entre su salida clase D y las líneas I²S (BCLK, LRC, DIN). Los contadores de subdesbordes, recortes y bloques perdidos no aumentan (comando `info`), así que no es un problema de tiempo real. Se reducen trenzando los cables del parlante y alejándolos de las líneas I²S.

## Respuestas a `ARCHIVOS_FALTANTES_MT417.md` (25/10)

### P12(b): descomposición de la latencia

Datos de partida: fs = 32 kHz y bloque de 256 muestras, o sea 8 ms. DMA de entrada y de salida con 6 descriptores de 256 tramas cada uno (`audio_io.c`).

| Tramo | Retardo | Por qué |
| --- | --- | --- |
| DMA de entrada | 8 ms | `i2s_channel_read` entrega un bloque cuando el descriptor se llenó: la muestra más antigua del bloque tiene 8 ms |
| Cola y procesamiento | 0 a 8 ms | La cola suele estar vacía (0 bloques perdidos); el DSP procesa un bloque en mucho menos de 8 ms |
| DMA de salida | 40 a 48 ms | `i2s_channel_write` se bloquea hasta que se libera un descriptor, así que en régimen hay 5 o 6 descriptores llenos por delante |
| Recorrido acústico | ~0.3 ms | Unos 10 cm entre parlante y micrófono en la prueba |
| **Total teórico** | **48 a 64 ms** | |
| **Medido (`eco`)** | **51.4 ms** | Dentro del rango; la salida es la que más aporta |

- **`eco` sí mide la latencia del modo Monitorear.** El pulso se genera en la tarea DSP al escribir un bloque, pasa por el DMA de salida, el parlante, el aire, el micrófono y el DMA de entrada, y se detecta en la DSP. Son los mismos tramos que recorre la voz en Monitorear (entrada → DSP → salida), más el recorrido acústico.
- **Falta el registro original de los 51.4 ms.** Erick lo repite con `eco` 4 veces (`P12b_eco.txt`, `GUIA_USO.md`).
- **Para bajar la latencia:** usar 2 o 3 descriptores de salida en vez de 6 (16 a 24 ms), a costa de más riesgo de subdesbordes al cambiar de modo.
- **Realimentación acústica:**
  - el micrófono va en un tubo con espuma y lejos del parlante;
  - el limitador evita que se dispare;
  - el volumen de Monitorear se limita;
  - una mejora posible es un notch o un supresor de realimentación en la frecuencia que oscile.

### P11(c): dimensionamiento de memorias y medición de subdesbordes

- **DMA de salida:** 6 × 256 muestras = 34.8 ms a 44.1 kHz. Una trama MP3 (1152 muestras) son 4.5 bloques. Decodificarla tarda 2.43 ms (medido), así que sobra margen.
- **Memoria circular de la microSD a la DSP:** 16 kB = 1.0 s de MP3 a 128 kbit/s, 0.41 s a 320 kbit/s y 186 ms de WAV de 44.1 kHz. Comparado con el peor caso de lectura de la SD (decenas de ms, como en P10a), alcanza.
- **Cómo se cuentan los subdesbordes:** con el evento `on_send_q_ovf` del driver I²S. ESP-IDF lo dispara cuando el DMA terminó de enviar un descriptor y no había datos nuevos, y vuelve a enviar el anterior o ceros. Eso es exactamente un subdesborde audible.
  - `info` muestra el contador. Al cambiar de modo sube unas pocas veces, por el relleno con ceros; en régimen queda fijo.
  - Ejemplo en la perfboard (23/10): el contador quedó fijo en 12 mientras se buscaban los clics, así que esos clics no eran subdesbordes.
- **Pendiente:** el registro completo de una canción a 128 y a 320 kbit/s (`P11c_repr.txt`, Erick).

### P9(d): la medida en el ESP32 incluye la preatenuación

El comando `prueba eq` pasa el ruido por la cadena completa, que preatenúa el máximo de |H| (P9c): −12 dB en «graves +12» y «agudos +12», 0 dB en «medios −12». Por eso en la figura anterior la curva medida aparecía 12 dB por debajo de la teórica en dos paneles.

`p9_ecualizador.m` ahora suma de vuelta esa preatenuación (calculada igual que en `dsp_cadena.c`), lo indica en la leyenda y guarda en `P9.txt` la diferencia máxima entre medida y teoría. El limitador estaba apagado en esa prueba.

### P9(e): calibración en el firmware

Antes, el firmware usaba la calibración de fábrica (eFuse). Desde el 25/10 aplica el polinomio de grado 3 ajustado en `p9e_adc.m` (`potenciometros.c`). El comando `adc` imprime el valor crudo, el de fábrica y el del polinomio.

El ajuste es de 5 puntos con 4 coeficientes, así que su error (19 mV) es optimista. Falta validarlo con puntos nuevos en los tres canales (`P9e_validacion.csv`, Erick). `p9e_adc.m` ya los analiza si existe el archivo.

### P13(e) y figura conjunta: tasas uniformadas

Todas las tasas son ahora tamaño completo / duración:

| Códec | Cómo se mide la tasa |
| --- | --- |
| MP3 propio | Tamaño del `.mp3` |
| LAME | Tamaño real del `.mp3` (antes se usaba la tasa nominal) |
| ADPCM | WAV IMA con su cabecera de 60 B (antes: tasa asintótica de los bloques) |
| Wavelet | Flujo de bits completo con su cabecera de 32 bits; no tiene contenedor |

- **Duración:** la misma `musica.wav` de 5 s para todos. Cada códec trabaja a su propia fs y se compara contra la fuente remuestreada a esa fs.
- **SNR:** en la banda común de 20 Hz a 7 kHz.
- **Alcance de P13(e):** el compresor está en MATLAB. La guía pide construirlo y compararlo en la curva tasa-distorsión, no integrarlo en el ESP32. En el ESP32 están la DWT, el umbralado y las energías (P13b a P13d).

### P4(b): búsquedas

`p4_cuantificacion.m` guarda `P4b_busquedas.csv`, con las iteraciones y la diferencia de `global_gain` caso por caso, y anota en `P4.txt` los motivos de parada del lazo externo.
