# Hoja de resumen para la sustentación (Manuel: código MATLAB, firmware y perfboard)

Qué hace cada bloque, la decisión clave y los números para defenderlo. Los números salen de `datos/resultados/` y `datos/mediciones/`.

## Parte I: códec MP3 en MATLAB (`parte1_mp3/`)

`main_parte1.m` regenera todo desde cualquier carpeta. Las tablas de la norma están transcritas en `tablas/` y se verifican con `validar_tablas.m`.

| Problema | Qué hace | Decisión clave | Números |
| --- | --- | --- | --- |
| P1 Banco polifásico | 32 subbandas con la ventana C[i] de 512 coeficientes (análisis) y D[i] (síntesis) | Forma polifásica: se calcula solo la salida diezmada | 80 multiplicaciones/muestra (16384 directo, 512 diezmado). Reconstrucción: retardo de 481 muestras, SNR de 84.7 dB. Rechazo de −95.5 dB, cruce de subbandas a −3.01 dB |
| P2 Modelo psicoacústico 2 | FFT de 1024 y 256, predictibilidad c, particiones, dispersión, umbral y xmin | c → 0 en un tono y c alto en ruido | c del tono de 1 kHz: 7.6·10⁻⁵. Ruido blanco: c medio de 0.73 |
| P3 MDCT híbrida | MDCT larga (18) y corta (3×6) sobre cada subbanda, inversión de signo y mariposas | Bloques cortos solo en ataques (pre-eco) | Error de TDAC de 7·10⁻¹⁵. Alias vecino −6.3 → −29.4 dB con mariposas. Resolución de 38.3 Hz / 13.1 ms (larga) y 114.8 Hz / 4.35 ms (corta). Cadena completa: 84.4 dB |
| P3f Pre-eco | Conmutación adaptativa de ventanas | — | 4.8 dB menos error entre 10 y 3 ms antes del ataque |
| P4 Cuantificación | Potencia 3/4 con redondeo −0.0946, lazo interno (tasa) y externo (distorsión), Huffman y scfsi | Búsqueda binaria en el lazo interno | 8 iteraciones (binaria) frente a 137 (lineal). Ahorro de scfsi: 975 bits. La constante 0.4054 queda a 0.2 % del MSE mínimo |
| P5 Flujo de bits | Cabecera, información lateral, reserva de bits y relleno | Decodificador propio para validar | 417.96 bytes/trama a 128 kbit/s. Decodificador propio = reconstrucción local (diferencia 0). SNR: 37.41 dB (audioread) y 37.41 dB (propio). Con BER de 10⁻⁵ y 10⁻⁴: 31.8 y 18.2 dB |
| P6 Evaluación | SNR, SNR segmentada, NMR, LAME y MUSHRA | — | Música a 128 kbit/s: SNR de 37.4 dB, NMR media de −13.6 dB (LAME: −1.3 dB). Compresión de 5.5:1. Factor de tiempo real (duración / tiempo de cálculo, en la laptop de Manuel): 0.42 el codificador y 1.78 el decodificador |

## Parte II: firmware del ESP32 (`parte2_firmware/`)

**Arquitectura:**
- **Núcleo 0:** I²S RX (prioridad 6), microSD (4), interfaz y pulsadores (3) y potenciómetros (2).
- **Núcleo 1:** DSP (5).
- **Bloque:** 256 muestras float32. Por colas pasan los bloques del micrófono; por memorias circulares, la grabación (32 kB) y la reproducción (16 kB).
- **Cadena de audio:** [wavelet] → filtro → EQ de 3 bandas → volumen → limitador → I²S1.

| Problema | Qué hace | Decisión clave | Números |
| --- | --- | --- | --- |
| P7 INMP441 | I²S0 maestro, 24 bits en 32, paso-alto de 20 Hz | fs = 32 kHz: banda útil 0.423·32 = 13.5 kHz, suficiente para voz y el high-shelf de 8 kHz | P7c/d con datos de Erick: `p7c_respuesta.m`, `p7d_ruido.m` |
| P8 Filtros | Biquad y FIR en MATLAB y en esp-dsp | Predistorsión en la bilineal y forma DF-IIT o SOS | Corte de 4000 Hz con predistorsión (3391 sin ella). En el ESP32: biquad de 17 contra 44 ciclos/muestra (2.6×), FIR de 290 contra 1422 (4.9×). Error frente a MATLAB: 0.014 dB (biquad) y −140 dB (FIR) |
| P9 Ecualizador | Low-shelf de 200 Hz, peaking de 1 kHz y high-shelf de 8 kHz (±12 dB, Q = 0.707) con doble banco | Margen: preatenuación de −12 dB y limitador. Agudos desplazados a 0.4 fs cuando fs = 16 kHz | Con las tres bandas en +12 dB, sin margen recorta el 11 %. ADC: el polinomio de grado 3 (19 mV en el ajuste) falló en la validación con 15 puntos nuevos (137 mV contra 47 mV de fábrica); el firmware usa la de fábrica |
| P10 WAV e IMA ADPCM | Grabación en microSD, ADPCM en C y MATLAB (igual bit a bit) | Bloques de 256 bytes (505 muestras) | Compresión de 3.94:1 (129.8 kbit/s a 32 kHz). 5 s en RAM: 320 kB (int16), 640 kB (float) y 81 kB (ADPCM). Escritura en SD: media de 8.73 ms y máximo de 43.5 ms, con buffer de 512 ms (12× de margen) |
| P11 Reproductor | Helix MP3, WAV y ADPCM con EQ, y cambio de fs sin clic | Reloj APLL en I²S1: el PLL de 160 MHz con divisor fraccional daba jitter (raspado de 4 a 8 kHz) | Decodificación por trama de 26.12 ms: 2.43 ms en mono (≈10 % de un núcleo) y 5.4 ms en estéreo (máx. 6.2 ms, 21 %); 0 subdesbordes en canciones completas a 128 y 320 kbit/s. P11e: `p11e_dac.m` (SNR teórica de 92 dB con el MAX y 49.9 dB con el DAC de 8 bits) |
| P12 Integración | Máquina de estados, OLED, 3 pulsadores, comandos y prueba de 30 min | SEL en GPIO16: el DevKit de 30 pines no saca el GPIO0 | Latencia: 51.5 ms con eco (4 mediciones, σ = 0.09 ms); 50.9 ms sin el aire (teoría: 48 a 64 ms). Prueba de 30 min: 24 ciclos, 0 fallos, 0 reinicios. Sin PSRAM, el presupuesto de memoria cierra con ADPCM en RAM |
| P13 Wavelets | DWT de Haar y db2 por lifting y convolución, umbral de Donoho-Johnstone y compresor | Lifting: menos multiplicaciones | db2: 4.84 multiplicaciones/muestra (lifting) contra 7.75 (convolución). Bandas d1 a d5 a 16 kHz: 4000, 2000, 1000, 500 y 250 Hz. Compresor: 54 kbit/s con 30.3 dB de SNR |

**Comparación final** (`comparacion_tasa_distorsion.m`): con la misma música, ADPCM a 32 kHz da 36.7 dB a 130 kbit/s y MP3 a 128 kbit/s da 37.4 dB. El MP3 ocupa la misma tasa con 44.1 kHz y toda la banda; ADPCM es mucho más barato de calcular.

## Hardware (`hardware/`)

- **Montaje:** perfboard de 12 × 18 cm, ESP32 y MAX98357A en tiras hembra; el resto de módulos por cable a puntos de soldadura. Bus de tierra en la fila 37. El generador `perfboard.py` verifica 53 uniones.
- **Alimentación:** 5 V por el jack DC-022B (centro +) a TB1. El MAX se alimenta directo desde TB1, con C1 de 470 µF y C2 de 100 nF, por sus picos de ~1 A.
- **Limitación conocida:** clics esporádicos por acople entre la salida clase D y las líneas I²S. Se reducen trenzando los cables del parlante. Los contadores de subdesbordes y recortes no suben, así que no es un problema de tiempo real.

## Preguntas probables

- **¿Por qué 32 kHz y no 44.1 kHz?** El INMP441 es útil hasta 0.423 fs, la voz no necesita más y se ahorra memoria y CPU. El MP3 se reproduce a 44.1 kHz cambiando el reloj del I²S sin reiniciar.
- **¿Por qué IIR y no FIR para el EQ?** Un biquad cuesta 17 ciclos/muestra, contra 290 del FIR de orden 64. Un FIR con la misma resolución a 200 Hz necesitaría muchos más coeficientes, y la fase no lineal no se oye en un ecualizador.
- **¿Cómo cambias la ganancia sin clics?** Se calcula el banco inactivo y se conmuta al inicio de un bloque copiando el estado.
- **¿Qué pasa si la SD tarda?** Hay 512 ms de buffer contra un peor caso de 43.5 ms.
