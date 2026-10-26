# Notas de Manuel para Braulio: Problemas 6, 10 y 13 (parte de MATLAB)

Los números definitivos salen de `datos/resultados/P6.txt`, `P10.txt`, `P13.txt` y de los `.csv` que imprime MATLAB.
Lo que necesita el ESP32 (ciclos por muestra, latencia de la microSD, grabación real) se completa cuando llegue el hardware.

## Problema 6 (`parte1_mp3/analisis/p6_evaluacion.m`)

- **(a) y (b):** las tres señales a 64, 96, 128 y 192 kbit/s. Se reporta:
  - tamaño, compresión respecto del PCM de 16 bits (441 000 bytes por señal) y tasa efectiva;
  - SNR global y SNR segmentada (tramos de 20 ms, sin los silencios, cada tramo limitado a [−10, 35] dB);
  - NMR media. Tabla completa en `P6_tasa_distorsion.csv`, figura `figP6_metricas`.
- **NMR:** se mide fuera del codificador, para poder aplicarla igual a LAME. Original y decodificado pasan por el
  mismo banco polifásico + MDCT + mariposas, con el tipo de bloque (largo/corto) que decide el modelo psicoacústico II
  sobre el original. El umbral sale del mismo modelo, pero sin bajar del umbral absoluto de audición (Terhardt,
  tomando un seno de plena escala = 96 dB SPL) ni del ruido de cuantificación de 16 bits.
  Por gránulo: NMR = media sobre las bandas de (energía del error / xmin). Se reporta 10·log10 de la media y la
  mediana por gránulo. NMR < 0 dB significa que el ruido quedó bajo la máscara.
  - Tres detalles que hubo que corregir y conviene contar en la metodología:
    - Sin las mariposas, el alias entre subbandas lleva ruido de las bandas fuertes a las débiles y la NMR sale falsamente alta.
    - Sin usar bloques cortos en los ataques, la medida mezcla el ruido del ataque con el umbral de antes del ataque.
    - Sin umbral absoluto, las bandas sin señal tienen xmin ≈ 0 y una sola banda domina la media. Además, el paso-bajo de
      LAME sobre 16-20 kHz salía como ruido audible (el modelo II de la referencia casi no tiene umbral absoluto).
  - Valores esperados (Python, 128 kbit/s): música −13.7 dB (mediana −23.7) y tono −5.6 dB. LAME: música −1.3 dB
    (mediana −19.9) y tono −6.0 dB.
  - En los transitorios, la media queda dominada por unos pocos gránulos alrededor de cada golpe (pre-eco); usar la mediana.
  - **Sesgo importante para la discusión:** esta NMR usa el mismo modelo psicoacústico II que usa el códec propio para
    asignar bits. El códec propio optimiza justamente esta métrica, y LAME usa otro modelo (más afinado). Por eso el códec
    propio "gana" en NMR aunque LAME probablemente suene igual o mejor: lo decide la prueba de escucha (MUSHRA).
- **Por qué la SNR predice mal la calidad:** el codificador no minimiza el error cuadrático, sino que lo acomoda bajo
  la máscara. En el ruido o en los golpes, la SNR puede ser baja (se permite mucho ruido porque el ruido enmascara ruido)
  y la NMR seguir negativa. Las señales tonales necesitan SNR alta. Comparar las tres señales a una misma tasa en `figP6_metricas`.
- **(c)** Espectrogramas en `figP6_espectrogramas` (música a 64 kbit/s) y `figP6_preeco` (error alrededor de un golpe):
  - **Ancho de banda:** la frecuencia más alta donde la DEP de la salida está a menos de 10 dB de la de la entrada.
    - El códec propio no tiene paso-bajo: el modelo II de la referencia casi no tiene umbral absoluto y manda codificar
      hasta el ruido de fondo de −60 dB del tono.
    - LAME sí filtra (16-20 kHz según la tasa) para gastar esos bits en la banda audible.
    - A baja tasa, el lazo interno sube global_gain y las bandas altas se cuantifican a cero (bloque: cuantificación y lazos).
  - **Birdies:** bandas altas que aparecen y desaparecen de un gránulo al siguiente; el script las cuenta por segundo.
    Vienen del mismo mecanismo, cuando una banda queda justo en el límite de cuantificarse a cero.
  - **Pre-eco:** el ruido antes del ataque (bloque: MDCT y conmutación de ventanas, ver P3f).
- **(d) MUSHRA:**
  1. `p6d_mushra_preparar` crea los estímulos: referencia, referencia oculta, ancla de 3.5 kHz, el códec propio a las cuatro
     tasas y LAME a 128 kbit/s.
  2. Cada oyente corre `p6d_mushra('Nombre')` con audífonos: es una ventana con botones y deslizadores de 0 a 100.
  3. `p6d_mushra_resultados` calcula la media y el intervalo de confianza del 95 %. Descarta al oyente que puntúa la
     referencia oculta por debajo de 90 en más del 15 % de las señales.
  4. Hacen falta 5 oyentes. PEAQ no se implementa (es optativo).
- **(e) LAME:** con ffmpeg (`libmp3lame`), solo como comparación, como permite la guía. La salida de LAME por ffmpeg viene
  con ganancia 0.95 (−0.45 dB). Sin compensarla, la SNR del tono sale 26 dB en vez de ~62; el script la compensa (medida
  entre 200 Hz y 4 kHz) e imprime su valor.
  - En los transitorios LAME da SNR de ~5 dB: los golpes tienen casi toda la energía sobre 15 kHz (ruido derivado) y LAME
    la quita con su paso-bajo. Ejemplo perfecto de por qué la SNR no sirve: esa energía es casi inaudible. LAME suele tener menos SNR que el códec propio y aun así suena mejor: conforma el ruido con más agresividad.
  Para la discusión: LAME aplica
  un paso-bajo según la tasa, usa un modelo psicoacústico propio más afinado y un lazo de ruido distinto; en CBR también
  usa la reserva de bits.
- **(f) Perfilador:** milisegundos por gránulo de cada bloque del codificador y del decodificador, y factor de tiempo real
  (`figP6_perfil`). Los lazos (outer_loop, inner_loop, contar_bits) y el modelo psicoacústico deben dominar el
  codificador. Medido: el codificador va a 0.42× tiempo real (12 s para 5 s de audio); el decodificador, a 1.31× (3.8 s).
  El decodificador no tiene los lazos ni el modelo y, aun en MATLAB interpretado, ya es más rápido que el tiempo real.
  En C de punto fijo (Helix) en el ESP32 sobra margen (P11).

## Problema 10 (`parte2_firmware/matlab/p10_adpcm.m`)

- **Implementación:**
  - Referencia en MATLAB: `ima_adpcm_cod.m`, `ima_adpcm_dec.m`, `wav_ima_escribir.m`, `wav_ima_leer.m`.
  - Versión en C para el ESP32: `parte2_firmware/main/ima_adpcm.c`, sin bibliotecas.
  - Las dos dan exactamente los mismos bytes. El WAV que escriben lo decodifica ffmpeg (`adpcm_ima_wav`) igual, muestra por muestra.
  - La reconstrucción usa la ecuación (11) exacta, ((2·|c| + 1)·Δ) >> 3, que es la misma de ffmpeg. La versión original
    de IMA suma Δ>>3 + Δ + Δ>>1 + Δ>>2 por separado y difiere en 1 o 2 unidades.
- **(b)** Con d[n] = x[n] − a·x[n−1]: σd² = σx²(1 − 2aρ1 + a²).
  - Mínimo en a = ρ1: Gp = 1/(1 − ρ1²).
  - Con a = 1: σd² = 2σx²(1 − ρ1), así que Gp = 1/(2(1 − ρ1)). Hay ganancia (Gp > 1) solo si ρ1 > 0.5.
  - El script estima ρ1 de la música, de la voz `mtlb` y del coro `handel` que trae MATLAB (provisionales), y de toda
    grabación en `datos/grabaciones/`.
  - Ojo: ρ1 depende de fs. Las señales de 7-8 kHz tienen otra ρ1 que a 32 kHz; las definitivas son las grabaciones del ESP32.
  - El paso adaptativo hace de cuantificador que sigue la envolvente: crece ×1.2 a ×2.1 con códigos grandes y baja ×0.9 con
    códigos pequeños, para que la señal de error use los 4 bits. Relación con Lloyd-Max: Lloyd-Max optimiza los umbrales
    para una distribución fija; aquí los umbrales son fijos en múltiplos del paso y lo que se adapta es la escala.
  - Resultados de MATLAB: ρ1 = 0.9925 en la música a 32 kHz (Gp con a = 1 de 18.3 dB, igual al óptimo), 0.81 en la voz
    `mtlb` (7.4 kHz, Gp 4.2 dB) y 0.76 en `handel` (8.2 kHz, Gp 3.1 dB). A mayor fs, muestras vecinas más parecidas y más
    ganancia; por eso a 32 kHz el predictor fijo de IMA es casi óptimo.
- **(c)** 505 muestras por bloque (1 en la cabecera + 2·252). Razón exacta de datos: 1010/256 = **3.945:1**.
  Con cabeceras WAV, 5 s a 32 kHz: 320 044 contra 81 212 bytes, es decir 3.941:1. Tasa a 32 kHz: 129.8 kbit/s.
- **(d)** Música (MATLAB): ADPCM a 32 kHz da SNR **36.7 dB** (39.7 dB en 20 Hz-7 kHz) a 129.8 kbit/s, contra 37.4 dB
  (40.4 dB en banda) del MP3 propio a 128 kbit/s. ADPCM a 16 kHz: 27 dB a 64.9 kbit/s; a 8 kHz: 17 dB a 32.4 kbit/s.
  - Casi igual en SNR, pero con diferencias de fondo: ADPCM es codificación de forma de onda (el ruido sigue a la señal en
    todo el espectro). El MP3 es perceptual: pone el ruido bajo la máscara y gana mucho más en calidad percibida a igual tasa,
    o iguala la calidad a mucho menos tasa.
  - El script también compara en la banda común de 20 Hz a 7 kHz y calcula ADPCM a 16 kHz.
  - Los ciclos por muestra del ESP32 quedan pendientes.
- **(e)** 5 s a 32 kHz: 320 000 B en int16, 640 000 B en float32 y 81 152 B en ADPCM (317 bloques). En el WROOM sin PSRAM,
  solo ADPCM cabe con holgura en la SRAM interna; se confirma con el comando `info`.

## Problema 13 (`parte2_firmware/matlab/p13_wavelet.m`)

- **(a)** Figura `figP13_plano_tf`, zona de 0 a 2 kHz y 0 a 26 ms:
  - Banco polifásico: 32 bandas iguales de 689 Hz, cada 0.73 ms.
  - MDCT: rectángulos iguales de 38 Hz × 13 ms (bloque largo) o 115 Hz × 4.35 ms (bloque corto).
  - DWT: rectángulos de distinta forma, finos en tiempo arriba y finos en frecuencia abajo (octavas).
- **(b)** Lifting de Haar y de db2 (factorización de Daubechies-Sweldens), J = 5, N = 1024, extensión periódica:
  - Reconstrucción perfecta con error ~1e-16 en MATLAB y ~2e-7 en float32 en C.
  - Conserva la energía (ortonormal).
  - Coincide con la convolución con h = [1+√3, 3+√3, 3−√3, 1−√3]/(4√2).
  - Multiplicaciones por muestra de entrada con J = 5:

    | | Lifting | Convolución |
    | --- | --- | --- |
    | Haar | 2.9 | 3.9 |
    | db2 | 4.8 | 7.8 |

  - La versión en C está en `parte2_firmware/main/dwt.c`; los ciclos en el ESP32 quedan pendientes.
- **(c)** A 16 kHz: d1 4-8 kHz, d2 2-4 kHz, d3 1-2 kHz, d4 0.5-1 kHz, d5 250-500 Hz, a5 0-250 Hz.
  - Relación con el ecualizador: el low-shelf de 200 Hz cae en a5 y el borde con d5; el peaking de 1 kHz está en el borde d4/d3.
  - El agudo de 8 kHz coincide con Nyquist, ver P9(b).
  - Energía por nivel de la música en `figP13_energia_niveles`. El tiempo real en el ESP32 queda pendiente.
- **(d) Umbralado:** voz `mtlb` a 16 kHz con ruido blanco a 10 dB de SNR (provisional, hasta tener grabaciones),
  λ = σ√(2 ln N) con σ = MAD(d1)/0.6745. Resultados de MATLAB:

  | Método | SNR |
  | --- | --- |
  | Entrada | 10.0 dB |
  | Umbral suave, tramas independientes | 7.2 dB |
  | Umbral suave, tramas solapadas 50 % | 9.4 dB |
  | Umbral duro, solapadas (agregado) | (ver P13.txt) |
  | Pasa-bajo 4 kHz | 12.7 dB |

  - **Bordes:** las tramas independientes con extensión periódica crean una discontinuidad en cada borde. Las solapadas
    con ventana raíz de Hann (las ventanas al cuadrado suman 1) la eliminan: +2.2 dB.
  - **Por qué el umbral suave universal empeora la SNR:** λ es el máximo esperado del ruido en N coeficientes. Elimina el
    ruido con alta probabilidad, pero encoge en λ todos los coeficientes de la voz, y ese sesgo cuesta más que el ruido
    quitado. Es un umbral pensado para suavidad visual, no para mínimo error cuadrático. El umbral duro (mismo λ) no
    encoge los coeficientes grandes; en Python, con la música, da +2.4 dB frente a ~0 dB del suave.
  - **Por qué gana el pasa-bajo:** `mtlb` viene de 7.4 kHz, así que la voz no tiene nada sobre 3.7 kHz, y el pasa-bajo
    quita la mitad del ruido sin tocar la señal. Con una grabación de banda completa del INMP441 la comparación cambia:
    repetir con las grabaciones de Erick.
- **(e) Compresor:** DWT db2, cuantificación uniforme (round, con zona muerta natural en 0), y código de Golomb exponencial
  de orden 0 para las corridas de ceros y para |q| − 1, más un bit de signo. El flujo se codifica y decodifica de verdad
  para un paso, como verificación. Música a 16 kHz (Python):

  | Paso | kbit/s | SNR |
  | --- | --- | --- |
  | 0.002 | 120.5 | 47.8 dB |
  | 0.008 | 73.4 | 35.8 dB |
  | 0.032 | 38.2 | 25.1 dB |
  | 0.128 | 16.3 | 15.9 dB |

## Discusión integradora (`comparacion_tasa_distorsion.m`)

Figura `figComparacion_tasa_distorsion`: SNR en 20 Hz-7 kHz contra kbit/s para el MP3 propio, LAME, ADPCM (32 y 16 kHz)
y el compresor wavelet. Protocolo del punto 11 de `DECISIONES.md`.

Resultado: el compresor wavelet queda arriba, LAME en medio y el MP3 propio con ADPCM abajo. Ojo al leerla: el
wavelet trabaja a 16 kHz y solo gasta bits en 0-8 kHz, mientras los MP3 codifican hasta 16-22 kHz. En la banda común
de 20 Hz a 7 kHz, eso le da ventaja. Y LAME supera al propio en esta SNR de banda baja porque recorta lo que está sobre
16-20 kHz y gasta esos bits en la banda audible.

Hay que decir explícitamente que la SNR favorece a los códecs de forma de onda; para el MP3, la métrica que corresponde
es la NMR y la prueba de escucha.

La tabla de costo computacional (ciclos por muestra en el ESP32) se completa con `bench` cuando haya hardware.
