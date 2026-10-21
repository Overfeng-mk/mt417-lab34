# Contrato del grupo (MT417 Lab 3-4)

Decisiones fijas. Nadie las cambia sin avisar a los otros dos. Pásale este archivo a tu IA junto con la guía limpia.

| Tema | Decisión |
| --- | --- |
| Frecuencia de grabación | 32 kHz, mono |
| Reproducción MP3 | 44.1 kHz |
| Modo wavelet | 16 kHz |
| Ecualizador | Low-shelf 200 Hz, peaking 1 kHz, high-shelf 8 kHz; Q = 0.707; ±12 dB; 3 biquads IIR |
| Bloque de audio en el ESP32 | 256 muestras float32 en [−1, 1), mono |
| Firmware | ESP-IDF 5.x (extensión de VS Code); esp-dsp; Helix MP3 |
| Tareas | Núcleo 0: I²S RX, SD, interfaz. Núcleo 1: DSP. Colas entre tareas |
| Pines | Tabla 1 de la guía, igual en protoboard y PCB (`hardware/conexiones.csv`) |
| Hardware | Dos juegos idénticos: desarrollo (Manuel) y aparato final (Erick) |
| Notación | Símbolos de la guía y de la norma ISO/IEC 11172-3 |
| Señales de prueba | `datos/senales/tono.wav`, `musica.wav`, `transitorio.wav` (44.1 kHz, 16 bits, mono) |
| Mediciones crudas | `datos/mediciones/<problema>_<prueba>.wav` o `.csv`, descritas en `datos/mediciones/README.md` |
| Resultados | Figuras en `informe/figuras/figP<n>_<tema>.pdf`; números en `datos/resultados/P<n>.txt` |
| Figuras | PDF vectorial, título, ejes con unidades, leyenda si hay más de una curva, stem en secuencias cortas, eje log en frecuencia |
| Repositorio | Manuel: `parte1_mp3`, `parte2_firmware`. Erick: `hardware`, `datos/mediciones`. Braulio: `informe`. Una rama por persona y pull request a `main` |
