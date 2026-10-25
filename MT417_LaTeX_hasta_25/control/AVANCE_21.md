> Registro histórico del borrador previo. Estado actual: ACTUALIZACION_HASTA_22.md y PENDIENTES_HASTA_22.md.

# Avance de Braulio — miércoles 21 de octubre de 2026

## Alcance cumplido

El reparto asigna hoy las demostraciones de P1(a,c), P2(a,b,c) y P3(a,b,c,d,e). Se han desarrollado los diez apartados teóricos y se han incorporado al informe: una versión compacta en la Parte I y una explicación extensa en el Apéndice G. El mismo apéndice se compila como cuaderno independiente para estudiar.

| Inciso | Entrega teórica de hoy | Evidencia pendiente del proyecto completo |
|---|---|---|
| P1(a) | Equivalencia de las sumas, relación h–C, conteo justo y conexión con FIFO/reshape. | Contrastar las convenciones con el código del grupo. |
| P1(c) | Condiciones de reconstrucción perfecta y por qué PQMF las aproxima. | Curvas y medidas del prototipo y las 32 subbandas normativas. |
| P2(a) | Curvas Bark/ATH, derivada y anchura local de un tercio Bark. | Incorporación al script principal y tablas discretas del modelo. |
| P2(b) | c=0 para componente estacionaria ideal; caso aleatorio y ejemplo FFT/Hann. | Rango normativo, historia y alineamiento reales. |
| P2(c) | Promedio ponderado, tonalidad, conversión de 29/6 dB a ruido permitido. | Dispersión, minval y normalización del modelo implementado. |
| P3(a) | Normalización IMDCT, alias explícito y prueba de Princen–Bradley. | Integración y manejo de bordes del archivo. |
| P3(b) | Condición (8), cuatro ventanas y las 16 parejas de frontera. | Ejecución del apoyo MATLAB y revisión de la máquina de estados real. |
| P3(c) | Inversión espectral por diezmado, modulación y traducción de índices a MATLAB. | Ubicación coherente en análisis/síntesis del códec. |
| P3(d) | Ortogonalidad, energía e inversa transpuesta de la mariposa. | Barrido con banco normativo, con y sin mariposas. |
| P3(e) | Soporte, salto y espaciado de largas/cortas; comparación con FFT y Bark. | Comprobar la configuración final sin confundir soporte con latencia. |

## Resultados que Braulio debe poder defender

- P1(a): `h[i]=(-1)^floor(i/64) C[i]`. El directo que calcula solo las salidas retenidas requiere 512 multiplicaciones por entrada; la forma de la guía, 80. Factor 6.4, ahorro 84.375 %. El factor 204.8 solo corresponde al directo que calcula también las salidas luego descartadas.
- P1(c): reconstrucción perfecta exige transferencia principal igual a ganancia y retardo y todos los términos de alias nulos. Solapamiento o longitud finita no prueban por sí mismos reconstrucción imperfecta.
- P2(b): c=0 se demuestra para magnitud constante y fase lineal. Fase independiente uniforme con magnitud fija produce media 2/pi y probabilidad 2/3 de superar 0.5; no es una garantía en cada bloque.
- P2(c): los 29 y 6 dB equivalen a factores de energía 0.001258925 y 0.251188643 antes de los demás controles del modelo. El margen tonal permite menos ruido relativo. minval puede endurecer la exigencia.
- P3(a,b): la muestra reconstruida tiene un coeficiente de señal g y uno de alias a. Se exige g=1 y a=0. La envolvente efectiva de las cortas sirve para verificar el operador de frontera; no reemplaza sus tres MDCT reales.
- P3(b): pasan algebraicamente L–L, L–I, I–C, I–P, C–C, C–P, P–L y P–I. La compatibilidad matemática no define por sí misma transiciones permitidas del codificador. L–C falla, con errores de ganancia y alias de aproximadamente 0.272 y 0.410.
- P3(c): cambiar el signo solo si tiempo y subbanda son impares. En índices MATLAB empieza en 2, no en 1.
- P3(d): una rotación conserva energía y se invierte con su transpuesta; los términos cruzados cambian de signo. Hay que leer ambos coeficientes originales antes de sobrescribirlos.
- P3(e): largas: 26.12245 ms de soporte, 13.06122 ms de salto y 38.28125 Hz de espaciado. Cortas: 8.70748 ms, 4.35374 ms y 114.84375 Hz. Un gránulo sigue avanzando 576 muestras PCM.

## Verificación realizada y límites

Se ejecutaron 57 comprobaciones en Python/NumPy con precisión float64 y semilla 41721. El detalle está en `verificacion_21/VERIFICACION_21.txt` y `resultados.json`. Las figuras vectoriales proceden de fórmulas, no de datos medidos.

El error máximo de la equivalencia P1 con coeficientes artificiales fue aproximadamente 1.42e-12, menor que 1e-11. La identidad del operador MDCT, las 16 parejas y la secuencia completa se comprobaron separadamente. Las fronteras compatibles presentaron error de operador inferior a 4e-15; la reconstrucción interior de la secuencia, aproximadamente 2.04e-14.

La versión MATLAB de apoyo se entrega para ejecutar. No se afirma haberla ejecutado ni haber validado el codificador, las tablas ISO o el hardware. Los coeficientes artificiales no deben convertirse en parámetros del proyecto real.

La copia del contrato es idéntica al original y el marco de lunes-martes se conserva sin cambios. El reporte detallado de compilación y extensión se encuentra en `verificacion_21/REVISION_DOCUMENTAL.txt`.

## Cómo usar la sesión de estudio

1. Leer P1(a) y rehacer el cambio i=k+64j sin mirar el resultado.
2. Explicar qué se ahorra y cuál es el método directo de comparación.
3. Leer P2 con una pregunta: qué energía puede convertirse en ruido sin superar el umbral.
4. En P3, separar señal deseada y muestra reflejada antes de memorizar Princen–Bradley.
5. Ver las ventanas dibujadas y relacionarlas con los errores de las 16 fronteras.
6. Relacionar cada índice de la fórmula con su posición MATLAB.
7. Finalmente, leer la versión compacta de la Parte I del informe y verificar que se puede explicar cada ecuación oralmente.

Si un paso no se puede reconstruir, volver al desarrollo del cuaderno o a la guía previa «desde cero». El informe es el texto de comunicación de resultados; el cuaderno es el apoyo para aprender a producirlos y defenderlos.

## Insumos que faltan para integrar P1–P3

Manuel debe entregar la revisión del código, procedencia de tablas, estados, alineamiento de FFT/MDCT y resultados con condiciones. En particular: respuestas del banco de P1(c), retardo/error sin cuantificación de P1(e), rango donde se calcula o fija c de P2(b), y barrido con/sin mariposas de P3(d).

Braulio integrará esos archivos, comprobará unidades y coherencia y redactará su interpretación. No se ha enviado esta lista a terceros ni se han creado commits, ramas o PR. No se ha modificado el contrato.

