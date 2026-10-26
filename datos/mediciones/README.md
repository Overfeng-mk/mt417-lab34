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

## Pendientes (ver `GUIA_USO.md`, sección 8)

**Erick:**
- P7c: `P7c_tono_<f>.wav` y `P7c_niveles.csv`.
- P7d: `P7d_silencio_48k_*.wav`.
- P10: grabaciones propias en `datos/grabaciones/`.
- P11c: `P11c_repr.txt`.
- P11d: `P11d_notas.txt`.
- P11e: `P11e_max.wav` y `P11e_dac.wav`.
- P12b: `P12b_eco.txt`.
- P12c: `P12c_carga.txt`.
- P12d: `P12d_resistencia.txt`.
- P9e: `P9e_validacion.csv`.
- P13c: `P13c_energias.txt`.

**Braulio:**
- P6d: `P6d_mushra_<oyente>.csv`.
