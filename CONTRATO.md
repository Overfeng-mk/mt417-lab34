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

## Cambios respecto del contrato

El contrato no se reescribe; cada cambio queda registrado aquí con su justificación. Los marcados con «por confirmar»
se avisaron al grupo y falta que Erick y Braulio los den por aceptados.

| Fecha | Cambio | Motivo | Detalle | Estado |
| --- | --- | --- | --- | --- |
| 21/10 | Pulsador SEL en GPIO16 en vez de GPIO0 | La DevKit V1 de 30 pines no saca el GPIO0; el GPIO16 queda libre sin PSRAM | `DECISIONES.md` punto 13 | Por confirmar |
| 22/10 | High-shelf de agudos a 0.4 fs (6.4 kHz) solo en el modo wavelet (16 kHz); a 32 y 44.1 kHz sigue en 8 kHz | A 16 kHz, 8 kHz cae en Nyquist y el shelf degenera en H = 1 (P9b) | `DECISIONES.md` punto 4 | Por confirmar |
| 23/10 | Montaje final en placa perforada de 12 × 18 cm en vez de PCB fabricada | No se fabricó la PCB a tiempo; la guía acepta placa perforada con criterio equivalente | `hardware/perfboard.md`, `hardware/esquematico.pdf` | Por confirmar |
| 25/10 | Potenciómetros con calibración propia (polinomio de grado 3) en vez de la de fábrica | Error de 19 mV contra 169 mV en el ajuste (P9e) | `parte2_firmware/main/potenciometros.c`, `p9e_adc.m` | **Revertido el 31/10**: la validación de Erick con 15 puntos nuevos dio 137 mV de error máximo con el polinomio y 47 mV con la de fábrica. El firmware vuelve a la calibración de fábrica |

