# Cómo funcionan el código y el firmware (para Erick y Braulio)

**Autor:** Manuel Ramos Rivera. **Para:** la sustentación del Hito 2.

La guía dice que *un integrante que no pueda explicar una sección entregada no recibe el puntaje de esa sección*. Este documento explica, sin entrar en detalles de programación, qué hace cada parte del código, por qué se hizo así y qué números la respaldan.

**Cómo leerlo:**
- Lean primero las secciones 1, 2.1 y 3.1 a 3.3: dan la idea general.
- Después, lo que le toque explicar a cada uno (sección 5).
- Los números salen de `datos/resultados/` y `datos/mediciones/`. Las decisiones de diseño están justificadas en `DECISIONES.md`.

---

## 1. Mapa del repositorio

| Carpeta | Qué hay | Quién la usa |
| --- | --- | --- |
| `parte1_mp3/codec/` | Bloques del codificador y decodificador MP3, un archivo por bloque | Manuel |
| `parte1_mp3/analisis/` | Un script por problema (P1 a P6) que genera figuras y números | Manuel, Braulio |
| `parte1_mp3/tablas/` | Tablas de la norma ISO/IEC 11172-3 transcritas (ventanas, bandas, Huffman) | — |
| `parte2_firmware/main/` | Firmware del ESP32 en C (ESP-IDF 5.5) | Manuel |
| `parte2_firmware/matlab/` | Diseño de filtros y análisis de las mediciones de la Parte II | Manuel, Erick |
| `parte2_firmware/herramientas/` | Funciones de MATLAB que hablan con el ESP32 por el puerto serie | Erick |
| `hardware/` | Esquemático, perfboard, soldadura, vista 3D | Erick |
| `datos/` | Señales de prueba, mediciones crudas y resultados | Todos |
| `informe/` | Figuras, notas por problema y apéndices | Braulio |

Dos scripts regeneran todo: `parte1_mp3/main_parte1.m` (Parte I) y `parte2_firmware/matlab/main_parte2.m` (Parte II). Ambos corren desde cualquier carpeta, como pide la guía.

---

## 2. Parte I: codificador MP3 (MPEG-1 Layer III, mono)

### 2.1 El recorrido de una señal

```mermaid
flowchart TD
    A[WAV 44.1 kHz] --> B[Banco polifásico<br/>32 subbandas · P1]
    A --> C[Modelo psicoacústico 2<br/>umbral y tipo de bloque · P2]
    B --> D[MDCT híbrida<br/>576 líneas · P3]
    C -->|ventana larga o corta| D
    C -->|energía admisible xmin| E[Cuantificación y lazos<br/>· P4]
    D --> E
    E --> F[Huffman y factores de escala<br/>· P4]
    F --> G[Trama: cabecera, info lateral,<br/>reserva de bits · P5]
    G --> H[archivo .mp3]
```

**Unidades de trabajo:**
- **Gránulo:** 576 muestras (13.06 ms a 44.1 kHz).
- **Trama:** 2 gránulos = 1152 muestras (26.12 ms). A 128 kbit/s, una trama ocupa en promedio 417.96 bytes.

**La idea central:** el oído no escucha todo. El modelo psicoacústico calcula, para cada banda de frecuencia, cuánto ruido se puede meter sin que se oiga. La cuantificación gasta bits solo donde hacen falta para mantener el ruido debajo de ese umbral.

### 2.2 Bloque por bloque

**P1. Banco de filtros polifásico** (`polyphase_analysis.m`, `polyphase_synthesis.m`)
- **Qué hace:** separa la señal en 32 bandas iguales de 689 Hz (22.05 kHz / 32) con un filtro prototipo de 512 coeficientes (ventana C[i] de la norma), modulado con cosenos.
- **Por qué polifásico:** calcula solo las muestras que se quedan después de diezmar por 32. Cuesta **80 multiplicaciones por muestra**, frente a 16 384 con 32 filtros directos y 512 filtrando y luego diezmando.
- **Resultados:**
  - el análisis seguido de la síntesis reconstruye la señal con **84.7 dB de SNR** y un retardo de 481 muestras;
  - el rechazo fuera de banda es de **−95.5 dB**;
  - las subbandas vecinas se cruzan a −3 dB.
- **No es reconstrucción perfecta** (es pseudo-QMF): el alias entre bandas vecinas se cancela solo en forma aproximada. Braulio lo demuestra en P1(c).

**P2. Modelo psicoacústico 2** (`psymodel2.m`, `calc_xmin.m`)
- **Qué hace:**
  1. Toma una FFT de 1024 puntos (y 3 de 256 para los ataques).
  2. Mide qué tan predecible es cada línea (c: 0 = tono puro, 1 = ruido).
  3. Agrupa por particiones de ~1/3 de Bark, aplica la función de dispersión y calcula el umbral de enmascaramiento.
- **Salidas:**
  - `xmin`: el ruido máximo permitido en cada una de las 21 bandas de factores de escala;
  - **entropía perceptual (PE)**: si PE ≥ 1800 hay un ataque y se pide ventana corta.
- **Resultados:** c = 7.6·10⁻⁵ en un tono de 1 kHz y c ≈ 0.73 en ruido blanco. Se comporta como dice la teoría.
- **Detalle de implementación:** el modelo entrega su decisión con un gránulo de retardo, porque para elegir la ventana de transición (inicio) hay que conocer el gránulo siguiente.

**P3. MDCT híbrida** (`hybrid_mdct.m`, `alias_reduction.m` y sus inversas)
- **Qué hace:** a cada subbanda le aplica una MDCT:
  - **larga:** ventana de 36 muestras → 18 líneas;
  - **corta:** 3 ventanas de 12 → 3 × 6 líneas.

  32 × 18 = 576 líneas por gránulo.
- **Reducción de aliasing:** 8 mariposas por frontera entre subbandas (coeficientes cs y ca de la norma) bajan el alias en la subbanda vecina de **−6.3 a −29.4 dB**.
- **Resolución:**
  - larga: 38.3 Hz y 13.1 ms;
  - corta: 114.8 Hz y 4.35 ms.

  Es el compromiso tiempo-frecuencia.
- **Inversión de signo:** antes de la MDCT, las muestras impares de las subbandas impares cambian de signo para corregir el espectro invertido por el diezmado. Sin eso, el tono aparece en la línea 12 en vez de la 4.
- **Comprobación:** TDAC (cancelación del alias en el tiempo con solapamiento y suma) da un error de 7·10⁻¹⁵. La cadena completa sin cuantificar da 84.4 dB.
- **P3f, pre-eco:** con la conmutación adaptativa, el error entre 10 y 3 ms antes de un ataque baja 4.8 dB.

**P4. Cuantificación y lazos** (`cuantificar.m`, `inner_loop.m`, `outer_loop.m`, `*huffman*.m`)
- **Cuantificador no uniforme:** `ix = nint((|xr| · 2^(−paso/4))^(3/4) − 0.0946)`.
  - La potencia 3/4 da pasos más finos a los valores pequeños.
  - El −0.0946 desplaza el umbral de redondeo hacia el óptimo de una distribución laplaciana: queda a 0.2 % del error mínimo.
- **Lazo interno (tasa):** busca el paso (`global_gain`) más fino cuyos bits de Huffman quepan en el presupuesto. Con búsqueda binaria tarda **8 iteraciones**, frente a 137 recorriendo uno por uno.
- **Lazo externo (distorsión):** si alguna banda tiene más ruido que `xmin`, la amplifica con su factor de escala y vuelve a llamar al lazo interno. Se detiene cuando:
  - ninguna banda supera xmin;
  - todas ya fueron amplificadas;
  - o un factor se sale del rango.
- **Huffman:** el espectro se divide en `big_values` (pares, 32 tablas posibles), `count1` (cuádruplas de 0 y 1) y ceros. Para cada región se elige la tabla que gasta menos bits.
- **scfsi:** si el segundo gránulo repite los factores de escala del primero, no se vuelven a enviar. Ahorro: 975 bits.

**P5. Formato de la trama** (`format_frame.m`, `escribir_factores.m`, `bits_parte2.m`)
- **Contenido de cada trama:**
  - cabecera de 32 bits (sincronía FFF, tasa, fs, relleno);
  - información lateral de 136 bits (mono);
  - datos principales.
- **Relleno:** a 128 kbit/s y 44.1 kHz, una trama debería ocupar 417.96 bytes. Como no puede ser fraccionaria, algunas llevan un byte extra (el 96 % de las tramas).
- **Reserva de bits:** un gránulo fácil deja bits sin usar que aprovecha uno difícil más adelante (`main_data_begin`).
- **Validación:**
  - el decodificador propio da exactamente lo mismo que la reconstrucción local del codificador (diferencia 0);
  - `audioread` de MATLAB decodifica el archivo con la misma SNR (37.41 dB);
  - ffmpeg lo decodifica sin errores.
- **Errores de bit:** con BER de 10⁻⁵ y 10⁻⁴ la SNR cae a 31.8 y 18.2 dB. Un bit malo en la información lateral daña la trama entera.

### 2.3 Decodificador (`mp3_decode.m`)

Hace lo mismo al revés: sincroniza, lee la información lateral y los factores de escala, decodifica Huffman, recuantifica (`|ix|^(4/3)`), reordena los bloques cortos, deshace las mariposas, aplica la IMDCT con solapamiento y suma, invierte la frecuencia y pasa por el banco de síntesis.

### 2.4 Evaluación (P6, `p6_evaluacion.m`)

| Tasa (kbit/s) | 64 | 96 | 128 | 192 |
| --- | --- | --- | --- | --- |
| Compresión (frente a PCM de 16 bits) | 11:1 | 7.3:1 | 5.5:1 | 3.7:1 |
| SNR, música (dB) | 25.5 | 32.3 | 37.4 | 50.9 |
| NMR media, música (dB) | −7.3 | −11.0 | −13.6 | −20.5 |
| NMR media, LAME (dB) | +3.6 | +0.8 | −1.3 | −8.0 |

- **NMR** (ruido / umbral de enmascaramiento): negativa significa que el ruido queda debajo de lo audible.
- **La SNR no predice la calidad:** dos archivos con la misma SNR pueden sonar distinto según dónde quede el ruido. Por eso se usa la NMR y la prueba MUSHRA.
- **LAME** (codificador maduro, solo como referencia) sale con peor NMR, pero esa NMR se calcula con nuestro propio modelo psicoacústico, que es el mismo que usa nuestro codificador. LAME reparte el ruido según su modelo y a tasas bajas corta los agudos. Por eso la comparación justa es la escucha: la prueba MUSHRA que hace Braulio.
- **Velocidad en MATLAB:** el codificador tarda unas 2.4 veces la duración del audio (factor de tiempo real 0.42: 11.9 s para 5 s) y el decodificador corre 1.8 veces más rápido que el tiempo real (factor 1.78). Varía un poco según la carga de la PC.
- **LAME en los transitorios** da SNR de 2 a 7 dB porque su paso-bajo (16.5 a 20 kHz) elimina gran parte de la energía de los golpes, que está en los agudos. No es un error de la medición: la SNR castiga quitar banda aunque casi no se oiga.

---

## 3. Parte II: sistema embebido con el ESP32

### 3.1 El hardware en una línea por pieza

| Pieza | Qué hace | Cómo se conecta |
| --- | --- | --- |
| ESP32 DevKit V1 (WROOM-32, sin PSRAM) | Dos núcleos de 240 MHz, 520 kB de RAM | Tiras hembra en la perfboard |
| INMP441 | Micrófono digital: entrega 24 bits por I²S | I²S0: SCK = 32, WS = 33, SD = 35 |
| MAX98357A | Amplificador clase D: recibe I²S y mueve el parlante | I²S1: BCLK = 27, LRC = 26, DIN = 13 |
| Módulo microSD | Guarda grabaciones y canciones (FAT32) | SPI: SCK = 18, MISO = 19, MOSI = 23, CS = 5 |
| 3 potenciómetros | Ganancias de graves, medios y agudos | ADC1: 34, 36, 39 |
| 3 pulsadores | MODO, ACCIÓN, SEL | 4, 14, 16 (pull-up interno, a GND) |
| OLED 0.96" | Muestra el modo y el estado | I²C: SDA = 21, SCL = 22 |
| PAM8403 + R1 | Escuchar el DAC interno de 8 bits (P11e) | GPIO25 → R1 de 1 kΩ → entrada L |

### 3.2 Arquitectura: tareas y núcleos

```mermaid
flowchart LR
    subgraph N0[Núcleo 0: entrada y salida]
        RX[i2s_rx · prioridad 6<br/>lee el micrófono]
        SD[sd_io · 4<br/>lee y escribe la microSD]
        UI[ui y botones · 3<br/>comandos y pulsadores]
        POT[pots · 2<br/>lee el ADC cada 20 ms]
        OLED[oled · 1<br/>dibuja cada 200 ms]
    end
    subgraph N1[Núcleo 1: procesamiento]
        DSP[dsp · 5<br/>decodifica, filtra, ecualiza]
    end
    RX -->|cola de 8 bloques| DSP
    SD -->|memoria circular 16 kB| DSP
    DSP -->|memoria circular 32 kB| SD
    POT -->|banco inactivo del EQ| DSP
    UI -->|pedidos en g_estado| DSP
    DSP -->|I²S1 DMA| AMP[MAX98357A]
```

- **Por qué dos núcleos:** el procesamiento de audio (núcleo 1) nunca espera a la microSD ni a la pantalla (núcleo 0). Una escritura lenta en la SD no corta el audio.
- **Prioridades:** la lectura del micrófono es la más alta, porque si se pierde un bloque no se recupera. La pantalla es la más baja.
- **Bloque de audio:** 256 muestras float32 en [−1, 1). A 32 kHz son 8 ms.

### 3.3 El viaje de un bloque (modo Monitorear)

1. El INMP441 manda muestras por I²S; el DMA las acumula en memoria sin usar la CPU.
2. `i2s_rx` toma 256 muestras de 24 bits, las pasa a float y les quita la componente continua con un paso-alto de 20 Hz. Luego las pone en la cola.
3. `dsp` (núcleo 1) saca el bloque y lo pasa por: [wavelet] → filtro elegido → ecualizador de 3 bandas → volumen → limitador.
4. Lo convierte a 16 bits y lo escribe en I²S1; el DMA lo manda al MAX98357A.

**Latencia medida del micrófono al parlante:** **50.9 ms** (51.5 ms con eco menos 0.6 ms de aire), frente a 48 a 64 ms teóricos (un bloque de entrada, la cola y 5 o 6 descriptores del DMA de salida).

### 3.4 Modos de operación (máquina de estados, P12a)

El pulsador MODO avanza en este orden: tono → monitor → grabar → reproducir → ram → wavelet → tono.

| Modo | De dónde sale el audio | A dónde va | Problema |
| --- | --- | --- | --- |
| Tono | Generador de seno (o silencio) | Parlante | P7, P8 |
| Monitorear | Micrófono a 32 kHz | Parlante, con filtro y EQ | P9, P12b |
| Grabar | Micrófono | microSD: WAV PCM o IMA ADPCM | P10 |
| Reproducir | microSD: MP3 (44.1 kHz), WAV, ADPCM | Parlante, con filtro y EQ | P11 |
| RAM | 5 s del micrófono guardados en ADPCM | Parlante en bucle, con EQ | P10e |
| Wavelet | Micrófono a 16 kHz | Parlante, con umbralado wavelet | P13 |

Los cambios de modo y de fs se hacen al inicio de un bloque, con una rampa de 10 ms para que no suene un clic (P11d).

### 3.5 Cada problema en el firmware

**P7. Micrófono** (`audio_io.c`)
- El INMP441 entrega 24 bits justificados a la izquierda en palabras de 32. Se desplazan 8 bits y se dividen entre 2²³ para obtener [−1, 1).
- **fs = 32 kHz:** el filtro de diezmado del INMP441 deja una banda útil de 0.423 · fs = 13.5 kHz. Alcanza para voz y para el high-shelf de 8 kHz.
- **Paso-alto de 20 Hz:** quita la componente continua sin tocar la voz.
- **Mediciones de Erick:** tonos de 100 Hz a 8 kHz (P7c, `p7c_respuesta.m`) y ruido en silencio a 48 kHz con ponderación A (P7d, `p7d_ruido.m`).

**P8. Filtros** (`dsp_cadena.c`, `matlab/p8_filtros.m`)
- **Diseño:** en MATLAB con la transformación bilineal y predistorsión de la frecuencia. Sin predistorsión, un pasa-bajo pedido a 4 kHz sale a 3391 Hz.
- **En el ESP32:** con esp-dsp. Las versiones optimizadas en ensamblador (ae32) contra las genéricas en C:
  - biquad: **17 contra 44 ciclos por muestra** (2.6×);
  - FIR de orden 64: **290 contra 1422** (4.9×).
- **Comprobación:** la respuesta medida en el ESP32 coincide con MATLAB dentro de 0.014 dB.
- **Forma de realización:** se usan biquads en cascada (SOS) y no un filtro de orden 8 directo, porque en float32 el directo tiene polos que se salen del círculo unitario (|p| = 1.19: inestable).

**P9. Ecualizador** (`dsp_cadena.c`, `potenciometros.c`)
- **Tres biquads en cascada:** low-shelf de 200 Hz, peaking de 1 kHz y high-shelf de 8 kHz, de ±12 dB con Q = 0.707 (fórmulas RBJ). En dB, las respuestas de las tres secciones se suman.
- **Sin clics:** hay dos juegos de coeficientes. La tarea de potenciómetros calcula los nuevos en el juego que no se usa, y el DSP cambia de juego al inicio de un bloque copiando el estado del filtro.
- **Margen (P9c):** con +12 dB, una señal a plena escala satura. Se preatenúa lo que sube el EQ (hasta −12 dB) y un limitador suave (tanh desde 0.9) evita el recorte. Sin margen, con las tres bandas en +12 dB recortaría el 11 % de las muestras.
- **Potenciómetros (P9e):** el ADC del ESP32 no es lineal cerca de 0 y 3.3 V (satura).
  - Se probó un polinomio de grado 3 (19 mV de error en sus 5 puntos), pero la validación con 15 puntos nuevos lo descartó: 137 mV contra **47 mV** de la calibración de fábrica. El firmware usa la de fábrica.
  - Con 16 lecturas promediadas, un filtro de 100 ms y una zona muerta en el centro, la ganancia no tiembla.
- **A 16 kHz** (modo wavelet), 8 kHz cae justo en Nyquist y el high-shelf degenera en H = 1. Por eso los agudos se mueven a 0.4 · fs = 6.4 kHz (`DECISIONES.md`, punto 4).

**P10. Grabación, WAV e IMA ADPCM** (`sd_io.c`, `grabador.c`, `ima_adpcm.c`)
- **Separación de tareas:** el DSP no escribe en la SD. Deja los datos en una memoria circular de 32 kB y la tarea `sd_io` los escribe cuando puede.
- **Latencia de escritura (P10a, 60 s):** media de **8.73 ms** y peor caso de **43.5 ms**. El buffer alcanza para 512 ms: casi 12 veces de margen.
- **IMA ADPCM:**
  - predice cada muestra con la anterior y guarda solo la diferencia en 4 bits, con un paso que se adapta;
  - **compresión de 3.94:1** (129.8 kbit/s a 32 kHz);
  - el código en C y el de MATLAB dan exactamente los mismos bits.
- **P10e, 5 s en RAM:** en int16 serían 320 kB y en float 640 kB; no caben sin PSRAM. En ADPCM son **81 kB**, que sí caben.

**P11. Reproductor** (`lector_audio.c`, `tarea_dsp.c`)
- **MP3:** decodificado con la biblioteca Helix (código abierto, punto fijo). Por trama de 26.12 ms tarda **2.43 ms en mono** (≈10 % de un núcleo) y **5.4 ms en estéreo** (≈21 %), porque decodifica los dos canales antes de mezclar. En canciones completas a 128 y 320 kbit/s: 0 subdesbordes.
- **Estéreo:** se mezcla a mono (L + R) / 2 (P11b).
- **Al cambiar de canción** (44.1 kHz) **a grabación** (32 kHz), el reloj del I²S se reconfigura sin reiniciar y con rampa (P11d).
- **Reloj APLL:** con el PLL normal de 160 MHz, el divisor del reloj I²S salía fraccional (19.53) y el jitter se oía como un raspado en tonos de 4 a 8 kHz. Con la APLL, el reloj es exacto y el raspado desapareció.
- **P11e, DAC de 8 bits:**
  - SNR teórica: 6.02 · 8 + 1.76 = **49.9 dB**;
  - MAX98357A con 16 bits a −6 dBFS: **92 dB**;
  - Erick mide la THD de los dos con el micrófono (`p11e_dac.m`).

**P12. Integración** (`interfaz.c`, `comandos.c`)
- **Máquina de estados:** la tarea de pulsadores y la de comandos solo escriben un *pedido* (por ejemplo, "cambia a modo grabar"). El DSP lo atiende al inicio del siguiente bloque. Así nunca se cambia nada a la mitad de un bloque.
- **Mediciones:**
  - latencia por eco (`eco`: emite un pulso y mide cuándo vuelve al micrófono): 51.5 ms;
  - carga de CPU por tarea (`carga`);
  - prueba de 30 min que alterna modos (`resistencia`).
- **Memoria (sin PSRAM):** 238 kB libres en Monitorear. La captura por MATLAB queda limitada a ~1.4 s.

**P13. Wavelets** (`dwt.c`, `wavelet_rt.c`, `matlab/p13_wavelet.m`)
- **Bloques:** tramas de 1024 muestras con 50 % de solapamiento y ventana raíz de Hann, de modo que sin umbral la salida es igual a la entrada retrasada.
- **Transformada:** DWT db2 de 5 niveles. A 16 kHz, los detalles d1 a d5 cubren 4–8, 2–4, 1–2, 0.5–1 y 0.25–0.5 kHz.
- **Lifting contra convolución:** db2 cuesta 4.84 multiplicaciones por muestra con lifting y 7.75 con convolución.
- **Quitar ruido (P13d):** umbral universal λ = σ√(2 ln N), con σ estimado de d1 (mediana / 0.6745). Umbral suave o duro.
- **Compresor (P13e):** umbral, cuantificación y codificación entrópica. Por ejemplo, 54 kbit/s con 30.3 dB de SNR.

### 3.6 Problemas que encontramos y cómo se resolvieron

Conviene contarlos en la sustentación: muestran que el sistema se probó de verdad.

| Síntoma | Causa | Solución |
| --- | --- | --- |
| Raspado en tonos de 4 a 8 kHz | Divisor fraccional del reloj I²S con el PLL de 160 MHz (jitter) | Reloj APLL para la salida |
| El FIR daba ceros | `dsps_fir_init_f32` borra N + 4 posiciones del buffer de estado | Buffer de N + 4 |
| Errores de CRC en la microSD | Cables largos a 20 MHz | Si falla, el firmware baja solo a 10 MHz |
| Subdesbordes al final de un MP3 | Espera al llegar al fin del archivo | Termina en cuanto el buffer queda vacío |
| Clics pequeños en la perfboard | Acople de la salida clase D a las líneas I²S | Trenzar y alejar los cables del parlante (comando `fuerza` para bajar los flancos) |

---

## 4. MATLAB de la Parte II (`parte2_firmware/matlab/`)

| Script | Problema | Qué produce |
| --- | --- | --- |
| `p7c_respuesta.m` | P7c | Respuesta medida contra la esperada (sensibilidad −26 dBFS a 94 dB SPL) |
| `p7d_ruido.m` | P7d | Ruido con ponderación A, SNR y ruido equivalente frente a la hoja de datos |
| `p8_filtros.m` | P8a-d | Diseño de filtros, predistorsión, formas de realización y precisión |
| `p8e_esp32.m` | P8e | Respuesta medida en el ESP32 y ciclos |
| `p9_ecualizador.m` | P9 | Respuesta del EQ, suma en dB y margen |
| `p9e_adc.m` | P9e | Calibración del ADC con el multímetro |
| `p10_adpcm.m` | P10 | Ganancia de predicción, ADPCM frente a MP3 y memoria |
| `p11e_dac.m` | P11e | THD y SNR del MAX98357A y del DAC interno |
| `p13_wavelet.m` | P13 | Bandas, costo, umbralado y compresor |
| `comparacion_tasa_distorsion.m` | Discusión | MP3, ADPCM y wavelet en una misma figura tasa-distorsión |

---

## 5. Quién explica qué y preguntas probables

**Erick** (hardware, P7 y mediciones):
- **¿Por qué el MAX98357A va directo desde la entrada de 5 V?** Toma picos de ~1 A; si pasaran por la ESP32, el voltaje caería y se reiniciaría. Por eso tiene C1 de 470 µF y C2 de 100 nF junto a su Vin.
- **¿Por qué el micrófono está lejos del parlante?** Para que no capte su propia salida (realimentación) ni la vibración.
- **¿Por qué SEL está en el GPIO16?** La placa de 30 pines no saca el GPIO0, y el GPIO16 queda libre porque no hay PSRAM.
- **¿Qué mide `eco`?** El tiempo que tarda un pulso en salir por el parlante y volver al micrófono: 51.5 ms (50.9 ms sin los 22 cm de aire).
- **¿Por qué el P7d se mide a 48 kHz?** La SNR del INMP441 se especifica de 20 Hz a 20 kHz, y a 32 kHz solo se ve hasta 13.5 kHz.

**Braulio** (teoría e informe):
- Cada demostración tiene su bloque de código. La tabla de la sección 2.2 dice en qué archivo está y qué número lo confirma. Por ejemplo, Princen-Bradley (P3a) se verifica con un error de TDAC de 7·10⁻¹⁵, y la condición (8) con 4·10⁻¹⁶.
- **¿Por qué 32 kHz para grabar y no 44.1 kHz?** Por el micrófono (13.5 kHz útiles), la voz y la memoria. El MP3 se reproduce a 44.1 kHz cambiando el reloj del I²S sin reiniciar.
- **¿Por qué IIR para el EQ?** Un biquad cuesta 17 ciclos por muestra. Un FIR con la misma resolución a 200 Hz necesitaría cientos de coeficientes, y la fase no lineal no se oye.

**Todos** deben poder explicar la sección 3.2 (tareas y núcleos) y la 3.3 (el viaje de un bloque). Es lo primero que se pregunta en un sistema de tiempo real.

---

## 6. Glosario

- **Bark:** escala de frecuencia del oído; una banda crítica mide 1 Bark.
- **Biquad:** filtro IIR de 2.º orden (2 polos y 2 ceros). Se encadenan para formar filtros mayores.
- **DMA:** hardware que mueve datos entre un periférico y la memoria sin usar la CPU.
- **dBFS:** decibeles respecto de la plena escala digital (0 dBFS = el máximo).
- **Gránulo y trama:** 576 y 1152 muestras en MP3.
- **I²S:** bus serie para audio digital: reloj de bit (BCLK), reloj de palabra (WS o LRC) y datos.
- **MDCT:** transformada coseno modificada; con 50 % de solapamiento cancela el alias en el tiempo (TDAC).
- **NMR:** relación ruido-máscara; negativa significa que el ruido de cuantificación no se oye.
- **PE:** entropía perceptual; mide cuánta información audible hay y decide la ventana corta.
- **Subdesborde:** el DMA de salida se queda sin datos y suena un silencio o un clic.
- **THD:** distorsión armónica total, la potencia de los armónicos respecto de la fundamental.
