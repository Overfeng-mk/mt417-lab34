# Notas de estudio de Braulio - lunes 19 y martes 20

Estas notas acompañan el marco teórico. Se basan en la guía y en cálculos elementales sobre el contrato; no son resultados de medición. Las derivaciones extensas se trabajarán en sus días asignados.

## 1. Qué significa “audio digital” en este proyecto

Una muestra es un número que representa la amplitud en un instante. La frecuencia de muestreo indica cuántas muestras se obtienen por segundo; el número de bits indica cuántos niveles de amplitud se representan.

Con PCM de 16 bits mono a 44.1 kHz, la tasa de datos sin cabeceras es:

    44100 muestras/s × 16 bits/muestra × 1 canal = 705600 bit/s.

Por eso un flujo MP3 de 128 kbit/s ocupa mucho menos que esos datos PCM. El cociente ideal es 705.6/128≈5.51, pero la relación de tamaños del archivo se mide incluyendo las convenciones de cabeceras, relleno y duración.

No confundir:

- frecuencia de muestreo: muestras/s;
- tasa de bits: bits/s;
- frecuencia de un tono: ciclos/s de ese componente;
- número de canales: mono o estéreo.

Pregunta para explicar en voz alta: ¿qué cambia al bajar la frecuencia de muestreo y qué cambia al bajar los bits por muestra?

Respuesta esperada: lo primero modifica la banda representable; lo segundo modifica la resolución de amplitud. Ninguna operación es equivalente por sí sola a implementar MP3.

## 2. Las diferentes unidades de procesamiento

| Unidad | Significado |
|---|---|
| Muestra PCM | Un valor de amplitud de un canal. |
| Bloque DSP del contrato | 256 valores float32 mono; ocupa 1024 bytes de datos. |
| Gránulo MP3 | 576 muestras PCM de entrada; 18 instantes por cada una de 32 subbandas. |
| Trama MP3 | Dos gránulos, 1152 muestras; a 44.1 kHz dura aproximadamente 26.122 ms. |
| Bloque IMA en WAV | 256 bytes codificados según la guía; en mono representa 505 muestras. |
| Trama wavelet | 1024 muestras para la DWT de cinco niveles. |

Los buffers adaptan unidades diferentes. Cuatro bloques de 256 muestras reúnen 1024; 1152/256=4.5, por lo que una trama MP3 no coincide con un número entero de esos bloques. Se requiere una memoria que conserve el excedente, no descartar o duplicar muestras.

Para el bloque DSP, T=256/fs: 8 ms a 32 kHz, 5.805 ms a 44.1 kHz y 16 ms a 16 kHz. El tamaño float32 sigue siendo 1024 bytes en los tres casos.

## 3. Qué hace cada etapa del MP3

El banco polifásico separa 32 regiones de frecuencia. La MDCT refina cada región en coeficientes que describen su contenido espectral. El modelo psicoacústico estima dónde se tolera más o menos error. La cuantificación aproxima los coeficientes usando enteros. Huffman representa esos enteros eficientemente. El formateador organiza los bits para que el decodificador pueda interpretarlos.

Pregunta: ¿Huffman es el bloque que degrada el sonido?

Respuesta: no. Huffman recupera exactamente los símbolos que recibió. La cuantificación ya cambió los coeficientes; existen además errores residuales del banco y de precisión que se evalúan por separado.

## 4. Cómo entender enmascaramiento y NMR

No todo error de igual energía resulta igual de audible. Su ubicación temporal y frecuencial respecto de la señal importa. El modelo estima un umbral de ruido admisible por banda.

Ejemplo numérico ilustrativo: si la energía de error es una décima parte del umbral de una banda, NMR=10 log10(0.1)=-10 dB. Si es diez veces el umbral, NMR=+10 dB. El signo permite interpretar si se superó el umbral estimado, no certificar que todo oyente escuchará o dejará de escuchar el error.

Antes de dividir o comparar, ambas cantidades deben tener las mismas unidades, escala y banda. Una amplitud de FFT en dBFS y una curva de audición en dB SPL no comparten automáticamente referencia.

## 5. Por qué MDCT necesita solapamiento

Cada transformada produce N coeficientes a partir de 2N muestras. Eso no significa que N números puedan recuperar por sí solos cualquier bloque arbitrario de 2N muestras. La reconstrucción utiliza la relación entre bloques que se solapan y la cancelación del alias temporal.

La condición de Princen-Bradley equilibra las ventanas en el solapamiento. En la demostración comprobaremos tanto los términos que reconstruyen la señal como los términos de alias que se cancelan.

Pregunta: ¿una ventana corta siempre es mejor?

Respuesta: mejora la localización temporal, pero reduce la resolución frecuencial. El cambio adaptativo responde al tipo de señal y debe conservar transiciones compatibles.

## 6. Cómo conectar H(z), la ecuación en diferencias y el EQ

En un biquad normalizado se guardan cinco coeficientes: b0, b1, b2, a1, a2. Al multiplicar la expresión H(z)=Y(z)/X(z) por su denominador se obtiene la ecuación de salida. Si el denominador se escribe con +a1 z^-1+a2 z^-2, la realimentación en la ecuación aparece con -a1 y -a2.

La biblioteca podría almacenar los negativos; por eso no basta copiar una fórmula sin revisar la convención.

La cascada multiplica respuestas complejas. En magnitud expresada en dB, el logaritmo convierte ese producto en suma. Esto no significa que poner +12 dB en una perilla produzca exactamente +12 dB en toda la salida: cada banda y la señal concreta importan. Además, 12 dB de ganancia lineal de amplitud corresponden a 10^(12/20)≈3.981; una señal cercana a plena escala puede saturar.

El parámetro A de las fórmulas del EQ es 10^(dBgain/40), no 10^(dBgain/20). Son cantidades distintas usadas en lugares distintos de la derivación.

## 7. Por qué ADPCM puede ser barato

Si las muestras sucesivas se parecen, la muestra anterior predice razonablemente la actual. Se codifica la diferencia y se adapta su escala. El estado reconstruido debe ser el mismo en codificador y decodificador.

No se presupone una ganancia para cualquier audio. En el modelo ideal con predictor fijo a=1, Gp=1/[2(1-rho1)]. Solo hay ganancia cuando rho1>0.5; un ruido poco correlacionado puede ser un mal candidato.

La cabecera de bloque consume espacio. Por ello el resultado con bloques de 256 bytes es cercano a 4:1, pero el cociente exacto por bloque mono es 1010/256, aproximadamente 3.945.

## 8. Qué agrega la DWT

La DWT genera aproximaciones y detalles sucesivos. Al profundizar niveles, la aproximación cubre frecuencias más bajas y los detalles describen distintas escalas. La representación conserva información cuando el banco y el tratamiento de bordes permiten reconstrucción.

Reducir ruido, transformar y comprimir son operaciones diferentes. La transformada organiza coeficientes. El umbralado modifica algunos y produce error. La cuantificación y el código entrópico determinan cuántos bits requiere el archivo.

Pregunta: ¿muchos coeficientes pequeños garantizan un buen compresor?

Respuesta: no. También deben contarse posiciones, cabeceras, parámetros y bits de los coeficientes conservados, y medirse el error de reconstrucción.

## 9. Qué debes poder explicar al terminar hoy

- La función de cada bloque y la entrada/salida que utiliza.
- La diferencia entre reconstrucción, cuantificación y codificación sin pérdidas.
- El papel del modelo psicoacústico y las ventanas.
- Cómo se conecta una transferencia con una ecuación implementable.
- La diferencia entre bloque DSP, trama MP3, bloque ADPCM y trama DWT.
- Por qué 32 kHz no permite analizar ruido hasta 20 kHz.
- Qué afirmaciones del informe ya son teoría y cuáles necesitan medidas reales.

Para mañana: P1(a), con un dibujo de índices de la FIFO, las sumas parciales y la relación entre el banco directo y la implementación polifásica.

