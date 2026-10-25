# Revisión de cumplimiento — domingo 25 de octubre

## Dictamen

El avance incorpora la redacción de cierre que puede sostenerse con la evidencia recibida. **No corresponde declararlo completamente conforme ni listo para entrega final**: faltan pruebas, identificación de grupo, documentación del aparato y correcciones de algunas figuras. No se rellenan esos huecos con resultados inventados.

Fuentes revisadas: guía limpia (16 páginas; en especial secciones 2, 6 y 7), división de trabajo (5 páginas), `CONTRATO.md`, cuerpo/apéndices LaTeX, TXT/CSV/MAT y fuentes de figuras, README y código del firmware, planos y documentación de hardware. La lectura de código no es una auditoría de corrección exhaustiva ni una ejecución de MATLAB/ESP-IDF.

## Requisitos documentales

| Exigencia | Resultado |
|---|---|
| Resumen de 200–250 palabras | 237 palabras; propósito, métodos, cifras de calidad/costo y límites |
| Introducción | Contexto, objetivo, contribuciones y alcance real redactados |
| Teoría | Cubierta en marco y demostraciones de miércoles–viernes; distinción entre resultados analíticos y ensayos |
| P1–P13 | Estados por inciso en MATRIZ_REQUISITOS.md; las evidencias ausentes no se marcan completadas |
| Discusión | Figura conjunta original y tabla de costos por plataforma; tasa/referencia no uniformes declaradas |
| Conclusiones | Siete numeradas, con resultados cuantitativos y referencias internas |
| Extensión | Ver cifras comprobadas en verificacion_25/REVISION_DOCUMENTAL.txt; objetivo ≤30 páginas de cuerpo incluidas referencias |
| Reparto por bloque | Resumen/intro ≤2; teoría ≤5; Parte I ≤8; hardware ≤3; firmware ≤6; wavelets ≤3; discusión/conclusiones ≤3 |
| Ecuaciones/fuentes | Ecuaciones desarrolladas numeradas, fórmulas breves en línea, bibliografía y referencias cruzadas verificadas al compilar |
| Estilo | A4, 12 pt, familia Times; márgenes 3 cm izquierda/superior, 2.5 cm derecha, 2.6 cm inferior; interlineado 1.12 heredado. Guía/contrato no fijan fuente, márgenes, interlineado ni norma bibliográfica específica |
| Apéndices A/B | Listings y configuración recibidos, proyecto íntegro incluido |
| Apéndice C | Esquema vectorial disponible; archivos editables finales y evidencia de construcción pendientes |
| Apéndice D | Inventario preliminar por aparato; no gastos supuestos |
| Apéndice E | Datos completos y trazabilidad recibida |
| Apéndice F | Manual preliminar basado en código; falta aprobación experimental de Erick |
| Entrega nominal | Falta grupo para MT417_L34_<GRUPO>.pdf y datos completos de portada |

## Contrato, punto por punto

| Tema contractual | Revisión y límite |
|---|---|
| Grabación 32 kHz mono | Código y registros revisados; P7(d) requiere caracterización temporal a 48 kHz para medir hasta 20 kHz |
| MP3 44.1 kHz | Archivos y configuración documentados; canciones completas 128/320 pendientes |
| Wavelet 16 kHz | DWT y configuración disponibles; falta canción identificada y ensayo de voz real |
| EQ 200/1000/8000 Hz, Q≈0.707, ±12 dB | Teoría/código integrados; 6.4 kHz a fs=16 kHz es una excepción sin acuerdo recibido; 0.7071 no equivale exactamente a 1/√2 |
| Bloques 256 float32 mono | Documentados; no confundir con bloques ADPCM de 256 bytes o DWT de 1024 muestras |
| ESP-IDF 5.x, esp-dsp, Helix | Fuentes/manifiesto presentes; falta lock/sdkconfig/log/map de la versión medida |
| Núcleos y colas | Arquitectura inspeccionada y diagramada; CPU/pilas medidas por modo pendientes |
| Pines de la guía | SEL GPIO16 difiere de GPIO0 contractual. El pin debe ser compatible con el módulo real; no afirmar WROVER/PSRAM sin verificar GPIO16 |
| Dos juegos idénticos | Sin fotos/identificación de ambos; no acreditado |
| Notación | Convenciones explicitadas; Q aproximado, preeco y tasa efectiva diferenciados |
| Tres señales | Archivos presentes y auditados; señales sintéticas, no grabaciones de campo |
| Mediciones crudas y README | Datos parciales; falta README con condiciones y correspondencia archivo/ensayo |
| Resultados TXT | Integrados; P7/P11/P12 no se completan con cifras solo de notas |
| Figuras PDF | 41 originales revisados; observaciones concretas abajo |
| Git, ramas y PR | ZIP sin historial; no acredita publicación o fusión. Integración local y compilación no sustituyen Git |

## Figuras: observaciones y correcciones pendientes

| Archivo | Hallazgo comprobado / acción |
|---|---|
| figP8_predistorsion.pdf | Eje lineal desde 0; el script usa plot para respuesta de banda amplia. Exportar frecuencias positivas con semilogx y tratar DC aparte |
| figP8_fir_iir.pdf | Magnitud/fase/retardo con frecuencia lineal. Exportar eje log y aclarar leyenda compartida en todos los paneles |
| figP8_esp32_respuesta.pdf | Comparación teórica/medida con eje lineal de banda amplia. Exportar log sin alterar datos |
| figP1_subbandas.pdf | 32 curvas sin leyenda por índice. El pie declara el orden de m=0…31, pero falta identificación en la figura fuente |
| figP2_xmin.pdf | 21 bandas dibujadas con línea/marcadores; usar stem para secuencia discreta corta, manteniendo log vertical |
| figP13_umbralado.pdf | Ordenada sin rótulo; añadir amplitud normalizada/adimensional |
| figP6_espectrogramas.pdf y figP6_preeco.pdf | Barra cromática sin rótulo de magnitud/referencia. El pie del informe declara 20 log10(|S|+1e-9), sin normalización a dBFS |
| figP4_reserva.pdf | Panel inferior PE sin título propio; completar rotulado compartido o título |
| Resto de figuras | Títulos/ejes revisados; hacer explícitas unidades adimensionales y leyendas compartidas en la exportación final |

No se propone escala log en la tasa de bits, en el tiempo, en índices de subbanda, en desplazamientos de frecuencia con signo ni en el detalle estrecho de transición. P9_cascada, P9_respuesta y P9_fs **ya usan escala logarítmica**; no se solicitan como corrección de escala. Los mapas espectrotemporales no son respuestas de filtros. La recomendación de vectorial admite imágenes raster para espectrogramas cuando corresponde.

## Coherencia de datos y alcance

Se mantiene la reducción de preeco de 0.404254 dB en los 10 ms pedidos, sin sustituirla por 4.78965 dB de otro intervalo. Las NMR medias negativas no se interpretan como ausencia de excedencias ni superioridad audible. El ajuste ADC de 19.11 mV no está aplicado en firmware ni validado fuera de sus cinco puntos. El umbral suave solapado empeora la SNR del ejemplo. Los 2.43 ms de Helix y 51.4 ms de latencia siguen como cifras de notas sin log suficiente. El evento I2S usado no acredita por sí solo underruns acústicos. La comparación conjunta conserva sus definiciones diferentes de tasa; no se recalculan cifras ajenas dentro de la redacción de Braulio.

## Hardware y documentación recién detectados

- `guia_pcb.md` declara placa perforada de 12×18 cm; los STL existentes pertenecen a la placa anterior 9×15 cm y están expresamente obsoletos.
- La guía indica 46×64 agujeros y `perfboard.md`, 46×65. Falta conciliar con el aparato real y el plano final.
- C1 figura con 10 V en la guía y 16 V en perfboard; además difiere el emplazamiento de los condensadores de 10 µF. No se reescribe el esquema sin confirmación técnica.
- El esquema PDF está disponible; falta el editable EasyEDA citado por la documentación. Los Gerber solo serían pertinentes si se fabricase una PCB.
- Materiales y manual ya tienen borrador; pendientes de costos, fotos, identificación y validación de Erick.

La lista exhaustiva de archivos y responsables está en ARCHIVOS_FALTANTES_MT417.md. Todo registro de las entregas 22/24 se conserva como histórico, sin presentarlo como estado vigente.
