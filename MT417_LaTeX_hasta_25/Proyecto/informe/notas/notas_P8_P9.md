# Notas de Manuel para Braulio: Problemas 8 y 9

Los números salen de una verificación en Python con las mismas fórmulas. Los definitivos son los que imprime
`parte2_firmware/matlab/main_parte2.m` en `datos/resultados/P8.txt`, `P9.txt` y los `.csv`.
Los incisos 8(e), 9(d) medido y 9(e) necesitan el ESP32 (procedimiento en `parte2_firmware/README.md`).

## Problema 8

**(a)** Seis filtros a fs = 32 kHz (figura `figP8_filtros`; H(z), ecuación en diferencias y polos en `P8a_filtros.txt`):
- pasa-bajo Butterworth N = 4 a 4 kHz;
- pasa-alto Chebyshev I N = 4, 0.5 dB, 300 Hz;
- pasa-banda Butterworth 300-3400 Hz;
- notch de 60 Hz con Q = 10;
- peaking de 1 kHz, +6 dB, Q = 1;
- low-shelf de 200 Hz, +6 dB.

Los tres primeros se obtienen del prototipo analógico con Ω = 2fs·tan(πf/fs) y `bilinear`; el Butterworth propio
coincide con `butter()`. Los tres últimos usan las fórmulas de Bristow-Johnson, que son la bilineal con predistorsión en f0.

Predistorsión: la bilineal mapea Ω = 2fs·tan(ω/2), una compresión no lineal del eje de frecuencias. Sin predistorsión,
el Butterworth de 4 kHz a fs = 16 kHz queda con corte en 3391 Hz (= fs/π·atan(π·4000/fs)). Con predistorsión, en 4000 Hz exactos
(figura `figP8_predistorsion`).

**(b) Formas de realización.** Todas cuestan 5 multiplicaciones y 4 sumas por muestra. DF-I y DF-I transpuesta usan
4 memorias; DF-II y DF-II transpuesta, 2. Prueba con el low-shelf de 200 Hz y +12 dB a 44.1 kHz (polos en r = 0.986),
música a −12 dBFS, todo en float32 contra doble precisión:

| Forma | SNR de la salida | Pico del estado interno / pico de entrada |
| --- | --- | --- |
| DF-I | 92.9 dB | 1.9 |
| DF-II | 87.2 dB | 782 |
| DF-I transpuesta | 87.4 dB | 794 |
| DF-II transpuesta | 93.1 dB | 1.2 |

- En DF-II el nodo interno w = x/A(z) amplifica unas 780 veces: con polos cerca de z = 1, 1/A(1) es enorme. El redondeo
  ocurre sobre esa señal grande y se pierden unos 6 dB.
- La DF-II transpuesta es la mejor en punto flotante: tiene la memoria mínima y su estado no crece.
- En float32 la diferencia es de pocos dB (la mantisa de 24 bits da unos 140 dB de rango). En punto fijo, la DF-II se desbordaría.
- **Por qué SOS:** un Butterworth de orden 8 a 200 Hz en forma directa, con coeficientes float32, tiene un polo con |p| = 1.19:
  es inestable. En 4 secciones de segundo orden, |p| máximo = 0.9945. Los polos de un polinomio de orden alto son muy sensibles
  a sus coeficientes; en biquads, cada par de polos depende solo de dos coeficientes.
- **FPU del ESP32:** solo precisión simple (madd.s en hardware). La doble se emula por software, mucho más lenta.
  El firmware calcula los coeficientes en `double` solo al cambiar un parámetro y filtra en `float`.
- **esp-dsp:** `dsps_biquad_f32_ae32` (archivo `modules/iir/biquad/dsps_biquad_f32_ae32.S`) implementa la forma directa II:
  `d0 = x − a1·w0 − a2·w1; y = b0·d0 + b1·w0 + b2·w1`, con coef = {b0, b1, b2, a1, a2}. Convención de signos: el denominador
  es 1 + a1 z⁻¹ + a2 z⁻², igual que el vector `a` de MATLAB; la resta está en el código, no en los coeficientes (el ensamblador
  niega a1 y a2 una vez y usa madd.s).

**(c) Low-shelf 200 Hz** (+12 dB, Q = 0.707):

| fs | radio de polos | 1 − r | desviación float32 | desviación Q2.14 (comparación) |
| --- | --- | --- | --- | --- |
| 16 kHz | 0.9614 | 0.039 | 9e-5 dB | 0.05 dB |
| 44.1 kHz | 0.9858 | 0.014 | 2e-4 dB | 0.72 dB |
| 96 kHz | 0.9935 | 0.0065 | 1.6e-3 dB | 2.4 dB |
| 192 kHz | 0.9967 | 0.0033 | 1.3e-3 dB | 17 dB |

Al subir fs con f0 fijo, ω0 = 2πf0/fs → 0 y los polos se acercan a z = 1 (1 − r ≈ proporcional a f0/fs). Los coeficientes
tienden a a1 → −2 y a2 → 1, y la respuesta depende de diferencias pequeñas entre números cercanos a 2 y 1: la sensibilidad crece.
En float32 sigue siendo despreciable; con 16 bits ya no (columna de comparación). La desviación float32 no crece de forma
monótona porque depende de cómo caen los redondeos.

**(d)** FIR orden 64 (Hamming) contra biquad Butterworth, fc = 4 kHz, fs = 16 kHz (figura `figP8_fir_iir`):
- FIR: fase lineal, retardo de grupo constante de 32 muestras (2 ms), −59.7 dB a 6 kHz, 65 multiplicaciones por muestra.
- Biquad: retardo de grupo de 0.7 a 1.4 muestras (no constante, fase no lineal), solo −15.4 dB a 6 kHz, 5 multiplicaciones.

Coeficientes exportados a `parte2_firmware/main/coef_p8.h` en float32. El FIR de esp-dsp multiplica coeffs[0] por la
muestra más antigua, por eso el firmware lo carga invertido (da igual aquí porque h es simétrico).

**(e)** Pendiente de medir en el ESP32 con `bench` y `prueba`. Esperado: las versiones ae32 claramente más rápidas que las
ansi, porque usan el bucle de hardware (`loopnez`) y la multiplicación-acumulación `madd.s`; comparar con la tabla de
rendimiento de la documentación de esp-dsp. A 32 kHz y 240 MHz hay 7500 ciclos por muestra disponibles.

## Problema 9

**(a)** Cada sección es un biquad H_k(z); la cascada es el producto H = H_LS·H_PK·H_HS, porque los sistemas LTI en serie se
multiplican en z. En dB: 20 log|H1 H2 H3| = Σ 20 log|Hk|, exacto (el script lo verifica con error ~1e-14 dB).
Pero la ganancia en cada f0 no es la configurada (fs = 32 kHz, las tres en +12 dB, archivo `P9a_interaccion.csv`):

| Sección sola en +12 dB | en 200 Hz | en 1 kHz | en 8 kHz |
| --- | --- | --- | --- |
| low-shelf 200 Hz | 6.00 | 0.03 | 0.00 |
| peaking 1 kHz | 1.19 | 12.00 | 0.31 |
| high-shelf 8 kHz | 0.00 | 0.00 | 6.00 |
| las tres juntas | 7.19 | 12.03 | 6.31 |

- En un shelf, f0 es el punto medio de la transición, así que ahí da la mitad de la ganancia (6 dB).
- El peaking con Q = 0.707 es ancho: aporta 1.2 dB en 200 Hz.
- Implicación para el usuario: las perillas no son independientes. Subir medios también levanta un poco graves y agudos,
  y el máximo de graves solo se alcanza por debajo de ~100 Hz.
- Q = 0.707 ⇔ S = 1: con S = 1, α = sin(ω0)/2·√((A + 1/A)(1/S − 1) + 2) = sin(ω0)/2·√2 = sin(ω0)/(2·0.7071) (el script compara ambos valores).

**(b)**
- **Implementación:** IIR (3 biquads, 15 multiplicaciones por muestra). Un FIR con resolución de 200 Hz a 32 kHz necesitaría
  cientos de coeficientes.
- **Coeficientes y fs:** se recalculan con fs. Usar los de 44.1 kHz a 32 kHz corre todas las frecuencias por 32/44.1 (figura `figP9_fs`).
- **High-shelf de 8 kHz a fs = 16 kHz:** ω0 = π, sin(π) = 0 y α = 0. Los coeficientes quedan b = a = [1 2 1]: H(z) = 1, porque el
  doble cero y el doble polo en z = −1 se cancelan. El filtro no hace nada, y además tiene un polo doble sobre el círculo unidad.
- **Solución del grupo:** grabar a 32 kHz (contrato), donde 8 kHz = fs/4. Para el modo wavelet a 16 kHz falta acordar
  (ver `DECISIONES.md`): el firmware deja hoy la sección de agudos en 0 dB a esa fs, y con `EQ_AGUDOS_DESPLAZAR = 1`
  la baja a 0.4·fs = 6.4 kHz.

**(c) Margen:** el firmware calcula el máximo de |H| en 64 frecuencias logarítmicas cada vez que cambian las ganancias y
preatenúa ese valor (ganancia compensada). Además, deja un limitador suave (tanh desde 0.9) como seguridad.

| Ganancias (dB) | Preatenuación | Muestras recortadas sin margen | Con margen |
| --- | --- | --- | --- |
| +12 / 0 / 0 | −12.0 dB | 1.9 % | 0 % |
| 0 / 0 / +12 | −12.0 dB | 0.03 % | 0 % |
| +12 / +12 / +12 | −12.0 dB | 11.1 % | 0 % |

(Música normalizada a 0 dBFS.) Costo de la compensación: con refuerzo, el volumen general baja.

**(d)** Simulación con ruido blanco y Ĥ = Sxy/Sxx (`tfestimate`) de la implementación del firmware (DF-II en float32):
coincide con la teórica en las tres configuraciones (refuerzo de graves, recorte de medios, realce de agudos), figura
`figP9_respuesta`. Cuando existan `datos/mediciones/P9d_*.mat`, la misma figura agrega la curva medida en el ESP32.

**(e)** En el firmware (`main/potenciometros.c`):
- **Lectura:** ADC1 con atenuación de 12 dB, promedio de 16 lecturas y calibración de fábrica (eFuse, ajuste lineal).
- **Mapeo:** tramo de 150 a 3000 mV a ±12 dB; el ADC del ESP32 es poco lineal cerca de 0 y 3.3 V.
- **Filtrado:** paso-bajo de la lectura (τ ≈ 100 ms), zona muerta de ±0.75 dB en el centro e histéresis de 0.25 dB.
- **Sin clics:** cambios de máximo 1 dB cada 20 ms (interpolación de parámetros). Además, los coeficientes nuevos se escriben en
  el banco inactivo y el DSP conmuta el puntero al inicio de un bloque (`eq_bank_t bank[2]`, como el Código 2 de la guía).

La curva de no linealidad la mide Erick con el comando `adc` y un multímetro (instrucciones en `matlab/p9e_adc.m`).
