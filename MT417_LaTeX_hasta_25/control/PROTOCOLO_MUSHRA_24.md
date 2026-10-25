# MUSHRA simplificada — protocolo preparado para el sábado 24

Estado: estímulos y scripts recibidos; no se han realizado sesiones ni generado puntuaciones. Responsable: Braulio, con audio y scripts de Manuel. Se cumple la tarea preparatoria; la prueba requiere personas reales.

## Material comprobado

Hay 24 WAV: tono, música y transitorio; cada uno con referencia visible, referencia oculta, ancla de 3.5 kHz, cuatro tasas propias (64/96/128/192) y LAME 128. Todos tienen 220500 muestras, 44.1 kHz, mono y 16 bits (5 s). Las referencias visible y oculta son idénticas byte a byte en las tres señales. El filtro del ancla se describe en el script de preparación; no se certificó su respuesta escuchándolo. Las señales de base son sintéticas. Estas condiciones hacen de la prueba una evaluación simplificada del material de laboratorio, no una certificación de conformidad completa con ITU-R BS.1534.

## Sesión por oyente

1. Reunir al menos cinco oyentes distintos según la división del trabajo. Conviene disponer de más participantes si alguno no termina o no cumple el filtro de referencia oculta. Asignar identificadores anónimos únicos O01, O02, etc.; no reutilizarlos porque el script sobrescribe el mismo CSV.
2. Usar el mismo equipo y auriculares, recinto tranquilo y volumen cómodo fijado durante la prueba. Registrar modelo, fecha, lugar, entrenamiento y cualquier interrupción. No cambiar normalización, EQ del sistema ni volumen entre condiciones.
3. Explicar escala 0–100 y realizar familiarización con la referencia y ejemplos antes de recoger datos definitivos. Cada persona puntúa por sí sola; no se comparten respuestas.
4. En MATLAB, añadir `proyecto/parte1_mp3/analisis` al path y ejecutar `p6d_mushra('O01')`. Si se trabaja desde el repositorio original, la ruta comienza en `parte1_mp3/analisis`. La función localiza los WAV por su propia ruta.
5. Escuchar la referencia visible y cada letra; volver a escuchar cuando haga falta. Señales y condiciones se presentan aleatoriamente. La identidad de cada letra no debe revelarse al participante.
6. Revisar activamente cada puntuación antes de Siguiente. Los deslizadores arrancan en 50 y la interfaz permite pasar sin escuchar: 50 no significa respuesta confirmada. No completar valores por la persona ni rellenar datos ausentes.
7. Completar las tres pantallas y esperar el mensaje de guardado. El CSV se escribe al final: `datos/mediciones/P6d_mushra_O01.csv`. Repetir con cada identificador, sin borrar sesiones excluidas.

## Comprobación antes de calcular resultados

Cada CSV debe contener columnas `oyente,senal,condicion,puntaje`, un solo ID y 21 filas (3 señales × 7 condiciones evaluadas). Las condiciones son `referencia_oculta`, `ancla_3k5`, `propio_64`, `propio_96`, `propio_128`, `propio_192`, `lame_128`. Verificar las 21 combinaciones únicas, ninguna ausente, puntajes numéricos finitos entre 0 y 100 y tres referencias ocultas.

El script recibido excluye al oyente si más del 15 % de sus referencias ocultas está por debajo de 90. Con tres señales, una de esas tres ya implica exclusión. Conservar los datos y reportar número de participantes antes/después y motivo; no borrar selectivamente puntajes desfavorables. Aplicar la misma regla a todos y no cambiarla después de ver el resultado.

Hay un defecto de validación a atender por Manuel: `p6d_mushra_resultados.m` admite una referencia oculta ausente por su condición `isempty(ref)`. Por eso la integridad se comprueba primero con `codigo/validar_mushra.py`; no analizar un CSV incompleto. El código original queda intacto en esta entrega.

Después de tener al menos cinco sesiones válidas y completas, ejecutar el análisis recibido sobre un conjunto verificado, conservando copia de los originales. Calcular por señal y condición la media, desviación, n e intervalo de Student del 95 %, sin tratar las 21 puntuaciones de una persona como 21 oyentes independientes. Con n pequeño los intervalos son amplios; no convertir solapamiento o diferencias de medias en una prueba automática de significación. El script guarda `figP6_mushra.pdf`, pero no una tabla consolidada: Manuel/Braulio deberán guardarla y describir el filtro.

## Archivos que faltan

- Al menos cinco CSV reales completos `P6d_mushra_Oxx.csv` (nombres creados por el script).
- `P6d_contexto.md` (nombre propuesto): sesión, equipo, condiciones, identificadores y observaciones de escucha, sin datos personales innecesarios.
- Tras validar: `P6d.txt`, tabla consolidada y `figP6_mushra.pdf` con n e intervalos (salidas finales por generar; los CSV crudos bastan como entrada para calcularlas).

No se ha generado una plantilla con puntajes, una media provisional ni un gráfico simulado de oyentes.
