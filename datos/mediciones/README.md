# Mediciones crudas

Cada archivo de esta carpeta es una medición directa del hardware: lo que imprime el ESP32 o lo que capturan las herramientas de `parte2_firmware/herramientas/`. Los análisis los hacen los scripts de `parte2_firmware/matlab/`; los números finales quedan en `datos/resultados/`.

**Condiciones comunes (si una fila no dice otra cosa):**
- **Placa:** ESP32 DevKit V1 de 30 pines (ESP32-WROOM-32, sin PSRAM, flash de 4 MB, CPU a 240 MHz).
- **Firmware:** `parte2_firmware`, compilado con ESP-IDF 5.5.6 y esp-dsp 1.8.2 (`dependencies.lock`).
- **Audio:** micrófono INMP441 en I²S0 a 32 kHz, mono (canal izquierdo, L/R a GND), y MAX98357A en I²S1 con reloj APLL.
- **Consola:** UART a 921600 baudios.

**Montaje:**
- Hasta el 22/10: protoboard (juego de desarrollo de Manuel).
- Desde el 23/10: perfboard de 12 × 18 cm (`hardware/perfboard.md`).

Al agregar una medición, añadir una fila con fecha, quién la hizo, condiciones y el script que la analiza.

| Archivo | Problema | Fecha y responsable | Cómo se obtuvo | Condiciones | Análisis |
| --- | --- | --- | --- | --- | --- |
| `prueba_mic.wav` | Hito 1 (P7) | 22/10, 12:26, Manuel | `esp32_captura` de ~1 s con el micrófono, en silencio | Protoboard, 32 kHz, 16 bits, sin filtro ni EQ (captura cruda después del paso-alto de 20 Hz) | Solo verificación de la adquisición; no se usa en el informe |
| `prueba_voz.wav` | Hito 1 (P7) | 22/10, 12:32, Manuel | `esp32_captura` de ~1 s hablando a ~10 cm | Igual que la anterior | Solo verificación; no sirve para P10 ni P13 (dura ~1 s y no hay referencia limpia) |
| `P10a_latencia.txt` | P10(a) | 22/10, 15:00, Manuel | `grabar wav 60` y luego `latencia` (salida del monitor serie, copiada tal cual) | Protoboard, microSD de 8 GB FAT32 por SPI a 10 MHz (reintento automático tras errores de CRC a 20 MHz), escrituras de 4096 B | Valores directos: media de 8.73 ms, máximo de 43.53 ms, 0 bloques perdidos |
| `bench.txt` | P8(e), P10(d), P13(b) | 22/10, 15:06, Manuel | Comando `bench` | Bloques de 1024 muestras, CPU a 240 MHz, ciclos con `esp_cpu_get_cycle_count` | `p8e_esp32.m` (ciclos copiados en `ciclos`); P13b se lee directo |
| `P9e_adc.txt` | P9(e) | 22/10, 15:00, Manuel | Comando `adc` en 5 posiciones del potenciómetro de graves | Atenuación de 12 dB y 16 lecturas promediadas; tensión del cursor medida con multímetro | — |
| `P9e_adc.csv` | P9(e) | 22/10, 15:22, Manuel | Los mismos 5 puntos en tabla: `v_multimetro_mV, crudo, mv_calibrado` (calibración de fábrica) | Igual que la anterior | `p9e_adc.m` (polinomio de grado 3) |
| `P8e_biquad.mat`, `P8e_fir.mat` | P8(e) | 22/10, 22:05, Manuel | `esp32_prueba("COM4", "prueba biquad 16000", ...)` y `"prueba fir 16000"` | Barrido logarítmico de 20 Hz a 0.45 fs con amplitud 0.5, fs = 16 kHz, procesado dentro del ESP32 con esp-dsp (ae32); limitador apagado, sin ecualizador | `p8e_esp32.m` |
| `P9d_graves.mat`, `P9d_medios.mat`, `P9d_agudos.mat` | P9(d) | 22/10, 22:06, Manuel | `esp32_prueba("COM4", "prueba eq 32000 12 0 0", ...)` y equivalentes | Ruido blanco uniforme con amplitud 0.25, fs = 32 kHz, cadena completa del ESP32 con **preatenuación activa** (−12 dB en graves y agudos, 0 dB en medios) y limitador apagado | `p9_ecualizador.m` (suma de vuelta la preatenuación) |
| `mushra/` | P6(d) | 23/10, Manuel | `p6d_mushra_preparar.m` | Estímulos de 3 señales × 7 condiciones; las respuestas de los oyentes van en `P6d_mushra_<oyente>.csv` | `p6d_mushra_resultados.m` |
| `P12c_carga.txt` | P12(c) | 29/10, 10:16-10:28, Erick | `carga 5` en monitor, grabar, reproducir (L2_128 y M2_320), ram y wavelet | Perfboard fuera del gabinete, solo USB, firmware e9ab9bc-dirty; eq y filtro apagados | Ventanas de 5 s: máximo 25.8 % en núcleo 1 con M2_320; RAM solo en espera, EQ/filtros apagados |
| `P12b_eco.txt` | P12(b) | 29/10, 10:44, Erick | `modo monitor` y `eco` ×4 | Igual; parlante a ~22 cm del micrófono, cuarto en silencio | Promedio 51.53 ms; sin el tramo de aire 50.89 ms |
| `P11c_repr.txt` | P11(c) | 29/10, 10:49-10:55, Erick | `reproducir` de L2_128 y L2_320 completas, `carga 5` a los 10 s, `repr` al final | Igual; volumen 0 dB | 0 incrementos del contador TX durante cada canción; decodificar ~5.4–5.6 ms por trama estéreo. Raspado audible sin causa aislada |
| `P11d_notas.txt` | P11(d) | 29/10, 11:14, Erick | L2_128 (44.1 kHz) → G000.WAV (32 kHz), 3 veces, al oído | Igual | Sin clic en los 3 cambios |
| `P13c_energias.txt` | P13(c) | 29/10, 11:47, Erick | L2_16K.WAV con `wavelet 1` y `energias 1`, 10 s | Igual | Tras ponderar por número de coeficientes: 96.12 % de energía bajo 1 kHz en las 20 tramas observadas; las notas normalizan potencia por coeficiente y dan 99 % |
| `P12d_resistencia.txt` | P12(d) | 29/10, 11:53-12:25, Erick | `resistencia 30` | Igual | 24 ciclos, 0 fallos/reinicios reportados, 291 bloques de entrada perdidos. Heap estable en los últimos 13 ciclos; no prueba ausencia universal de fugas |
| `P9e_validacion.csv`, `P9e_validacion_notas.txt` | P9(e) | 29/10, 12:49-13:13, Erick | `adc` y multímetro DT-830B (escala 20 V) en 5 puntos por canal | Igual | `p9e_adc.m`. Fábrica: máx. 47 mV, RMS 27 mV; polinomio: máx. 137 mV, RMS 68 mV |
| `P7d_silencio_48k_02..08.wav`, `P7d_notas.txt` | P7(d) | 30/10, 18:56, Erick | `esp32_capturas("COM6", 48000, 8, 1.3, "P7d_silencio_48k")` | Dentro del gabinete con el micrófono afuera, solo USB, cuarto en silencio; cada tramo dura 0.81 s (38 912 muestras) | Siete archivos conservados: 5.674667 s, por debajo de 10 s. Análisis Welch/A adicional en `revision_erick31`; no confundir RMS respecto de 1 con dBFS respecto de seno de plena escala. El tramo 01 excluido solo se conserva descrito en las notas |
| `P7c_tono_<f>.wav`, `P7c_niveles.csv`, `P7c_notas.txt`, `P7c_sonometro.txt` | P7(c) | 30/10, Erick | Tonos de 100 a 8000 Hz desde la laptop a 30 cm, 1 s por tono; nivel con app de sonómetro del celular | Serie 3, sin espuma | `p7c_respuesta.m`. 100 Hz no es fiable (dominado por 294 Hz) y 200 Hz está contaminado; sonómetro sin calibrar: revisar 6 y 8 kHz |
| `P11e_max.wav`, `P11e_dac.wav`, `P11e_max_igualado.wav`, `P11e_notas.txt`, `P11e_resultados.md`, `P11e_espectros.png` | P11(e) | 30/10, Erick | MAX: `tono 1000 -6`; DAC: `dac 1000` (sale ~925 Hz), perilla del PAM a ~1/4; MAX igualado: `tono 925 -18.269` | Solo USB; parlante cambiado entre MAX y Lout del PAM con todo apagado y devuelto al MAX | `p11e_dac.m` lee el par original; el par a igual nivel es `P11e_max_igualado.wav` frente a `P11e_dac.wav` (diferencia −0.342 dB) |
| `../grabaciones/voz.wav`, `../grabaciones/adpcm_voz.wav` | P10, P13(d) | 30/10, Erick | `grabar wav 20` (G002.WAV) y `grabar adpcm 20` (A025.WAV) leyendo el mismo texto a ~15 cm | Dentro del gabinete, solo USB; 640 000 muestras a 32 kHz, 0 bloques perdidos | `p10_adpcm.m` y `p13_wavelet.m`. Son dos lecturas distintas: no restarlas para medir el error del códec |

## Estado de las mediciones

Los registros del 29 y 30 de octubre corresponden al aparato de Erick. La grabación de ruido reúne siete tramos aceptados. El par de comparación de salidas se igualó cerca de 925 Hz. El contador de resistencia acumuló 291 descartes y las grabaciones individuales informaron cero pérdidas. La reversión del ADC a fábrica se documentó después de estas pruebas. El estado del montaje y el video se consulta en `PENDIENTES_MT417.md`.

Los `*_crudo.txt`, capturas de ajuste y verificaciones JSON citados en las notas no acompañan esta copia. Los extractos presentes se distinguen de esos respaldos completos. El fuente exacto de la compilación `e9ab9bc-dirty` requiere conservar sus cambios locales.

Los análisis adicionales del 31/10 están en `datos/resultados/revision_erick31/`; no sustituyen los registros crudos ni modifican sus muestras. Se reproducen con `informe/latex/codigo/revisar_erick31.py`.

## Registro del 4 de diciembre

Las cinco fichas P6d_mushra_O01.csv a P6d_mushra_O05.csv registran 21 puntajes por oyente. P6d_sesiones.csv conserva las condiciones de escucha. Los niveles de los WAV de P6 están en `../resultados/P6_niveles_estimulos.csv`.
