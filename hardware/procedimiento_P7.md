# Mediciones del Problema 7 (para Erick)

Firmware: el de `parte2_firmware` (fs = 32 kHz). Herramientas en `parte2_firmware/herramientas`.
En MATLAB, `addpath` de esa carpeta y reemplazar `"COM4"` por el puerto del ESP32. Cerrar antes el monitor de VS Code. Más detalles en `GUIA_USO.md`.

## P7(c): respuesta del micrófono con tonos de 100 Hz a 8 kHz

1. Colocar un parlante de referencia (celular o parlante bluetooth) a 30 cm del micrófono,
   en una habitación silenciosa. No mover nada durante la prueba.
2. Generar en el celular cada tono: 100, 200, 500, 1000, 2000, 4000, 6000 y 8000 Hz
   (una app de generador de tonos sirve), siempre con el mismo volumen.
3. Para cada tono:
   - medir el nivel con la app de sonómetro junto al micrófono y anotarlo en dB SPL;
   - grabar 1 s: `esp32_captura("COM4", 1, "P7c_tono_1000")` (cambiar el número; sin PSRAM la captura máxima es ~1.4 s).
4. Anotar todos los niveles en `datos/mediciones/P7c_niveles.csv` con columnas `frecuencia_hz,nivel_dBSPL`.

## P7(d): ruido en silencio

1. Misma habitación, sin ninguna fuente de sonido, ventanas cerradas.
2. Grabar unos 10 s en 8 tramos a 48 kHz: `esp32_capturas("COM4", 48000, 8, 1.3, "P7d_silencio_48k")`.
3. Anotar en `datos/mediciones/README.md` la hora y cualquier ruido presente (refrigeradora, tráfico).

## Al terminar

Subir los WAV y el CSV a `datos/mediciones/` en el repositorio. Manuel corre el análisis en MATLAB.
