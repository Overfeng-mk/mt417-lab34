# Firmware (ESP-IDF 5.x)

Estado actual: firmware de medición más la cadena de procesamiento de P8 y P9.
- Micrófono INMP441 a 32 kHz; tono o monitor (micrófono → parlante) por el MAX98357A.
- Cadena DSP: filtro seleccionado → ecualizador de 3 bandas → limitador.
- Potenciómetros en ADC1 y captura del micrófono por el puerto serie.

Tareas: `i2s_rx`, `ui` y `pots` en el núcleo 0; `dsp` en el núcleo 1, unidas por una cola de bloques de 256 muestras.
Funciona con ESP32-WROOM-32 (sin PSRAM, la captura queda limitada a 2 s) y con WROVER.

El ecualizador usa esp-dsp (`dsps_biquad_f32`). El gestor de componentes lo descarga solo en la primera compilación
(`main/idf_component.yml`), así que esa vez hace falta internet.

## Compilar y cargar

1. Instalar VS Code con la extensión "ESP-IDF" (elegir la versión 5.1 o superior en el asistente).
2. Abrir la carpeta `parte2_firmware`.
3. Elegir el puerto del ESP32 y el chip `esp32`.
4. `ESP-IDF: Build, Flash and Monitor` (o `idf.py -p COM5 flash monitor` en la terminal de ESP-IDF).
5. El monitor debe estar a 921600 baudios (ya viene configurado en `sdkconfig.defaults`).

## Comandos (escribirlos en el monitor serie)

| Comando | Qué hace |
| --- | --- |
| `ayuda` | Lista los comandos |
| `tono 1000 -12` | Tono de 1 kHz a −12 dBFS por el parlante (`tono 0` lo apaga) |
| `monitor 1` | Micrófono → parlante (`monitor 0` vuelve al tono) |
| `canal 1` | Lee el canal derecho del micrófono (por si L/R quedó en 3.3 V) |
| `nivel` | Nivel RMS y pico del micrófono en dBFS |
| `captura 10` | Graba 10 s y los envía en binario (usar `herramientas/esp32_captura.m`) |
| `fs 48000` | Cambia la fs de entrada y salida (8 a 48 kHz) sin reiniciar; `fs 32000` vuelve a la de operación |
| `info` | fs, captura máxima, RAM libre y bloque mayor, bloques perdidos, carga del DSP y estado del ecualizador |
| `eq 1` | Activa el ecualizador (`eq 0` lo desactiva) |
| `ganancias 12 0 -6` | Graves, medios y agudos en dB (−12 a +12); desactiva los potenciómetros |
| `pots 1` | Las ganancias salen de los potenciómetros (solo con los potenciómetros conectados) |
| `filtro pb_biquad` | Filtro antes del ecualizador: `ninguno`, `pb_biquad`, `pb_fir`, `pa`, `notch`, `voz` |
| `limitador 0` | Quita el limitador de salida (por defecto está activo) |
| `adc` | Lectura cruda y en mV de los tres potenciómetros (P9e) |
| `bench` | Ciclos por muestra de esp-dsp optimizado contra C genérico (P8e) |
| `prueba biquad 16000` | Barrido digital por el filtro y envío de entrada y salida (usar `herramientas/esp32_prueba.m`) |

## Prueba del Hito 1

1. `nivel` con silencio y luego hablando cerca del micrófono: el RMS debe subir claramente.
2. `tono 1000 -12`: debe escucharse el tono por el parlante.
3. Si `nivel` siempre marca −180 dBFS o un valor fijo, probar `canal 1`.

## Problemas 8 y 9 en el ESP32

En MATLAB, con el ESP32 conectado (cambiar `COM5`):

```matlab
addpath('parte2_firmware/herramientas')
esp32_prueba("COM5", "prueba biquad 16000", "P8e_biquad");
esp32_prueba("COM5", "prueba fir 16000", "P8e_fir");
esp32_prueba("COM5", "prueba eq 32000 12 0 0", "P9d_graves");
esp32_prueba("COM5", "prueba eq 32000 0 -12 0", "P9d_medios");
esp32_prueba("COM5", "prueba eq 32000 0 0 12", "P9d_agudos");
```

Después, `parte2_firmware/matlab/main_parte2.m` superpone lo medido sobre lo teórico. Los ciclos del comando `bench`
se copian a mano en `matlab/p8e_esp32.m`.

Con el parlante: `monitor 1`, `eq 1`, `ganancias 12 0 0`. Hablando cerca del micrófono, los graves deben subir.
