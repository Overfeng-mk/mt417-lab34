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
