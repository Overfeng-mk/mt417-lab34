# MT417 — informe actualizado hasta el domingo 25 de octubre

Esta versión incorpora el cierre documental del domingo sobre los resultados disponibles hasta el sábado: resumen de 237 palabras, introducción, discusión de tasa/distorsión y costos, siete conclusiones numeradas, inventario preliminar y manual operativo provisional. Se revisaron la guía, el reparto y el contrato, incluida la extensión, el formato y la correspondencia entre afirmaciones y evidencia. Los ensayos ausentes siguen pendientes. Se conservan el contrato, el reparto y los 353 archivos originales del proyecto de Manuel sin cambios.

## Abrir y compilar

- Importar el contenido del ZIP como proyecto LaTeX y seleccionar `main.tex`.
- Compilar con pdfLaTeX y BibTeX; no se requiere shell-escape.
- Desde la raíz: `latexmk -pdf -outdir=build -interaction=nonstopmode -halt-on-error main.tex`.
- Desde otra carpeta: `latexmk -cd -pdf -outdir=build /ruta/al/proyecto/main.tex`.
- Se incluyen los cuadernos independientes `demostraciones_21.tex`, `demostraciones_22.tex` y `demostraciones_23.tex`. Sus desarrollos también están en los apéndices G, H y J del informe. Compilar cada uno con el mismo procedimiento, usando una carpeta de salida distinta si se desea.

El PDF tiene **233 páginas físicas**: portada e índice (4), cuerpo incluidas referencias (30) y apéndices (199). El cuerpo respeta el límite de 30 páginas y los límites por bloque del reparto. Su distribución es:

| Bloque | Páginas numeradas | Extensión |
|---|---:|---:|
| Resumen e introducción | 1–2 | 2 |
| Marco teórico | 3–7 | 5 |
| Parte I | 8–15 | 8 |
| Hardware y P7 | 16–17 | 2 |
| Firmware, P8–P12 | 18–23 | 6 |
| Wavelets, P13 | 24–26 | 3 |
| Discusión y conclusiones | 27–29 | 3 |
| Referencias | 30 | 1 |

Los apéndices extensos reúnen código, tablas fuente, demostraciones y figuras grandes. No forman parte del límite del cuerpo. El resumen, la discusión y las conclusiones ya están redactados para la evidencia disponible; se deberán actualizar si los ensayos pendientes cambian los resultados. El avance no se presenta como una certificación de cumplimiento total.

## Organización

- `main.tex`, `preambulo.tex`, `metadatos.tex`, `referencias.bib`, `secciones/`: informe actualizado.
- `figuras/`: figuras teóricas previas y figuras recibidas P1–P13. Se conservan los datos originales; las limitaciones de interpretación se explican en los pies y el texto.
- `proyecto/`: instantánea íntegra del ZIP recibido, con código MATLAB, firmware C/Helix, tablas, entradas, salidas, notas, hardware y estímulos MUSHRA. Es necesaria para compilar los listings y las tablas; no moverla por separado.
- `codigo/`: verificaciones matemáticas previas, auditorías de evidencia y el nuevo validador de integridad de CSV MUSHRA. No sustituye ni modifica los módulos de producto de Manuel.
- `control/ACTUALIZACION_HASTA_25.md`: alcance y cambios de esta versión.
- `control/REVISION_CUMPLIMIENTO_25.md`: revisión documental, contrato punto por punto y observaciones de figuras/hardware.
- `control/ARCHIVOS_FALTANTES_MT417.md`: lista vigente de archivos y datos faltantes, propósito y responsable. Distingue nombres reales de nombres propuestos.
- `control/PROTOCOLO_MUSHRA_24.md`: procedimiento listo para aplicar, requisitos de los CSV y límites del análisis.
- `control/MATRIZ_REQUISITOS.md`: estado por inciso P1–P13 y requisitos transversales.
- `control/DECISIONES_PENDIENTES.md`: decisiones que el grupo debe documentar.
- `control/CONTRATO.md`: contrato recibido, sin modificar. Las propuestas de `DECISIONES_RECIBIDAS.md` no se presentan como acuerdos.
- `control/verificacion_25/`: registro documental vigente y copia de la auditoría de evidencia repetida el domingo.
- `control/verificacion_24/`: comprobaciones y revisión documental de la entrega anterior; la revisión de formato vigente es la del domingo.
- `control/verificacion_actualizacion/`: registros de la entrega del jueves, incluidos hashes y 101 controles de P1–P6.
- `control/historico/`, `*_PREVIO.md`, `AVANCE_*.md` y documentos `*_HASTA_22.md`: historia preservada, no estado actual.

## Evidencia y verificaciones

Los TXT, CSV y registros fuente tienen precedencia frente a cifras orientativas de las notas. El informe distingue simulación MATLAB, inspección de código, telemetría recibida y ensayos físicos aún sin evidencia. Los apéndices A y B imprimen los 46 archivos MATLAB de la Parte I y una selección de módulos principales del firmware; el ZIP contiene el proyecto completo. C reproduce el esquema vectorial; D contiene el inventario preliminar; E reúne tablas y registros; F, el manual provisional; J, las demostraciones del viernes; K, la preparación MUSHRA; L, las figuras P8–P13; M, la revisión de requisitos y las observaciones pendientes de formato.

La auditoría de la ampliación se repitió el domingo y pasó **56 controles**, incluidos los 353 archivos originales idénticos, 14 figuras P8–P13 idénticas, 24 estímulos MUSHRA legibles y cinco MAT de barridos. Las tres parejas de referencia visible/oculta son idénticas byte a byte. Hay **cero CSV de oyentes**: no se generaron puntuaciones ni preferencias. Se preservan los 101 controles previos sin atribuirles una nueva ejecución. Los cuatro archivos recibidos se volvieron a abrir: ZIP íntegro, guía de 16 páginas, reparto de 5 páginas y 52 archivos regulares del RAR legibles.

No se ejecutaron MATLAB, ESP-IDF ni ensayos físicos en este entorno. La compilación del informe no equivale a compilar o validar el firmware. Las comprobaciones de documentos y formatos no sustituyen la reproducción experimental. La compilación limpia y la revisión visual se registran en `control/verificacion_25/REVISION_DOCUMENTAL.txt`; los cuadernos independientes conservan sus verificaciones previas.

Para repetir las comprobaciones desde la raíz del proyecto:

- `python3 codigo/auditar_ampliacion_24.py` (NumPy y SciPy).
- `python3 codigo/validar_mushra.py` (biblioteca estándar; consultar `--help` para indicar otra carpeta).
- `python3 codigo/auditar_evidencias.py` (auditoría anterior; NumPy, SciPy y FFmpeg).

Los scripts MATLAB originales están en `proyecto/parte1_mp3/` y `proyecto/parte2_firmware/matlab/`; deben ejecutarse con sus dependencias y conservar sus registros. El nuevo validador solo inspecciona CSV existentes: no crea resultados humanos.

## Pendientes prioritarios

Faltan CSV reales MUSHRA, capturas acústicas P7 y THD, contexto de las grabaciones propias, logs completos de reproducción y resistencia P11/P12, mediciones de latencia/recursos y versiones exactas de compilación. También faltan la validación independiente del ADC, ciertos registros de análisis y el paquete final de hardware. Los STL existentes son del gabinete anterior de 9×15 cm y su guía los declara obsoletos para la placa de 12×18 cm. Deben conciliarse las discrepancias de 46×64/46×65 agujeros, C1 de 10/16 V y emplazamiento de condensadores de 10 µF. Manual y materiales ya tienen borrador; requieren pruebas, fotografías y costos reales. Los detalles, rutas y responsables están en `control/ARCHIVOS_FALTANTES_MT417.md`; no se solicita reenviar resultados ya incluidos.

Se revisaron las 41 figuras originales. Siguen pendientes correcciones en las fuentes de algunas gráficas: ejes logarítmicos de P8, identificación de subbandas, representación discreta, rótulos de barras de color y ordenada de umbralado. Los pies aclaran magnitudes ambiguas, pero no se declara que eso sustituya corregir las figuras. Se mantienen los puntos y PDF originales para conservar trazabilidad y respetar el reparto.

Se documentan, sin cambiar el contrato, las diferencias de SEL GPIO16/GPIO0 y high-shelf de 6.4 kHz en modo 16 kHz frente a los 8 kHz contractuales. La mejora de 19.11 mV del ajuste ADC no está aplicada en el firmware recibido. El umbral suave empeora la SNR del ejemplo disponible. Un evento de cola I2S no se presenta como prueba concluyente de underrun audible.

La entrega es un proyecto LaTeX autocontenido. No equivale a un commit, una publicación o una fusión remota en GitHub/Prism. Al integrarlo, mantener las rutas o adaptarlas de manera conjunta.
