# Guía de uso del aparato (MT417 Lab 3-4)

Para usar el sistema sin haber escrito el firmware: cargarlo, manejarlo con los botones o por comandos y hacer las mediciones que faltan. El firmware y la perfboard ya están probados en hardware (micrófono, MAX98357A, OLED, microSD, MP3, potenciómetros y los 3 botones).

Lista completa de comandos: `parte2_firmware/README.md`. Conexiones: `hardware/perfboard.md` y `hardware/guia_soldadura.html`.

## 1. Qué instalar (una sola vez)

1. **Driver CP2102** (Silicon Labs CP210x VCP para Windows). Sin él, la ESP32 no aparece como puerto COM.
2. **VS Code** con la extensión **ESP-IDF**, versión 5.5.
3. **MATLAB** con Signal Processing Toolbox, solo para las capturas y el análisis.
4. Ver el puerto en el *Administrador de dispositivos → Puertos (COM y LPT)*: aparece como "Silicon Labs CP210x" (en la laptop de Manuel fue COM4).

## 2. Cargar el firmware

1. En VS Code: *File → Open Folder* → `parte2_firmware`. Si pregunta por el modo restringido, elegir **Trust**.
2. Abajo, en la barra de ESP-IDF, elegir el puerto COM, el chip `esp32` y el método **UART**.
3. Clic en la **llama** (*Build, Flash and Monitor*). La primera compilación tarda varios minutos.
4. Al terminar se abre el monitor serie (921600 baudios, ya configurado). Debe salir el arranque y `microSD montada`.
5. Para escribir comandos, hacer clic dentro de la terminal, escribir y dar **Enter**. **No hay eco**: lo que se escribe no aparece, solo la respuesta.
6. Para cerrar el monitor: el **ícono de basurero** de la terminal. Ctrl+] no funciona con teclado en español.

Si se cambió `sdkconfig.defaults`, borrar el archivo `parte2_firmware/sdkconfig` antes de compilar.

## 3. Encender

- **Fuente:** 5 V por el jack DC-022B (centro = +). Con el USB-C conectado también funciona; la ESP32 tiene un diodo.
- **Estado al arrancar:**
  - modo tono, en silencio;
  - fs = 32 kHz;
  - ecualizador **apagado** y potenciómetros **apagados**;
  - limitador activo y volumen 0 dB.
- **OLED:** muestra el modo, la fs, el estado del EQ (con una **P** al final si mandan los potenciómetros), el filtro y una línea propia de cada modo.

## 4. Botones

| Botón | Toque corto | Sostenido (> 0.7 s) |
| --- | --- | --- |
| MOD (GPIO4) | Siguiente modo: tono → monitor → grabar → reproducir → ram → wavelet → tono | EQ sí/no |
| ACC (GPIO14) | Acción del modo: tono 1 kHz sí/no · monitor: medir latencia · grabar: empezar/parar · reproducir: play/stop · ram: grabar 5 s · wavelet: siguiente umbral | Filtro sí/no |
| SEL (GPIO16) | Reproducir: siguiente archivo · grabar: WAV ↔ ADPCM · otros modos: siguiente filtro | Potenciómetros sí/no |

**Para que los potenciómetros cambien el sonido** hay que encender el EQ (MOD sostenido o `eq 1`) y los potenciómetros (SEL sostenido o `pots 1`). Perilla al centro = 0 dB, toda a la izquierda = −12 dB, toda a la derecha = +12 dB. Orden: graves, medios, agudos.

## 5. Comandos más usados

| Para | Comando |
| --- | --- |
| Ver el estado (contadores de errores, carga, EQ) | `info` |
| Tono de prueba | `tono 1000 -12` · apagar: `tono 0` |
| Oír el micrófono | `monitor 1` + `volumen 12` (la voz llega baja) |
| Ecualizador | `eq 1` + `pots 1`, o `ganancias 6 0 -6` |
| Archivos de la microSD | `ls` |
| Reproducir | `reproducir 2` (número de `ls`) · `sig` · `parar` |
| Grabar | `grabar wav 20` / `grabar adpcm 20` (segundos) · `parar` |
| Borrar grabaciones de prueba | `borrar grabaciones` (las canciones no se tocan) |
| Fuerza de las salidas I²S (por si hay clics) | `fuerza 1` (por defecto 2) |

## 6. microSD

- FAT32, archivos en la raíz. Las grabaciones salen como `G###.WAV` (PCM) y `A###.WAV` (IMA ADPCM).
- **Apagar antes de sacar o meter la tarjeta.** Al volver a meterla, presionar **EN** para que se monte de nuevo.
- Para pasar archivos a la PC: adaptador microSD → USB.
- Si al arrancar sale un error de la SD (`0x108`, `0x109`): revisar que la tarjeta esté bien metida y presionar EN. El firmware baja solo de 20 a 10 MHz si hay errores de CRC.

## 7. MATLAB

```matlab
addpath('parte2_firmware/herramientas')
[x, fs] = esp32_captura("COM4", 1, "nombre");            % graba el micrófono y guarda datos/mediciones/nombre.wav
[x, fs] = esp32_captura("COM4", 1, "nombre", "tono 1000 -6");   % 4.º argumento: comandos antes de capturar
```

- **Solo un programa puede usar el puerto.** Cerrar el monitor de VS Code (basurero) antes de correr MATLAB.
- **Abrir el puerto desde MATLAB reinicia la ESP32** y se pierde lo configurado. Por eso los comandos van en el 4.º argumento.
- Sin PSRAM, cada captura dura **como máximo ~1.4 s**. Para más tiempo, `esp32_capturas` graba varios tramos seguidos.

## 8. Mediciones que faltan con el aparato

La tabla reúne procedimientos y nombres de archivo. Guardar cada nueva toma con un nombre único.

Los nombres de los archivos siguen `CONTRATO.md`: `datos/mediciones/<problema>_<prueba>.wav` o `.txt`. **Para guardar texto del monitor:** seleccionarlo en la terminal, copiarlo y pegarlo en un `.txt` con ese nombre.

| Problema | Qué hacer | Qué guardar |
| --- | --- | --- |
| P7c | Ver `hardware/procedimiento_P7.md` (tonos de 100 Hz a 8 kHz a 30 cm). Análisis: `p7c_respuesta.m` | `P7c_tono_<f>.wav` y `P7c_niveles.csv` |
| P7d | En silencio: `esp32_capturas("COM4", 48000, 15, 1.3, "P7d_silencio_48k_sesion02")`. Usar un prefijo nuevo por sesión. Para analizar solo esa sesión, trabajar en una copia del proyecto y dejar en `datos/mediciones/` únicamente sus WAV de silencio aceptados bajo el patrón `P7d_silencio_48k_*.wav`. Conservar por separado todos los originales y verificar los 10 s útiles. | `P7d_silencio_48k_*.wav` |
| P10 y P13d | En silencio, a ~15 cm del micrófono: `grabar wav 20` leyendo un texto, y luego `grabar adpcm 20` leyendo lo mismo. Pasar los archivos a `datos/grabaciones/`: el `G###.WAV` renombrado a `voz.wav` y el `A###.WAV` a `adpcm_voz.wav`. Análisis: `p10_adpcm.m` y `p13_wavelet.m` (usa `voz.wav` para el umbralado) | `voz.wav`, `adpcm_voz.wav` y una línea en `datos/mediciones/README.md` |
| P11c | `reproducir n` de `L2_128.MP3` completa; mientras suena, `carga 5`; al terminar, `repr`. Repetir con `L2_320.MP3` | `P11c_repr.txt` |
| P11d | Reproducir una canción (44.1 kHz) y luego una grabación (32 kHz): no debe oírse un clic al cambiar | Anotarlo en `P11d_notas.txt` |
| P11e | (1) Parlante en el MAX: `esp32_captura("COM4", 1, "P11e_max", "tono 1000 -6")`. (2) Apagado, pasar los 2 cables del parlante a **Lout** del PAM8403 (nunca las dos salidas a la vez), perilla del PAM baja: `esp32_captura("COM4", 1, "P11e_dac", ["tono 0", "dac 1000"])`. Misma distancia en las dos. Al terminar, devolver el parlante al MAX. Análisis: `p11e_dac.m` | `P11e_max.wav`, `P11e_dac.wav` |
| P12b | `modo monitor` y luego `eco` 4 veces (o ACC en modo monitor) | `P12b_eco.txt` |
| P12c | En cada modo (monitor, grabar, reproducir, ram, wavelet): `carga 5` | `P12c_carga.txt` |
| P12d | `resistencia 30` y dejar 30 min sin tocar | `P12d_resistencia.txt` (el resumen de cada ciclo) |
| P9e validación | Los 15 puntos de validación ya se conservan. El firmware vigente controla el EQ con la conversión de fábrica y conserva el polinomio para la comparación por consola. Registrar el arranque y comprobar centro, extremos y cambios de ganancia con las tres perillas. | `P9e_validacion.csv` con columnas `canal,v_multimetro_mV,crudo,mv_fabrica,mv_polinomio` |
| P13c | Crear en MATLAB una canción a 16 kHz y copiarla a la microSD: `[x,f]=audioread('L2_128.MP3'); y=resample(mean(x,2),16000,f); audiowrite('L2_16K.WAV', 0.9*y(1:30*16000)/max(abs(y)), 16000)`. En el ESP32: `ls`, `reproducir n` de `L2_16K.WAV`, `wavelet 1`, `energias 1`, dejar 10 s y copiar la salida | `P13c_energias.txt` |

Subir todo al repositorio (`git add -A`, `git commit -m "..."`, `git push`). El análisis se corre en MATLAB con `parte2_firmware/matlab/main_parte2.m` (o cada script por separado): deja las figuras en `informe/figuras/` y los números en `datos/resultados/`.

## 9. Problemas conocidos

| Síntoma | Solución |
| --- | --- |
| "No serial ports found" | Instalar el driver CP2102 y usar un cable USB de datos |
| Escribo y no pasa nada | Clic dentro de la terminal y Enter. Que no haya eco es normal |
| MATLAB dice que el puerto está ocupado | Cerrar el monitor de VS Code |
| Clics pequeños en el audio | Trenzar los 2 cables del parlante y alejarlos de D27/D26/D13; probar `fuerza 1`. `info` debe mostrar subdesbordes y recortes sin aumentar |
| Raspado con volumen alto | Bajar `volumen` o la ganancia del EQ; dejar el limitador activo |
| Los potenciómetros no hacen nada | `eq 1` y `pots 1`. Usar `ganancias` apaga los potenciómetros |
| La voz se oye muy baja en monitor | `volumen 12` a `volumen 18` |
| La captura sale más corta de lo pedido | Normal: el máximo es ~1.4 s sin PSRAM |

El contrato vigente se encuentra en `CONTRATO.md`. Los resultados y el estado de cada prueba se consultan en `datos/mediciones/README.md`.
