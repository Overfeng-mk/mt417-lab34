# Informe y anexos MT417

- `main.tex`: informe principal sin anexos.
- `anexos.tex`: código, planos, materiales, tablas ampliadas, análisis, manual, demostraciones y protocolo MUSHRA.
- `metadatos.tex`: integrantes, códigos, docente y fecha opcional de ambas portadas.
- `secciones/23_resultados_matlab_31.tex`: resultados MATLAB del 31/10, separados del contraste Python.
- `secciones/26_cierre.tex`: demostración de los seis modos del aparato.

Desde la raíz: `python3 informe/latex/compilar.py`. Se requieren Python 3, latexmk, pdfLaTeX y BibTeX. El script compila ambos documentos y conserva las etiquetas externas en `referencias/`, para permitir compilación independiente en Overleaf.

Los PDF finales quedan en `informe/MT417_L34_CUEVA_RAMOS_HUAROTO.pdf` e `informe/MT417_Anexos.pdf`. Mantenerlos juntos para abrir los enlaces externos. Cada documento tiene su propio índice y bibliografía.

Las figuras se leen de `../figuras/`, los apéndices A/B/C de `../apendices/` y los resultados de `../../datos/`. Las rutas distinguen mayúsculas y minúsculas. No hay copias de los datos dentro del LaTeX.

Para regenerar el código impreso A/B desde la raíz: `python3 informe/apendices/generar_apendices.py`. El firmware conserva la versión recibida, incluido el retorno del ADC a fábrica; las medidas del 29–30/10 conservan su configuración histórica.

Para comprobar CSV de oyentes: `python3 informe/latex/codigo/validar_mushra.py`. Los controles antiguos son antecedentes, no validación de nuevas mediciones.
