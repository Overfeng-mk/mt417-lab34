# MT417 — informe y cuadernos, avance para el jueves 22

Proyecto LaTeX de Braulio, basado en la guía limpia, el reparto y CONTRATO.md. Incluye el marco de lunes-martes, las demostraciones del miércoles y el avance de P4(a,d,f), P5(a,d), P6(b) y P7(a).

## Leer y estudiar

1. Para conceptos previos, consultar la guía «desde cero» entregada anteriormente.
2. Leer el cuaderno del jueves, demostraciones_22.tex: definiciones, deducciones, ejemplos y correspondencia con MATLAB.
3. Revisar las comprobaciones y ejecutar la versión MATLAB en el entorno del curso.
4. Leer la versión compacta en el informe main.tex. Es la síntesis para comunicar el trabajo.

La prueba laplaciana de P4(a) tiene un matiz esencial: el -0.0946 mejora el primer umbral y reduce ECM para determinadas escalas; no lo reduce para todas. Se incluyen mejora y contraejemplo. Se conserva la fórmula exigida.

## Archivos principales

| Archivo | Función |
|---|---|
| main.tex | Informe completo; teoría compacta en cuerpo, desarrollo del miércoles en G y del jueves en H. |
| demostraciones_22.tex | Cuaderno del jueves, independiente; comparte el contenido del Apéndice H. |
| demostraciones_21.tex | Cuaderno del miércoles conservado. |
| secciones/02_marco_teorico.tex | Marco de cinco páginas. Solo se aclara el indicador de padding y se actualiza la referencia a P4(a). |
| secciones/03b_p4_p6_22.tex | Síntesis nueva de P4–P6. |
| secciones/04a_p7a_22.tex | Hoja de datos y justificación de grabación a 32 kHz. |
| secciones/09_demostraciones_22.tex | Desarrollo didáctico compartido por informe y cuaderno del jueves. |
| codigo/verificar_demostraciones_22.py | Controles matemáticos ejecutados; genera tres figuras y tablas. |
| codigo/verificar_demostraciones_22.m | Versión MATLAB de apoyo; no ejecutada durante la preparación. |
| control/verificacion_22/ | 38 controles, resultados JSON, tablas y revisión documental. |
| codigo/verificar_demostraciones_21.py y .m | Apoyo del miércoles conservado. |
| control/verificacion_21/ | Registro histórico de 57 controles del miércoles. |
| control/MATRIZ_REQUISITOS.md | Estado de los 67 incisos, con fundamentos y ensayos diferenciados. |
| control/AVANCE_22.md | Alcance de esta entrega y ruta de trabajo. |
| control/AVANCE_20.md y AVANCE_21.md | Registros históricos; sus recuentos corresponden a esas versiones. |
| control/CONTRATO.md | Copia exacta del contrato suministrado. |
| control/FUENTES.md | Fuentes consultadas y límites de acceso. |
| control/DECISIONES_PENDIENTES.md | Coordinaciones sin modificar unilateralmente los acuerdos. |
| metadatos.tex | Portada con datos confirmados y campos pendientes. |

## Compilación y Prism

El ZIP contiene un proyecto compilable con pdfLaTeX y BibTeX. Seleccionar main.tex para el informe o demostraciones_22.tex para el cuaderno. Mantener juntos preámbulo, bibliografía, secciones, tablas y figuras.

Comandos desde la raíz del proyecto:

    latexmk -pdf -outdir=build -interaction=nonstopmode -halt-on-error main.tex
    latexmk -pdf -outdir=build -interaction=nonstopmode -halt-on-error demostraciones_22.tex

No se requiere shell-escape. El proyecto se compiló fuera de Prism; no se ha abierto ni modificado la cuenta de Braulio. La ayuda de importación consultada anteriormente es https://help.openai.com/en/articles/20001050-troubleshooting-and-getting-help-in-prism .

El contenido del ZIP corresponde a informe/ en el repositorio del grupo. Importarlo en Prism y seleccionar el documento principal. Exportar después a la rama de Braulio para el pull request a main previsto en el contrato. No se ha creado un PR ni asumido sincronización automática con un repositorio no proporcionado.

## Ejecutar los controles

Python requiere NumPy, SciPy y Matplotlib:

    python codigo/verificar_demostraciones_22.py

El script resuelve sus rutas respecto de su ubicación, incluso al ejecutarse desde otra carpeta. Se verificó con un millón de muestras, semilla 41722 y doble precisión. Genera únicamente apoyo interno, no resultados experimentales oficiales.

MATLAB R2021b o superior, desde la raíz:

    addpath('codigo');
    verificar_demostraciones_22

La versión MATLAB usa funciones básicas y no exige Signal Processing Toolbox. Su ejecución creará control/verificacion_22/VERIFICACION_MATLAB_22.txt. Ese archivo no se entrega como si ya hubiera sido ejecutado. Los generadores Python/MATLAB no tienen por qué producir las mismas muestras; se contrastan integrales y conclusiones dentro de sus tolerancias.

## Extensión y revisión

El informe tiene 61 páginas físicas: portada e índice (3), cuerpo hasta referencias (18) y apéndices (40). El marco ocupa cinco páginas, numeradas 2–6. Parte I ocupa siete, numeradas 7–13, dentro del máximo de ocho. El bloque de requisitos, hardware y P7 ocupa dos páginas en este avance; aún falta P11(e). El cuaderno del jueves tiene 25 páginas: portada, índice, 22 de desarrollo y una de referencias.

Se compilaron ambos PDF sin referencias indefinidas ni desbordamientos de cajas. Se revisaron visualmente todas sus páginas y las tres figuras nuevas. El detalle está en control/verificacion_22/REVISION_DOCUMENTAL.txt.

La gráfica de Bark/ATH del miércoles se conserva en el Apéndice G; el cuerpo remite a ella para reservar espacio. Los apéndices no cuentan dentro del máximo de 30 páginas del cuerpo, que en este recuento incluye referencias.

## Qué falta recibir

El códec y sus tablas reales, las señales de prueba, resultados por problema, curva de reserva con PE, ensayos de errores, métricas, escucha y mediciones de hardware. Se conservan visibles los marcadores de pendiente.

Resultados oficiales: datos/resultados/P<n>.txt. Figuras: informe/figuras/figP<n>_<tema>.pdf. Capturas crudas: datos/mediciones/, con su README. No se reemplazan esos archivos por las simulaciones didácticas.

El informe definitivo se nombrará MT417_L34_GRUPO.pdf cuando se confirme el grupo y se cierre el trabajo. Esta entrega sigue siendo un avance.
