# Resultados adicionales de las mediciones del 29–30/10/2026

Revisión del 31/10. Reproducir desde la raíz del repositorio:

```bash
python3 informe/latex/codigo/revisar_erick31.py
```

Requiere Python 3, NumPy, SciPy y Matplotlib, además de las mediciones y mallas originales de Erick en las rutas del repositorio. El script no ejecuta firmware ni modifica capturas. Las fuentes SHA256, versiones y parámetros se registran en `resultados.json`.

- `P7c_tonos.csv`: amplitud y presencia de tonos. No utiliza la app no calibrada para corregir la respuesta.
- `P7d_tramos.csv`: duraciones y RMS. Welch/A integra 20 Hz–20 kHz; el resultado es parcial porque solo hay 5.675 s originales.
- `P9e_validacion_analisis.csv`: errores independientes por punto, sin reajuste.
- `P10b_voz.csv`: predictor de ambas grabaciones. `voz_referencia_ima.wav` es una nueva codificación de `datos/grabaciones/voz.wav` y sirve para compararla contra esa misma referencia.
- `P11e_armonicos.csv`: estimación acústica Hann, bandas ±5 Hz, armónicos hasta Nyquist. No es SNR intrínseca del DAC.
- `P12c_modos.csv`, `P12c_tareas.csv`, `P12d_ciclos.csv`: extracción numérica de registros. “RAM” es espera; se conservan las 291 pérdidas de entrada.
- `P13c_energias_corregidas.csv`: potencia lineal multiplicada por N_j/2 antes de calcular fracciones de energía. Veinte tramas observadas, no toda la canción.
- `P13d_voz.csv`, `escucha_voz/`: ensayo con ruido añadido conocido a una grabación que ya contiene ambiente. NumPy PCG64, semilla 7; no representa la secuencia MATLAB. Los cuatro WAV comparten una misma ganancia para la escucha.
- `verificacion_algoritmos.json`: contraste independiente del codificador IMA con el archivo MATLAB y de las dos decodificaciones de voz con FFmpeg.
- `gabinete_dimensiones.csv`: extensiones de las mallas; unidades interpretadas en mm. Dos caras por arista no certifica ajuste, autointersecciones ni montaje físico.

Las figuras correspondientes se guardan en `informe/figuras/figE31_*.pdf`. Los resultados anteriores P1–P13 no se sobrescriben. Al ejecutar nuevamente `main_parte2.m` deben identificarse los ensayos y regenerarse coherentemente sus tablas y figuras; no se deben mezclar columnas de corridas distintas.
