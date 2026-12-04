# Controles matemáticos internos del jueves

Origen: codigo/verificar_demostraciones_22.py. Se ejecutó con éxito; VERIFICACION_22.txt enumera 38 controles y resultados.json guarda valores, versiones y semilla.

Los archivos laplace.tex, padding.tex, reserva.tex y microfono.tex se generan desde esos resultados. Las figuras vectoriales se escriben en figuras/figP4_cuantizacion_teoria.pdf, figP4_reserva_teoria.pdf y figP7_limites_muestreo_teoria.pdf.

No son datos oficiales de datos/resultados/P<n>.txt ni mediciones del sistema. La reserva y las máscaras son ejemplos artificiales explícitos. No se generaron archivos MP3 ni WAV.

La integración laplaciana se calcula por momentos de celdas y se contrasta, para beta=0.2,1,2,10, con cuadratura numérica directa. Las celdas se extienden más allá de 45 beta. Se informa su probabilidad de cola omitida; no se confunde con error de ECM. La simulación utiliza un millón de muestras Laplace normalizadas y comunes a las variantes, semilla 41722; la diferencia se compara con la integral usando el error estándar pareado.

La comprobación del Huffman de cuatro símbolos enumera longitudes de 1 a 3 con Kraft <=1, porque un árbol binario completo de cuatro hojas tiene profundidad máxima tres. No demuestra por enumeración la optimalidad de todas las distribuciones: esa demostración es algebraica.

La versión codigo/verificar_demostraciones_22.m no se ejecutó durante la preparación. Si se ejecuta en MATLAB, creará VERIFICACION_MATLAB_22.txt. No se incluye ese archivo como evidencia anticipada.

REVISION_DOCUMENTAL.txt registrará extensión, compilación y revisión visual de los PDF definitivos.
