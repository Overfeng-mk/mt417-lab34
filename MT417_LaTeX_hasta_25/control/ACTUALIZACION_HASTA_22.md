> Registro histórico del jueves. Estado vigente: ACTUALIZACION_HASTA_24.md y ARCHIVOS_FALTANTES_MT417.md.

# Actualización del informe — alcance hasta el jueves 22

## Apertura verificada

- ZIP del proyecto: prueba de integridad sin errores.
- RAR del avance: 52 archivos extraídos y legibles.
- Guía y división: ambos PDF abiertos y texto extraído.
- El contrato de Prism y el del ZIP son idénticos; se conserva sin modificación.

## Integración

1. P1: código, costos, rechazo/transición/solapamiento, fugas, retardo y reconstrucción.
2. P2: rango de impredictibilidad, dispersión, umbrales, SMR/xmin, PE/estados y figuras para tres señales; declaradas convenciones y diferencias del código.
3. P3: TDAC, normalización, inversión, mariposas, retardo híbrido y preeco. Se distingue 0.404254 dB en 10 ms de 4.78965 dB en la ventana secundaria.
4. P4: ensayo laplaciano recibido junto al anterior apoyo independiente; búsquedas, lazo externo, regiones, tabla de redundancia, scfsi y reserva con PE.
5. P5: cabecera y CRC opcional omitido; padding real; decodificador/interoperabilidad; corrupción con semilla y número fijo de posiciones. Se conserva la atribución de observaciones de escucha.
6. P6: tabla completa de doce condiciones, métricas y definiciones, espectrogramas, indicadores, LAME y perfil; limitaciones perceptuales y de entorno identificadas.
7. P7(a): hoja de datos y justificación preservadas, banda digital de 13.536 kHz a 32 kHz; ensayos físicos no sustituidos por especificaciones.

Las derivaciones didácticas completas se preservan en G/H. Se incorporan todos los archivos MATLAB de la Parte I como listings y todas las figuras P1–P6 recibidas. P8–P13 no se desarrollan; sus archivos existentes quedan en la instantánea sin alteración. MUSHRA y cierre global no se ejecutan.

## Correcciones de interpretación

- Valores oficiales frente a aproximaciones de las notas: fugas P1, SNR P5 y factores temporales P6.
- P2.txt calcula separación de centros en Bark, no ancho exacto de partición.
- No se comparan 29/6 dB del modelo con SPL físico sin una convención declarada.
- Redundancia P4: palabras Huffman; excluir signos/linbits impide llamarla costo total.
- P5: 185/192 tramas con padding no es la fracción asintótica; diferencias finitas explicadas.
- BER del script: número fijo de posiciones sin reemplazo, no Bernoulli por bit.
- NMR media negativa no prueba cumplimiento en todas las bandas ni superioridad audible.
- Tiempos del PC no validan ejecución en ESP32.

## Verificación y límites

101 controles documentales/binarios satisfactorios, con FFmpeg únicamente como verificador. Compilación principal y cuadernos sin referencias indefinidas ni cajas desbordadas. No hay una nueva ejecución MATLAB, medición física, escucha con oyentes ni cambio remoto de archivos. Registro detallado en verificacion_actualizacion/; pendientes en PENDIENTES_HASTA_22.md.
