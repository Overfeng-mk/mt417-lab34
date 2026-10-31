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

El 25/10 se probó en el firmware un polinomio de grado 3 ajustado con 5 puntos (19 mV de error en esos puntos, contra 169 mV de la calibración de fábrica). La validación de Erick con **15 puntos nuevos** en los tres canales (`P9e_validacion.csv`) lo descartó:

| Calibración | Error máximo | Error RMS |
| --- | --- | --- |
| Fábrica (eFuse) | 47 mV | 27 mV |
| Polinomio de grado 3 | 137 mV | 68 mV |

- **Por qué falló el polinomio:** 5 puntos para 4 coeficientes dejan un solo grado de libertad, y dos de los puntos estaban donde el ADC satura (0 V da código 0 y 3.3 V da 4095). El ajuste se dobló para pasar por ellos y se aleja en los extremos. Los 169 mV de la fábrica venían justamente de esos puntos saturados; dentro del tramo útil, la fábrica es buena.
- **Decisión (31/10):** el firmware vuelve a la calibración de fábrica, que es la calibración aplicada que pide P9(e). `adc` sigue mostrando las dos para comparar.
- **Para el informe:** la caracterización (no linealidad cerca de 0 y 3.3 V), la propuesta del polinomio y su validación fuera del ajuste son un resultado en sí: muestran por qué hay que validar con puntos nuevos.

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

## Mediciones de Erick (29 y 30/10): lectura técnica

Las condiciones y los números de cada prueba están en `datos/mediciones/README.md` y en las notas de Erick. Aquí, lo que cambia o hay que explicar en el informe.

- **P7(c):**
  - 100 Hz y 200 Hz se excluyen: el tono es solo el 4 % y el 66 % de la energía captada (el parlante de la laptop no reproduce bien graves).
  - En 500 Hz a 4 kHz, lo medido queda unos 10 a 17 dB por encima de lo esperado según el sonómetro del celular. Es lo esperable con una app sin calibrar, que además puede aplicar ponderación.
  - En 6 y 8 kHz la diferencia sube a ~40 dB: el celular marca 34 a 37 dB mientras el INMP441 capta el mismo nivel que a 1 kHz, así que esas lecturas del celular no son confiables.
  - Conclusión: la prueba confirma que el micrófono capta toda la banda; la curva absoluta queda limitada por la referencia. `p7c_respuesta.m` marca los tonos excluidos.
- **P7(d):** 7 tramos de 0.81 s a 48 kHz (5.7 s útiles; a 48 kHz la captura máxima es 0.81 s). El tramo 01 tiene el transitorio del cambio de fs y Erick lo dejó fuera.
  - Resultado previsto con `p7d_ruido.m`: unos −81 dBFS(A), es decir SNR ≈ 55 dBA y ruido equivalente ≈ 39 dBA SPL, frente a 61 y 33 dBA de la hoja de datos.
  - Los ~6 dB de diferencia son coherentes con el ruido del recinto que Erick anotó (autos y una radio lejanos).
- **P11(c): decodificación estéreo.** Las canciones L2 y M2 son estéreo: Helix decodifica los dos canales antes de mezclar a mono.
  - Tarda **5.4 ms por trama** (máximo 6.2 ms, 24 % de los 26.12 ms) y usa el 21 % del núcleo 1.
  - El dato de 2.43 ms (≈10 %) es de un MP3 mono (`musica_128.mp3`); Erick lo confirmó en P12d (2.415 ms).
  - En las dos canciones completas hubo 0 subdesbordes y 0 errores de decodificación.
- **Subdesbordes "12" en `info`:** son los del arranque y los cambios de modo, por el relleno con ceros. Durante la reproducción, el contador propio de `repr` es 0.
- **P12(b):** 51.53 ms de promedio en 4 mediciones (σ = 0.09 ms), con el parlante a 22 cm. Sin el tramo de aire (0.64 ms), la latencia del modo Monitorear es **50.9 ms**, dentro de los 48 a 64 ms teóricos.
- **P12(c):** la carga máxima es del 25 % en el núcleo 1 al reproducir MP3 estéreo; en los demás modos queda por debajo del 11 %. La memoria interna libre mínima fue 72 kB, en el modo RAM (que reserva 81 kB para 5 s de ADPCM).
- **P12(d):** 24 ciclos en 30 min, con 0 fallos, 0 reinicios y 0 subdesbordes. No hay fuga de memoria: la RAM bajó 216 B una sola vez y se mantuvo.
- **Bloques perdidos en P12d (291) y P13c (5):** ocurren solo en los cambios de modo y de fs, **nunca dentro de una grabación** (0 en las 24 de P12d).
  - Mientras el DSP abre un archivo (precarga de hasta 500 ms), reconfigura el I²S o reproduce, no lee la cola del micrófono. Son 8 bloques de capacidad (64 ms), así que los bloques que llegan en ese momento se descartan.
  - En esos instantes el micrófono no se usa. Son 2.3 s de entrada en 30 min (0.13 %).
- **P11(e):** la comparación justa es MAX igualado (925 Hz, −18.3 dBFS) frente a DAC + PAM8403 (925 Hz). Los dos llegan al micrófono con el mismo nivel (−0.34 dB de diferencia).
  - Relación armónicos/fundamental: MAX ≈ 3.6 % y DAC + PAM ≈ 0.55 %.
  - Es una medición **acústica de toda la cadena**: con el MAX a bajo nivel domina la distorsión del parlante y de la sala. No mide la SNR eléctrica de cada DAC.
  - SNR teórica de cuantificación: 92 dB (MAX a −6 dBFS), 80 dB (MAX a −18.3 dBFS) y 49.9 dB (DAC de 8 bits).
- **Raspado en las canciones MP3:** Erick lo oyó por momentos, con 0 subdesbordes y 0 errores. No apareció con un tono ni con un WAV a 32 kHz.
  - Pendiente de Manuel: probar con el adaptador de 5 V conectado (todas las pruebas de Erick fueron solo con el USB, y la música exige picos de corriente al MAX), un tono a 44.1 kHz (`fs 44100` y `tono 6000 -12`) y el MP3 en la PC.

