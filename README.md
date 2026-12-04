# MT417 · Codificación del MP3 y sistema embebido de audio

Laboratorios 3 y 4 de Procesamiento Digital de Señales, Universidad Nacional de Ingeniería. El informe y los anexos se distribuyen como dos PDF. Guardar ambos en una misma carpeta para seguir las referencias cruzadas.

## Organización del proyecto

| Carpeta | Contenido |
|---|---|
| parte1_mp3 | Codificador, decodificador y evaluación en MATLAB |
| parte2_firmware | Firmware ESP-IDF, módulos DSP y rutinas de análisis |
| hardware | Esquemático, diseño de placa perforada, gabinete y materiales |
| datos | Señales, capturas, tablas de resultados y modelos |
| informe/latex | Fuentes del informe y de los anexos |
| informe/apendices e informe/figuras | Listados y material gráfico utilizado en los PDF |

Para compilar ambos PDF, ejecutar `python3 informe/latex/compilar.py` con TeX Live, latexmk, pdfLaTeX y BibTeX. Los archivos se generan en `informe/`. La Parte I se ejecuta desde MATLAB con `parte1_mp3/main_parte1.m`. El firmware se compila desde `parte2_firmware/`, según su README. `CONTRATO.md` reúne los parámetros acordados y `GUIA_USO.md` describe el uso del aparato.

Los puntajes y el equipo de las cinco sesiones MUSHRA se consignan en `datos/mediciones/`. Las magnitudes de nivel de los estímulos P6 se conservan en `datos/resultados/P6_niveles_estimulos.csv`. Los instantes de consulta del video entregado por separado aparecen en el último apéndice.

Repositorio del grupo: https://github.com/Overfeng-mk/mt417-lab34
