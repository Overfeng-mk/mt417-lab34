# Fuentes y alcance de la consulta

Actualización para el avance del 22 de octubre de 2026.

## Material suministrado y utilizado íntegramente

- Guía limpia MT417_Laboratorio_3-4_2026-II_limpio.pdf: requisitos y formulación matemática de los problemas.
- division_labo3.pdf: responsabilidades, calendario y límites por sección.
- CONTRATO.md: acuerdos vigentes; el formato de resultados P<n>.txt sustituye para este trabajo la referencia anterior a CSV.
- plantilla_latex_informe.txt: base del estilo y estructura LaTeX.

## Fuentes externas consultadas

| Fuente | Uso en este avance | Acceso |
|---|---|---|
| Brandenburg, 1999, MP3 and AAC Explained | Arquitectura perceptual, banco híbrido, ventanas y lazos de cuantificación. | PDF del instituto del autor: https://www.iis.fraunhofer.de/content/dam/iis/de/doc/ame/conference/AES-17-Conference_mp3-and-AAC-explained_AES17.pdf |
| Huffman, 1952 | Código prefijo y minimización de longitud media. | Texto original en copia académica: https://pzs.dstu.dp.ua/ComputerGraphics/ic/bibl/huffman.pdf |
| Bristow-Johnson, Audio EQ Cookbook | Convención de biquad, parámetros de EQ y relación Q-S. | https://webaudio.github.io/Audio-EQ-Cookbook/audio-eq-cookbook.html |
| Mallat, 1989 | Análisis piramidal, aproximación/detalle y reconstrucción. | PDF del autor: https://www.di.ens.fr/stephane.mallat/papiers/MallatTheory89.pdf |
| InvenSense, INMP441, revisión 1.1, 2014 | Formato del micrófono y limitación de banda del filtro digital. | https://product.tdk.cn/system/files/dam/doc/product/sw_piezo/mic/mems-mic/data_sheet/inmp441.pdf |
| VLSI Solution, VS1003, versión 1.10 | Comprobación del contenedor WAV IMA mono de 256 bytes/505 muestras; no se incorpora ese chip al diseño. | Sección 9.4.3: https://vlsi.fi/fileadmin/datasheets/vs1003.pdf |
| Ayuda oficial de Prism | Importación ZIP y organización de archivos. No es bibliografía científica del informe. | https://help.openai.com/en/articles/20001050-troubleshooting-and-getting-help-in-prism |

## Referencias normativas o especializadas pendientes de lectura completa

- ISO/IEC 11172-3: se verificó su ficha oficial, no se obtuvo el texto íntegro. Las ecuaciones normativas usadas en este avance provienen de la guía suministrada. No se han inventado ni transcrito tablas de la norma.
- Princen y Bradley, 1986: identificado por la guía y ficha bibliográfica; el acceso al artículo completo no se completó. La formulación TDAC/Princen-Bradley del avance se apoya en la guía. El miércoles 21 se derivaron la normalización y las condiciones de transición a partir de las ecuaciones de la guía, con sumas de cosenos y comprobación matricial; no se afirma haber leído el artículo completo.
- Donoho, 1995: artículo identificado y registro de un informe técnico de 1992 localizado en Stanford; no se confunden ambas fechas/versiones. La fórmula de umbralado del avance se cita a la guía. La lectura del trabajo completo se realizará para P13(d).
- ITU-R BS.1534: se localizó la referencia oficial. Antes de cerrar el protocolo MUSHRA se revisarán las cláusulas pertinentes; hoy se conserva la versión simplificada que exige el curso.
- esp-dsp y Helix: falta conocer la revisión que usa Manuel antes de describir su código fuente.

Las referencias de documentos internos respaldan requisitos del curso y decisiones del grupo; las fuentes técnicas respaldan mecanismos. La lista de 39-40 referencias de la guía no se copia como si todas hubieran sido consultadas.


## Fuentes añadidas el miércoles 21

| Fuente primaria | Uso y límite de la consulta |
|---|---|
| Joseph H. Rothweiler, Polyphase Quadrature Filters, https://www.rothweiler.us/j/polyphase.html | Página del autor: distinción entre PQMF casi perfecto y bancos posteriores de reconstrucción perfecta. No se trasladan cifras genéricas de rechazo al banco del grupo. |
| Rhona P. Hellman, 1972, Asymmetry of masking between noise and tone, Perception & Psychophysics 11(3), 241–246, https://doi.org/10.3758/BF03206257 | Resumen editorial consultado en Springer. Respalda la asimetría entre tono y ruido; no se afirma haber consultado el artículo completo ni derivado de él los valores exactos 29 y 6 dB. Esos parámetros provienen de la guía. |

Las demostraciones algebraicas son elaboración propia sobre la formulación suministrada. Las cifras de las tablas se calculan con las fórmulas identificadas; no se presentan como resultados del hardware ni del codificador.

## Consulta para el jueves 22

- Guía limpia, páginas 6–7 y 9–10: P4–P7. Se conservan todas las exigencias de implementación y pruebas.
- Huffman (1952): fundamento de la minimización. La demostración de intercambio y los ejemplos son elaboración propia. No se han copiado tablas ISO.
- RFC 3119, Ross Finlayson (2001), secciones 1–2: https://www.rfc-editor.org/rfc/rfc3119.html. Distingue trama física y datos lógicos y define el retroceso excluyendo cabeceras/CRC/información lateral. El ejemplo contable de cinco tramas es propio.
- Código fuente oficial FFmpeg 7.1: https://ffmpeg.org/doxygen/7.1/mpegaudiodec__template_8c_source.html. Función mp_decode_layer3, líneas de código 1217–1242: MPEG-1 lee main_data_begin con 9 bits; mono tiene 17 bytes de información lateral. Consulta estructural, no uso de su codificador en lugar del propio.
- Brandenburg (1999), apartado 5.5.2: límite de la SNR como predictor perceptual. El contraejemplo numérico de dos bandas es propio y no es una prueba de escucha.
- INMP441 Rev. 1.1: tablas 1 y 3; sensibilidad en páginas 10–13; filtro digital en página 13. Datos publicados y cálculos de muestreo distinguidos. La figura creada muestra límites, no reproduce ni digitaliza la curva típica de la hoja. El documento declara entrada máxima de pico, no un AOP al 10% de THD.

La precisión de P4(a) procede de las ecuaciones entregadas: el desplazamiento constante no es universalmente óptimo para todas las escalas laplacianas. Se documentan las condiciones y un contraejemplo sin cambiar la fórmula exigida.


## Actualización documental del bloque hasta el 22

Se revalidó DS-INMP441-00 revisión 1.1 en la URL oficial https://product.tdk.com/system/files/dam/doc/product/sw_piezo/mic/mems-mic/data_sheet/inmp441.pdf (pp. 4–5 y 13). No se cambia el fundamento ni se declara una medición nueva. Para datos del códec se usan exclusivamente los TXT, CSV, MAT, WAV, MP3 y scripts suministrados, con precedencia de registros frente a notas orientativas. No se obtuvo una revisión Git de dist10.
