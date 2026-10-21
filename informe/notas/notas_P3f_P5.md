# Notas de Manuel para Braulio: Problemas 3(f), 4 y 5

Igual que en las notas de P1 a P3: los números salen de la verificación en Python con el mismo algoritmo.
Los definitivos son los de `datos/resultados/P3f.txt`, `P4.txt` y `P5.txt` que imprime MATLAB.
MATLAB usa otro generador aleatorio, así que en P4(a) y P5(d) los valores pueden moverse un poco.

**Cambio en la señal de prueba:** `transitorio.wav` ahora tiene silencio digital entre golpes (los golpes son los mismos).
Con el ruido de fondo anterior, el modelo II de la referencia gastaba todos los bits en ese ruido (su umbral absoluto es
casi nulo), la reserva nunca se llenaba y los incisos 3(f) y 4(f) no mostraban nada. Vale la pena decirlo en el informe.

## Problema 3(f): pre-eco a 64 kbit/s

- Conmutación adaptativa: 21 gránulos cortos de 384, con la secuencia inicio → corta → corta → parada en cada golpe.
- Energía del error en los 10 ms previos a cada ataque (suma de los 10 golpes): solo largos 0.067, adaptativo 0.061, es decir **0.4 dB**.
- Entre 10 y 3 ms antes del ataque: 0.030 contra 0.010, es decir **4.7 dB**.
- Interpretación: con bloques cortos, el ruido solo puede extenderse dentro de la ventana corta que contiene el ataque,
  unas 128 muestras (2.9 ms) antes. Esos 3 ms quedan cubiertos por el enmascaramiento temporal hacia atrás (pre-masking).
  Con bloques largos, el ruido se reparte en toda la ventana de 1152 muestras (≈ 13 ms antes del ataque), fuera de ese
  enmascaramiento. Como los 3 ms finales dominan la energía en ambos casos, la métrica de 10 ms casi no cambia.
  El perfil de la figura `figP3_preeco` lo muestra: a 5 ms antes del ataque, el error es unos 20 dB menor con conmutación.
- SNR global: 19.6 dB solo largos contra 20.6 dB adaptativo.

## Problema 4

**(a) Desplazamiento −0.0946.** Hay que sumar 0.4054 = 1 − 0.5^0.75 antes del floor. Así la decisión entre 0 y 1 cae en
|xr| = 0.5 (el punto medio en el dominio lineal) y no en 0.5^(4/3) = 0.397. Barrido con |xr| laplaciana (en pasos de cuantificación):

| Escala | Constante óptima | MSE con redondeo / mínimo | MSE con 0.4054 / mínimo |
| --- | --- | --- | --- |
| 0.5 | 0.42 | 1.098 | 1.002 |
| 1 | 0.44 | 1.044 | 1.016 |
| 2 | 0.46 | 1.016 | 1.041 |
| 5 | 0.48 | 1.004 | 1.069 |
| 20 | 0.49 | 1.000 | 1.094 |

La mayoría de las líneas cuantificadas valen 0, 1 o 2 (escala pequeña), y ahí la constante de la norma es casi óptima.
Para amplitudes grandes, el óptimo tiende a 0.5. La potencia 3/4 hace que el error absoluto crezca con la amplitud y el
relativo baje (cuantificador tipo compansor), igual que en el oído (figura `figP4_cuantificador`).

**(b) Búsqueda de global_gain:** la binaria usa siempre 8 iteraciones (log2 256), contra unas 137 de la lineal desde gg = 0
(promedio de 9 gránulos de la música, presupuesto 1600 bits). Dan el mismo gg en los 9.

**(c) Lazo externo:** el gránulo de ejemplo (el 101 de la música) tiene 6 bandas sobre xmin antes del lazo y 0 después, usando
scalefac_scale = 1 (figura `figP4_nmr`). Motivos de parada en la música a 128 kbit/s: 373 de 384 por "ninguna banda supera xmin",
10 por "factor de escala fuera de rango" y 1 por "todas las bandas amplificadas". En promedio 9 vueltas del lazo externo y
72 del interno por gránulo.

**(d) Huffman:** redundancia L̄ − H por tabla en la música a 128 kbit/s, en bits por símbolo (par o cuádrupla, sin signos ni linbits).
Archivo completo en `datos/resultados/P4_redundancia_huffman.csv`.

| Tabla | Símbolos | L̄ | H empírica | L̄ − H |
| --- | --- | --- | --- | --- |
| 3 | 25 891 | 2.49 | 2.44 | 0.05 |
| 2 | 4 712 | 2.33 | 2.29 | 0.04 |
| 8 | 4 003 | 2.98 | 2.88 | 0.10 |
| 13 | 1 564 | 3.89 | 3.59 | 0.30 |
| 21 | 3 759 | 3.93 | 3.39 | 0.54 |
| 29 | 9 656 | 5.03 | 3.70 | 1.33 |
| 30 | 5 365 | 4.50 | 1.85 | 2.65 |
| 32 (count1 A) | 1 717 | 2.71 | 2.63 | 0.08 |
| 33 (count1 B) | 4 125 | 4.00 | 3.99 | 0.01 |

Las tablas pequeñas (valores 0 a 3) están cerca de la entropía. Las de escape tienen mucha redundancia: fueron diseñadas
con estadísticas de entrenamiento y esta música sintética tiene armónicos muy fuertes, con valores grandes concentrados.
Con pocos símbolos, la H empírica sale sesgada hacia abajo, así que la redundancia de las tablas poco usadas es una cota superior.
La tabla B de count1 (4 bits fijos) se elige en el 74 % de los gránulos.

**(e) scfsi:** ahorra 975 bits de 608 956 (0.16 %) y se activa en el 73 % de las tramas. El ahorro es pequeño porque los
factores de escala ocupan poco frente a Huffman a 128 kbit/s.

**(f) Reserva de bits** (transitorios a 128 kbit/s, figura `figP4_reserva`): en el silencio, la reserva se llena hasta el
máximo de 4088 bits (511 bytes, límite de los 9 bits de main_data_begin). En cada golpe se vacía: los gránulos cortos
usan en promedio 3304 bits y los largos 290, con 1588 bits medios por gránulo. Como la reserva llena no puede crecer más,
los bits sobrantes del silencio se rellenan (406 287 bits de relleno en total). La tasa sigue constante porque cada trama
ocupa exactamente sus 417 o 418 bytes. Lo que cambia es dónde empiezan sus datos principales, que pueden estar en tramas anteriores.

## Problema 5

**(a)** 144·128000/44100 = 417.96 bytes por trama. Se escriben 417 bytes y se agrega un byte de relleno cuando el atraso
acumulado lo exige: el 95.9 % de las tramas lleva relleno. No lo llevan las tramas 25, 50, 74, 99, 123, … (una de cada 24.5).
Cabecera de la primera trama: `FF FB 92 C4`, que se lee así:
- sincronía 0xFFF, MPEG-1, Layer III, sin CRC;
- índice de tasa 9 (128 kbit/s), 44.1 kHz, con relleno;
- mono, original.

La información lateral mono ocupa 17 bytes, así que cada trama tiene 417 − 21 = 396 bytes de datos principales (397 con relleno).

**(c)** El decodificador propio y ffmpeg dan la misma salida: retardo de 1057 muestras y la misma SNR al 0.001 dB.

| Señal (128 kbit/s) | SNR ffmpeg | SNR decodificador propio |
| --- | --- | --- |
| tono | 61.98 dB | 61.99 dB |
| música | 37.41 dB | 37.41 dB |
| transitorios | 31.30 dB | 31.30 dB |

`ffmpeg -v error -i salida.mp3 -f null -` no imprime ningún mensaje en las tres señales. La diferencia entre el
decodificador y la reconstrucción local del codificador debe salir del orden de 1e-15 (mismos coeficientes recuantificados).

**(d) Errores de bit** (música, 128 kbit/s, solo en datos principales):

| BER | Bits invertidos | SNR (MATLAB) | Gránulos con código inválido |
| --- | --- | --- | --- |
| 0 | 0 | 37.4 dB | 0 |
| 1e-5 | 6 | 31.8 dB | 0 |
| 1e-4 | 61 | 18.2 dB | 0 |

(Con otra semilla aleatoria, en Python salió 34.2 y 19.2 dB: el resultado depende de qué bits caen.)

Efecto audible: chasquidos o ráfagas cortas, sin cortes. Un bit erróneo en un código de Huffman desincroniza la lectura hasta
el final de ese gránulo, porque los códigos son de longitud variable. El decodificador no se pierde más allá del gránulo,
porque part2_3_length viene en la información lateral, que no se tocó. En esta corrida ningún error produjo un código
inexistente: las tablas de Huffman son códigos completos (desigualdad de Kraft igual a 1, comprobado en `validar_tablas`), así que cualquier secuencia de bits se lee como algún código válido con valores
equivocados (por eso se oye como ruido y no como silencio). Si el código no existiera, el gránulo se silenciaría (`info.errores`). ffmpeg tampoco reporta nada: sin CRC no hay forma de detectar el error.

Por qué la reserva propaga los errores: los datos principales de un gránulo pueden empezar hasta 511 bytes antes, dentro de
tramas anteriores. Un bit dañado en la trama n afecta al gránulo que esté guardado ahí, que puede ser de la trama n + 1 o n + 2.
Además, el CRC opcional solo protege la cabecera y la información lateral, no los datos principales.
