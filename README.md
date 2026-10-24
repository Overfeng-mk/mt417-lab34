# MT417 Lab 3-4: códec MP3 y sistema embebido de audio

Estructura pedida por la guía:

| Carpeta | Contenido |
| --- | --- |
| `parte1_mp3/` | Códec MP3 en MATLAB. `main_parte1.m` regenera todas las figuras y tablas |
| `parte1_mp3/codec/` | Bloques del códec (un archivo por bloque de la figura 1) |
| `parte1_mp3/analisis/` | Un script por problema (`p1_...`, `p2_...`, `p3_...`) y la validación de tablas |
| `parte1_mp3/tablas/` | Tablas normativas de ISO/IEC 11172-3 transcritas |
| `parte2_firmware/` | Firmware ESP-IDF del ESP32 y herramientas de captura en MATLAB |
| `hardware/` | Conexiones, guía de la PCB, procedimientos de medición, KiCad, materiales |
| `datos/` | Señales de prueba, mediciones crudas y resultados numéricos |
| `informe/` | Fuente LaTeX, figuras exportadas y notas por problema |

Decisiones del grupo: ver `CONTRATO.md`. Cómo usar el aparato y hacer las mediciones: ver `GUIA_USO.md`.

## Parte I

En MATLAB (R2021b o superior), desde cualquier carpeta:

```matlab
run('ruta/al/repo/parte1_mp3/main_parte1.m')
```

Las figuras quedan en `informe/figuras/` y los números en `datos/resultados/`.

## Parte II

- Firmware: ver `parte2_firmware/README.md`.
- MATLAB de los Problemas 8 y 9 (filtros y ecualizador): `run('ruta/al/repo/parte2_firmware/matlab/main_parte2.m')`.
  Requiere Signal Processing Toolbox.
