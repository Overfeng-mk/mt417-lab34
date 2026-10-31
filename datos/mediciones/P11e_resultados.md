# P11(e): MAX98357A y DAC interno con PAM8403

30 de octubre de 2026. Capturas acústicas terminadas y archivos reabiertos en la laptop.

El par seleccionado tiene una diferencia RMS de **-0.342 dB (MAX − PAM)**. Ambos archivos contienen un segundo de audio real del micrófono: PCM16 mono, 32 000 muestras a 32 kHz, 64 044 bytes y ninguna muestra en el límite digital.

| Toma | Archivo | Fundamental estimada | RMS | Armónicos/fundamental, estimación acústica |
|---|---|---:|---:|---:|
| DAC interno + PAM8403, perilla a aproximadamente un cuarto | P11e_dac.wav | 925.224 Hz | -50.519 dBFS | 0.552 % |
| MAX98357A, nivel ajustado por comando | P11e_max_igualado.wav | 924.975 Hz | -50.861 dBFS | 3.723 % |
| Referencia MAX original, a mayor nivel; fuera del par igualado | P11e_max.wav | 999.996 Hz | -31.878 dBFS | 1.101 % |

dBFS expresa el nivel digital respecto del máximo del archivo; no es dB SPL del sonómetro.

El comando `dac 1000` produjo aproximadamente 925 Hz. Para la comparación adicional se solicitó `tono 925 -18.269` al MAX; se conservaron los dos intentos de ajuste y sus registros de comandos. La referencia original del MAX a 1000 Hz y −6 dBFS permanece intacta.

En las tomas del PAM casi al máximo y a la mitad, la relación armónicos/fundamental estimada fue de 47.34 % y 23.49 %. Al bajar la perilla se redujo mucho ese contenido armónico. Los cuatro intentos se conservaron.

En el par final, la captura del PAM presentó una relación armónica menor que la del MAX. **Este resultado describe estas dos capturas de la cadena completa**; no demuestra que el DAC interno sea mejor en general ni identifica por separado la distorsión del DAC, amplificador, parlante o micrófono.

## Condiciones y límites

- Alimentación por USB de la laptop, según la preparación confirmada por Erick.
- Se pidió mantener quietos el micrófono y el parlante; no se midió la distancia ni se verificó independientemente su posición tras el cambio de cables.
- Una toma final de un segundo por ruta, a nivel bajo: el ambiente y el ruido afectan los resultados. No se obtiene la SNR eléctrica intrínseca del DAC con este montaje.
- FFT con ventana Hann; fundamental por interpolación de log-potencia; suma de potencia en bandas de ±5 Hz alrededor de los armónicos hasta Nyquist, dividida por la de la fundamental, y raíz cuadrada. Es una estimación acústica.
- Erick confirmó devolver el parlante al MAX y reconectar el USB. La captura posterior contiene el tono solicitado al MAX.

![Espectros del par final](P11e_espectros.png)

La verificación completa de formatos, niveles, frecuencias y SHA256 está en `P11e_verificacion_final.json`. SHA256 es una huella del contenido que permite comprobar que los archivos no cambiaron. Las copias seleccionadas son idénticas a sus capturas de origen.
