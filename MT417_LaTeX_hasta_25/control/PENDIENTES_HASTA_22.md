> Registro histórico del jueves. Estado vigente: ACTUALIZACION_HASTA_24.md y ARCHIVOS_FALTANTES_MT417.md.

# Pendientes y límites de evidencia — alcance hasta el jueves 22

No confundir falta de evidencia con ausencia de implementación. Este estado sustituye los pendientes históricos.

| Punto | Estado / evidencia faltante | Responsable |
|---|---|---|
| P1--P3: tablas | Integrados código, cifras y figuras. Falta revisión exacta de dist10 y registro persistente de validar_tablas.m. No se certifica identidad con las tablas ISO sin esa trazabilidad. | Manuel |
| P2: convenciones | Rango c identificado; declaradas la predicción del tercer corto, las memorias iniciales y PE >= 1800. SPL es una escala convencional, no calibración. | Manuel / Braulio |
| P4(b): búsqueda | Se recibieron promedios; falta guardar las diferencias de global_gain entre búsquedas que el script imprime. | Manuel |
| P4(d): redundancia | Tabla recibida solo para palabras Huffman de magnitudes truncadas; faltan signos/linbits y el alfabeto completo para evaluar el costo total. | Manuel |
| P5(d): escucha | Hay WAV, semilla 5, 609736 bits elegibles y 6/61 cambios según código. Los chasquidos son observación atribuida a Manuel; faltan escucha formal y posiciones alteradas guardadas. | Manuel / Braulio |
| P6(d,e): percepción | Hay estímulos y métricas LAME; no hay respuestas de cinco oyentes, medias ni intervalos. MUSHRA no se ejecutó ni se simuló. | Braulio; fase posterior |
| P6(f): perfil | Hay barras y factores, pero no perfil crudo ni CPU/SO; faltan versiones originales de FFmpeg/LAME. Los tiempos de PC no validan ESP32. | Manuel |
| Reproducibilidad | MATLAB/Octave no disponibles aquí. Falta ejecución completa desde otra carpeta y controles MATLAB de los cuadernos. Las 101 comprobaciones actuales son documentales/binarias. | Manuel / Braulio |
| P7(b--d) | Sin barrido acústico identificado con nivel/distancia, silencio de 10 s para Welch A ni registro I2S específico. Los WAV genéricos no acreditan esos ensayos. Falta el README de mediciones. | Erick / Manuel |
| Contrato | Contrato idéntico al recibido. DECISIONES.md mueve SEL de GPIO0 a GPIO16; falta aprobación conjunta documentada. La caracterización a 48 kHz es propuesta, no medición. | Los tres |
| Portada y cierre | Faltan grupo, códigos, apellidos de Manuel/Erick y fecha oficial. Resumen final, discusión, conclusiones, costos y manual quedan para el cierre previsto. | Grupo |
| Viernes en adelante | P8--P13 sin nuevos desarrollos ni inserción de resultados; los archivos ya recibidos se preservan íntegros en proyecto/. | Fuera de alcance |
