# Firmware (ESP-IDF 5.x)

Estado actual: firmware completo de P7 a P13, compilado con ESP-IDF 5.5 y probado en la perfboard. Guía de uso paso a paso: `../GUIA_USO.md`.
- Modos: `tono`, `monitor`, `grabar` (WAV PCM16 o IMA ADPCM en la microSD), `reproducir` (MP3, WAV, ADPCM),
  `ram` (5 s en RAM → EQ → parlante) y `wavelet` (monitor a 16 kHz con umbralado DWT).
- Toda señal pasa por la misma cadena: [wavelet] → filtro seleccionado → ecualizador de 3 bandas → limitador → I2S1.
- Potenciómetros en ADC1, pulsadores, captura del micrófono por el puerto serie y mediciones (`bench`, `carga`, `eco`, `latencia`, `repr`).

| Tarea | Núcleo | Prioridad | Comunicación |
| --- | --- | --- | --- |
| `i2s_rx` | 0 | 6 | → cola de 8 bloques de 256 muestras |
| `sd_io` | 0 | 4 | ← memoria circular de grabación (32 kB), → memoria circular de reproducción (16 kB) |
| `ui`, `botones` | 0 | 3 | escriben pedidos en `g_estado`; la tarea DSP los atiende al inicio de un bloque |
| `pots` | 0 | 2 | → banco inactivo del ecualizador |
| `dsp` | 1 | 5 | ← cola (modos con micrófono) o memoria circular (reproducción), → I2S1 |

En los modos con micrófono el ritmo lo marca la entrada; al reproducir lo marca la salida (`i2s_channel_write` se
bloquea cuando el DMA está lleno) y el micrófono deja de alimentar la cola.

Funciona con ESP32-WROOM-32 (sin PSRAM: la captura usa la RAM interna libre y la grabación en RAM va en ADPCM) y con WROVER.

Dependencias: esp-dsp (lo descarga el gestor de componentes la primera vez, `main/idf_component.yml`) y el
decodificador MP3 Helix, que ya viene dentro del repositorio en `components/libhelix-mp3`.

**Después de actualizar `sdkconfig.defaults`** (nombres largos en la microSD, estadísticas de FreeRTOS, sin PSRAM) hay que
borrar el archivo `sdkconfig` de esta carpeta antes de compilar; si no, se siguen usando las opciones viejas.

Pantalla OLED de 0.96" por I2C (SDA 21, SCL 22, dirección 0x3C): muestra el modo, la fs, el ecualizador, el filtro y
una línea propia de cada modo (nivel, archivo, tiempo de grabación, barras de energía de la DWT). Si no está conectada,
el sistema arranca igual. Si la imagen sale corrida, la pantalla es un SH1106: poner `OLED_SH1106` en 1 en `config.h`.

## Compilar y cargar

1. Instalar VS Code con la extensión "ESP-IDF" (elegir la versión 5.1 o superior en el asistente).
2. Abrir la carpeta `parte2_firmware`.
3. Elegir el puerto del ESP32 y el chip `esp32`.
4. `ESP-IDF: Build, Flash and Monitor` (o, en la terminal de ESP-IDF, `idf.py -p COM4 flash monitor` con el puerto que muestre el Administrador de dispositivos).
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
| `volumen 12` | Ganancia de salida en dB antes del limitador (−40 a +30; 0 por defecto). En Monitorear la voz llega a unos −30 dBFS: 12 a 18 dB la hacen audible |
| `adc` | Lectura cruda y en mV de los tres potenciómetros (P9e) |
| `bench` | Ciclos por muestra de esp-dsp optimizado contra C genérico (P8e) |
| `prueba biquad 16000` | Barrido digital por el filtro y envío de entrada y salida (usar `herramientas/esp32_prueba.m`) |
| `modo monitor` | Cambia de modo: `tono`, `monitor`, `grabar`, `reproducir`, `ram`, `wavelet` |
| `estado` | Modo, fs, ecualizador, filtro y archivo en uso |
| `grabar wav 60` | Graba 60 s en la microSD (`grabar adpcm 60` en IMA ADPCM; sin segundos, hasta `parar`). Al cerrar imprime la latencia de escritura |
| `parar` | Detiene la grabación, la reproducción o la RAM |
| `ls` | Archivos `.wav` y `.mp3` de la raíz de la microSD, numerados |
| `borrar <n>` / `borrar grabaciones` | Borra el archivo `n` de `ls`, o todas las grabaciones `G###.WAV` y `A###.WAV` (no toca las canciones) |
| `reproducir 2` | Reproduce el archivo 2 de `ls`; `sig` pasa al siguiente |
| `repr` | Tiempo de decodificación y de procesamiento por trama, carga del núcleo 1 y subdesbordamientos (P11c) |
| `latencia` | Histograma de latencia de escritura de la última grabación y tamaño de la memoria circular (P10a) |
| `ram 5` | Graba 5 s en RAM (ADPCM) y los reproduce en bucle con filtro y EQ; imprime la memoria en int16, float y ADPCM (P10e) |
| `dac 1000` | Tono por el DAC interno de 8 bits en GPIO25 (P11e); `dac 0` lo apaga |
| `wavelet 1` | Etapa wavelet en el modo actual (en `modo wavelet` siempre está); retarda 1024 muestras |
| `umbral suave` | Umbral de Donoho-Johnstone: `no`, `suave`, `duro` (P13d) |
| `energias 1` | Imprime la energía por nivel de la DWT cada 0.5 s y las bandas a la fs actual (P13c) |
| `eco` | Emite un pulso y mide la latencia parlante → micrófono (P12b) |
| `carga 5` | CPU por tarea y por núcleo durante 5 s, pila libre mínima de cada tarea y memoria (P12c) |
| `resistencia 30` | Prueba de 30 min alternando modos con un resumen por ciclo (P12d); repetir el comando la detiene |

## Pulsadores (de panel, a GND)

| Pulsador | Toque corto | Sostenido (> 0.7 s) |
| --- | --- | --- |
| MODO (GPIO4) | Siguiente modo: monitor → grabar → reproducir → ram → wavelet → tono | EQ sí/no |
| ACCIÓN (GPIO14) | Tono: 1 kHz sí/no · Monitor: medir latencia · Grabar: empezar/parar · Reproducir: play/stop · RAM: grabar 5 s · Wavelet: siguiente umbral | Filtro elegido sí/no |
| SEL (GPIO16, RX2) | Reproducir: siguiente archivo · Grabar: WAV ↔ ADPCM · otros: siguiente filtro | Potenciómetros sí/no |

## Problemas 10 a 13 con el hardware

1. microSD en FAT32 con canciones en la raíz: una MP3 a 128 kbit/s y otra a 320 kbit/s (44.1 kHz), una WAV a 16 kHz
   para P13c y las grabaciones que se hagan. Nombres cortos ayudan, pero se aceptan largos.
2. P10a: `grabar wav 60` → `latencia`. El peor caso debe ser menor que la duración de la memoria circular (512 ms).
3. P10d: `bench` da los ciclos por muestra de ADPCM; las grabaciones `G000.WAV` y `A000.WAV` se copian a la PC y se
   comparan con `matlab/p10_adpcm.m`.
4. P10e: `ram 5`, luego mover los potenciómetros (`pots 1`) o usar `ganancias` mientras suena.
5. P11c: `reproducir n` de cada canción completa y `repr` al terminar; `carga 5` mientras suena.
6. P11d: reproducir una canción a 44.1 kHz y luego una grabación a 32 kHz: no debe oírse clic.
7. P11e: `tono 1000 -6` por el MAX98357A y `dac 1000` por GPIO25, capturando con el micrófono a distancia fija
   (`captura 5` en modo tono).
8. P12b: `modo monitor` → `eco` (o el pulsador ACCIÓN).
9. P13b: `bench` (ciclos por trama de Haar y db2 por lifting y convolución, y error de reconstrucción).
10. P13c: `modo wavelet` no reproduce; para una canción: `reproducir n` de la WAV a 16 kHz con `wavelet 1` y `energias 1`.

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
