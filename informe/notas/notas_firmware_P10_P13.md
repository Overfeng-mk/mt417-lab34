# Notas de firmware para el informe: P10 a P13

Código en `parte2_firmware/main`. Compila con ESP-IDF 5.5 (sin errores ni advertencias). Las cifras de tiempo y
latencia de abajo son teóricas o de diseño; las medidas salen de los comandos indicados cuando haya hardware.

## P10a. Grabación en la microSD

- `grabador.c`: la cabecera RIFF se escribe al abrir con tamaños en cero y se reescribe al cerrar (`fseek` al
  inicio). Cabecera y datos pasan por el mismo buffer de 4096 B (8 sectores), así cada `fwrite` cae alineado a 512 B.
  El `FILE*` va sin buffer de stdio (`setvbuf(_IONBF)`).
- `sd_io.c`: microSD por SPI3 (VSPI, pines 18/19/23/5 por IO_MUX) a 20 MHz. La tarea `sd_io` (núcleo 0) saca las
  muestras de una memoria circular (`StreamBuffer`) de 32 kB que llena la tarea DSP.
- Dimensionamiento: 32 kB = 16384 muestras = 512 ms a 32 kHz. Debe superar la **peor** latencia de escritura medida
  con `grabar wav 60` → `latencia` (histograma por rangos: < 1, 2, 5, 10, 20, 50, 100 ms y más). Las tarjetas SD
  tienen picos de cientos de ms al borrar bloques internos; la media no sirve para dimensionar. Si se pierde algún
  bloque se cuenta y se informa ("bloques perdidos").

## P10c. IMA ADPCM

- `ima_adpcm.c`: bloque de 256 B = cabecera de 4 B (muestra inicial, índice) + 252 B × 2 códigos = 1 + 504 = 505
  muestras. Razón exacta: 505 × 16 bit / (256 × 8 bit) = 8080 / 2048 = 3.945:1 (sin contar la cabecera WAV de 60 B).
- Decodificador bit-exacto con ffmpeg (`adpcm_ima_wav`) y con la referencia en MATLAB (`matlab/ima_adpcm_*.m`).
- Ciclos por muestra de codificar y decodificar: comando `bench` (P10d).

## P10e. Grabación de 5 s en RAM

| Formato | 5 s a 32 kHz (160 000 muestras) |
| --- | --- |
| int16 | 320 000 B |
| float32 | 640 000 B |
| IMA ADPCM | 317 bloques × 256 B = 81 152 B |

El ESP32-WROOM-32 no tiene PSRAM y su RAM interna libre es de unos 200 kB en varios tramos, con el mayor bloque
contiguo cerca de 100 kB. Ni int16 ni float caben: se graba en ADPCM en la SRAM interna (`ram 5`), se decodifica
bloque a bloque al reproducir y cada bloque pasa por el filtro y el ecualizador, así los cambios de ganancia se
escuchan en vivo. Con un WROVER (4 MB de PSRAM) cabría en int16 en PSRAM. El comando imprime estas cifras y la
memoria libre real.

## P11a. Helix: bloques del decodificador del Problema 5

| Bloque (P5) | Helix (`components/libhelix-mp3/libhelix-mp3`) |
| --- | --- |
| Sincronía y cabecera de trama | `MP3FindSyncWord`, `UnpackFrameHeader` (`real/bitstream.c`) |
| Información lateral | `UnpackSideInfo` (`real/bitstream.c`) |
| Reserva de bits (main_data_begin) | `MP3Decode` en `mp3dec.c`: acumula main data en `mainBuf` (`MAINBUF_SIZE` = 1940 B) |
| Factores de escala (scfsi) | `UnpackScaleFactors` (`real/scalfact.c`) |
| Huffman (big_values, count1) | `DecodeHuffman`, `DecodeHuffmanPairs/Quads` (`real/huffman.c`, tablas en `hufftabs.c`) |
| Recuantización x^(4/3) · 2^(…) | `Dequantize` → `DequantChannel` (`real/dequant.c`, `real/dqchan.c`) |
| Estéreo M/S e intensidad | `MidSideProc`, `IntensityProcMPEG1` (`real/stproc.c`) |
| Reducción de alias (mariposas) | `AntiAlias` (`real/imdct.c`) |
| IMDCT 36/12, ventanas, solapamiento | `IMDCT36`, `IMDCT12x3`, `WinPrevious`, `HybridTransform` (`real/imdct.c`) |
| Inversión de frecuencia | `FreqInvertRescale` (`real/imdct.c`) |
| Banco polifásico de síntesis | `Subband` → `FDCT32` (`real/dct32.c`) + `PolyphaseMono/Stereo` (`real/polyphase.c`) |

Decisiones de punto fijo que lo hacen viable en tiempo real:
- Todo en enteros de 32 bits en formato Q (por ejemplo Q31 en las tablas de cosenos), con `MULSHIFT32` (producto
  64 bits, se queda la mitad alta): en Xtensa es la instrucción `mulsh` (`real/assembly.h`, rama `__xtensa__`).
- x^(4/3) sin `pow`: tablas `pow43` y `pow43_14` para valores pequeños y un polinomio para los grandes, con la
  parte fraccionaria de la escala 2^(1/4) por tabla (`dqchan.c`).
- Bits de guarda contados en cada etapa (`gb`): si faltan, se escala antes de la IMDCT para no desbordar, en vez de
  usar saturación en cada operación.
- DCT de 32 puntos rápida (factorización tipo Lee) en lugar de la matriz de 32 × 64 del banco polifásico.
- Estado del decodificador: 23.9 kB (`buffers.c`, se reserva al abrir un MP3), más 8.8 kB del lector (buffer de entrada de 4 kB y PCM de una trama), en RAM interna.

## P11b. Estéreo → mono

El MAX98357A es un solo canal (mezcla (L + R)/2 si recibe estéreo). Se mezcla a mono **antes** de procesar
(`lector_audio.c`): el filtro y los 3 biquads del EQ son lineales e invariantes, así que filtrar (L + R)/2 da lo mismo
que filtrar cada canal y mezclar después, a la mitad del costo. Solo el limitador (no lineal) daría una diferencia
mínima. Con dos amplificadores habría que procesar los canales por separado con estados independientes.

## P11c. Tiempos y DMA

- Una trama MPEG-1 de 1152 muestras a 44.1 kHz dura 26.12 ms. `repr` informa el tiempo medio y máximo de
  decodificación y de procesamiento por trama, la carga del núcleo 1 y los subdesbordamientos del I2S1 (contados con
  el evento `on_send_q_ovf` del driver). `carga 5` da el porcentaje por tarea y por núcleo.
- DMA de salida: 6 descriptores × 256 muestras = 1536 muestras = 34.8 ms a 44.1 kHz (48 ms a 32 kHz). Es el colchón
  ante una trama lenta o una lectura lenta de la tarjeta y a la vez la latencia de salida (sumada a la memoria
  circular de reproducción de 16 kB ≈ 1 s de MP3 a 128 kbit/s, que solo afecta el arranque).

## P11d. Cambio de fs sin clics

Al cambiar de archivo con otra fs (`tarea_dsp.c`, `fijar_fs_tx`): la señal anterior termina con una rampa de bajada
(una porción), se llenan los 6 descriptores DMA con ceros mientras se pasa silencio por los filtros para que su estado
quede en cero, se reconfigura el reloj del I2S1, se recalculan los coeficientes a la fs nueva en el banco inactivo
y se conmutan, y la señal nueva entra con una rampa de subida de 10 ms. Lo mismo al cambiar de modo y al detener.

## P11e. DAC interno

`dac 1000` usa el generador de coseno del DAC de 8 bits en GPIO25: no ocupa el I2S0 (que usa el micrófono) ni CPU.
SNR teórica: 6.02 × 8 + 1.76 = 49.9 dB, contra 98.1 dB de 16 bits del MAX98357A. Su frecuencia avanza en pasos de
unos 130 Hz (reloj RTC de 8 MHz / 65536), así que hay que medir la frecuencia real.

## P12a. Máquina de estados

Estados: Tono, Monitor, Grabar, Reproducir, RAM, Wavelet. La interfaz (comandos o pulsadores) escribe
`modo_pedido`; la tarea DSP hace la transición al inicio de un bloque: rampa de bajada, acciones de salida del modo
viejo (cerrar archivo, liberar RAM, volver a 32 kHz), acciones de entrada del nuevo (pasar a 16 kHz en Wavelet) y
rampa de subida. Subestados: Grabar (detenido / grabando), Reproducir (sin archivo / sonando), RAM (vacía / grabando /
reproduciendo en bucle). Tabla de pulsadores y de tareas en `parte2_firmware/README.md`.

## P12b. Latencia micrófono → parlante

Teoría en Monitor a 32 kHz: DMA de entrada ≈ 1 bloque (256 muestras, 8 ms) + procesamiento de 1 bloque (8 ms) + DMA
de salida hasta 6 bloques (48 ms) ≈ 64 ms, más el retardo de grupo del INMP441. El comando `eco` emite un pulso de
2 kHz y mide el tiempo hasta detectarlo en el micrófono (incluye el trayecto acústico, d/343 m/s). Para bajar la
latencia se puede reducir `dma_desc_num` de salida a 2 o 3. Realimentación: con el micrófono cerca del parlante, la
ganancia del lazo supera 1 en alguna frecuencia y aparece el pitido; se mitiga separando y orientando, con el
pasa-alto o notch, bajando la ganancia en la banda que pita o con un supresor de realimentación.

## P13. Wavelet

- `dwt.c`: Haar y db2 por lifting (Daubechies-Sweldens) y db2 por convolución; `bench` mide ciclos por trama de
  1024 con J = 5 y el error de reconstrucción.
- `wavelet_rt.c`: tramas de 1024 con salto 512 y ventana raíz de Hann en análisis y síntesis (w²[n] + w²[n + 512] = 1):
  sin umbral, la salida es la entrada retrasada 1024 muestras (error máximo 3·10⁻⁷ en la prueba en PC). Se eligió
  solapamiento y suma frente a extensión simétrica porque la DWT periódica con trama rectangular pone discontinuidades
  en los bordes, y el umbral las convierte en clics cada 64 ms; la ventana las suaviza.
- Bandas a 16 kHz: a5 0–250 Hz, d5 250–500, d4 500–1000, d3 1–2 kHz, d2 2–4 kHz, d1 4–8 kHz. El EQ tiene sus
  centros en 200 Hz (≈ a5/d5), 1 kHz (borde d4/d3) y 8 kHz (= fs/2 a 16 kHz, de ahí la decisión pendiente del ítem 4).
- Umbral universal λ = σ̂ √(2 ln N), σ̂ = MAD(d1)/0.6745 (mediana por selección rápida, sin ordenar), solo sobre los
  detalles. En la PC el umbral suave bajó la SNR de 15.7 a 11.6 dB y el duro a 15.1 dB en una señal tonal con ruido:
  lo mismo que en MATLAB (P13d), el umbral universal es conservador y el suave encoge también los coeficientes útiles.
