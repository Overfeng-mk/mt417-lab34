# Controles internos de las demostraciones

Estos archivos documentan las pruebas algebraicas del miércoles 21. No son los resultados del codificador ni mediciones de hardware.

- `VERIFICACION_21.txt`: las 57 comprobaciones ejecutadas en Python, con errores y tolerancias.
- `resultados.json`: valores completos para inspección y tablas.
- `bark.tex` y `fronteras.tex`: tablas incluidas directamente en ambos PDF.
- `REVISION_DOCUMENTAL.txt`: integridad del contrato, extensión y revisión del documento.
- `VERIFICACION_MATLAB_21.txt`: se creará al ejecutar el archivo MATLAB; no está presente en la entrega porque MATLAB no se ejecutó.

El programa usa C y c_i artificiales para probar identidades. No son coeficientes normativos. Los ocho casos de rotación permiten comprobar la traducción de una identidad válida para cualquier c_i real.

Las 16 fronteras incluyen casos incompatibles que deben producir error apreciable. La prueba de una secuencia completa recorta los bordes que no tienen un bloque vecino.

Las figuras de fórmulas están en `figuras/` con el patrón del contrato. Los resultados de Manuel deben mantenerse en `datos/resultados/P<n>.txt`, sin reemplazarlos con estos controles.

