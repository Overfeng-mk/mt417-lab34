# Notas de Manuel para Braulio: Problemas 1 a 3

Los números de abajo salieron de una verificación en Python con el mismo algoritmo. Los definitivos
son los que imprime MATLAB en `datos/resultados/P1.txt`, `P2.txt` y `P3.txt`; si alguno difiere
más de lo razonable, avisar a Manuel antes de escribirlo.

## Tablas de la norma

- Transcritas del código de referencia ISO "dist10" a `parte1_mp3/tablas/` con `tablas/fuente/transcribir_tablas.py`.
- `analisis/validar_tablas.m` comprueba: 512 coeficientes de C[i]; h[n] simétrico; ganancia en continua ≈ 2;
  D[i] = 32·C[i]; bandas de factores de escala que cubren 576 y 192 líneas; 63 particiones largas y 39 cortas;
  las 18 tablas de Huffman con códigos prefijos y desigualdad de Kraft igual a 1.

## Problema 1: banco polifásico

- h[n] = C[n] con el signo invertido en los bloques impares de 64 muestras: h[n] = C[n]·(−1)^⌊n/64⌋.
- Costo por muestra de entrada: filtrar y diezmar directo 16 384 multiplicaciones; calcular solo las salidas
  diezmadas 512; forma polifásica 80 (512 de la ventana + 32×64 de la matriz, cada 32 muestras).
- Prototipo: −3 dB en 344.5 Hz (= fs/128, mitad del ancho de subbanda), atenuación en rechazo ≈ −95 dB más allá de fs/64.
- Subbandas vecinas se cruzan en 689 Hz con −3 dB; zona donde ambas superan −60 dB ≈ 600 Hz de ancho.
- Tonos: 1 kHz cae en la subbanda 1, 5 kHz en la 7 y 10.5 kHz en la 15. La fuga a la vecina más cercana es de −20 a −22 dB
  cuando el tono está cerca del borde (5 kHz, 10.5 kHz) y de unos −47 dB cuando está más centrado (1 kHz).
- Reconstrucción: retardo análisis-síntesis 481 muestras; SNR ≈ 85 dB. No es infinita porque el banco es
  pseudo-QMF (el alias entre bandas vecinas se cancela solo aproximadamente) y C[i] tiene 9 decimales.

## Problema 2: modelo psicoacústico II

Implementado según el anexo D de la norma y el código de referencia, con tres diferencias que conviene mencionar:
1. En las líneas 6 a 205 la impredictibilidad se calcula con la ecuación (4) de la guía usando los tres bloques cortos:
   se predice el tercero a partir del primero y el segundo. El código de referencia combina los bloques en otro orden
   y con eso un tono estable no da c → 0; con la forma de la guía sí.
2. Las líneas por encima de la última partición (≈ 20 kHz) no se asignan a ninguna partición.
3. La memoria del control de pre-eco empieza en infinito para que el primer gránulo no se marque como ataque.

Resultados esperados:
- Tono de 1 kHz: c ≈ 0 en su línea; ruido blanco: c medio ≈ 0.75 en las líneas 0-205.
- Líneas evaluadas con FFT corta: 6 a 205 (258 Hz a 8.83 kHz); desde la línea 206 (8.87 kHz) c = 0.4.
  Motivo: por encima de ~9 kHz la resolución temporal fina importa poco para la tonalidad y se ahorra cálculo.
- Particiones de ≈ 0.39 Bark en promedio (de 43 Hz a 3.1 kHz de ancho), contra subbandas uniformes de 689 Hz:
  a baja frecuencia una subbanda abarca varias bandas críticas, por eso el umbral no se puede calcular por subbanda.
- Conmutación de ventanas (umbral PE = 1800): el tono queda en bloques largos casi todo el tiempo;
  la música densa tiene unos 20 ataques en 5 s (los golpes de percusión) y los transitorios 11 (uno por golpe):
  cada ataque genera la secuencia inicio → corta → corta → parada.
- El modelo entrega su decisión con un gránulo de retardo: para poner una ventana de inicio hay que saber que el gránulo siguiente es un ataque.

## Problema 3: MDCT

- Normalización usada: directa con factor 4/n (1/9 para bloques largos, 1/3 para cortos), inversa sin factor.
- TDAC: error tras el solapamiento y suma ≈ 1e-15 (precisión de máquina).
- Condición (8) verificada en larga→larga, larga→inicio, inicio→corta, corta→corta, corta→parada, parada→larga y parada→inicio
  con error ≈ 1e-16. Sin ventana de inicio (larga→corta) el error es grande: la mitad descendente de la larga no
  complementa la subida corta de la ventana corta, por eso se necesita la de inicio.
- Inversión de signo: un tono a 1.25·fs/64 (subbanda 1) cae en la línea 4 con la inversión y en la línea 12 sin ella
  (espectro espejado de la subbanda impar tras el diezmado).
- Mariposas: con el tono 40 Hz dentro de la subbanda vecina, la última línea de la subbanda 3 responde con ≈ −6 dB
  sin mariposas y ≈ −30 dB con mariposas.
- Resolución: bloque largo 38.3 Hz por línea y avance de 13.06 ms; bloque corto 114.8 Hz y 4.35 ms.
- Cadena completa sin cuantificar (análisis → MDCT con conmutación → mariposas → inversa → síntesis):
  retardo 1633 muestras (481 del banco + 2 gránulos), SNR ≈ 84 dB.
- El inciso (f), pre-eco a 64 kbit/s, necesita la cuantificación del Problema 4; se hace el jueves.
