# Apéndices integrados, revisión del 31/10/2026

A y B mantienen sus listings. C conserva el esquema revisión B y los planos de perfboard; utiliza las mallas de `hardware/gabinete_erick/` y la figura `figE31_gabinete.pdf`. Las fotografías y la validación mecánica/acústica final siguen pendientes. Los apéndices D/E/F se integran desde `informe/latex/secciones/`.

# Apéndices A, B y C (Manuel)

El informe principal es `../latex/main.tex` y se compila desde `informe/latex/` con pdfLaTeX y BibTeX. Su preámbulo carga `../apendices/apendices_preambulo`; el apéndice de integración carga A, B y C.

A y B llevan el código dentro del `.tex`: no requieren duplicar el proyecto. Se regeneran desde la raíz con `python informe/apendices/generar_apendices.py`. La introducción B identifica las versiones de `dependencies.lock` y SEL GPIO16.

C usa las figuras canónicas `../figuras/apC_*.pdf` y `../figuras/figE31_gabinete.pdf` (rutas relativas a la carpeta de compilación). El esquema es revisión B; la geometría es 46 × 65. Las vistas de las mallas actuales ilustran geometría, no validan el montaje físico ni la realimentación.

Para Overleaf conservar `informe/latex/`, `informe/apendices/`, `informe/figuras/` y los TXT de `datos/` que incluye el apéndice E. No subir copias antiguas de Proyecto/ o figuras/ dentro de latex/.
