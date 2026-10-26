# Para Braulio: estado del repositorio y qué cambiar en el informe (25/10, 19:20)

Manuel terminó su parte (código, firmware, perfboard y apéndices A, B y C). Esto resume qué hay, qué se corrigió hoy a partir de tu `ARCHIVOS_FALTANTES_MT417.md` y qué conviene ajustar en el LaTeX.

## 1. Dónde está cada cosa (fuente única)

| Qué | Dónde | Nota |
| --- | --- | --- |
| Números oficiales | `datos/resultados/P<n>.txt` (y los `.csv`) | Regenerados hoy 25/10 con `main_parte1` y `main_parte2` |
| Figuras | `informe/figuras/*.pdf` | Regeneradas hoy; varias cambiaron (sección 3) |
| Respuestas técnicas a tu lista | `informe/notas/resultados_hardware.md`, sección final | Latencia de P12b, memorias de P11c, subdesbordes, P9d, P9e, tasas |
| Explicación del código y el firmware | `informe/notas/explicacion_codigo_firmware.pdf` | Para la sustentación |
| Apéndices A, B y C listos | `informe/apendices/` (ver su `README.md`) | El código va dentro del `.tex`: no hace falta copiar el proyecto |
| Mediciones crudas y sus condiciones | `datos/mediciones/README.md` | Nuevo; lo pedía el contrato |
| Cambios respecto del contrato | `CONTRATO.md`, sección final | GPIO16, agudos a 6.4 kHz, perfboard, calibración del ADC |
| Reproducibilidad | `datos/resultados/reproducibilidad_main_parte1.txt` | `main_parte1` corrido desde otra carpeta: sin errores |
| Manual de uso | `GUIA_USO.md` | Base del apéndice F |

## 2. Organización del LaTeX en el repo

La guía pide la fuente LaTeX en `/informe`. Además, ahora mismo:
- `MT417_LaTeX_hasta_25/Proyecto/` es una **copia** de `datos/`, las señales y los MP3. Se queda vieja cada vez que Manuel regenera algo.
- El LaTeX busca `proyecto/` en minúscula, pero la carpeta es `Proyecto/`. En Overleaf y Linux eso **no compila**, porque distinguen mayúsculas.

**Propuesta:**
1. Mover la carpeta a `informe/latex/`: `git mv MT417_LaTeX_hasta_25 informe/latex`.
2. Borrar `informe/latex/Proyecto/` y `informe/latex/figuras/`, que son copias.
3. **Figuras:** en `preambulo.tex`, agregar `\graphicspath{{../figuras/}}` y, en `\figpendiente`, cambiar `figuras/#1` por `../figuras/#1` en las dos apariciones.
4. **Apéndices A, B y C:** reemplazar los `\lstinputlisting{proyecto/...}` por los de Manuel:
   - en el preámbulo, `\input{../apendices/apendices_preambulo}`;
   - en `07_apendices.tex`, las secciones de código y planos por `\input{../apendices/apendice_A}`, `\input{../apendices/apendice_B}` y `\input{../apendices/apendice_C}`.

   Si compilas en Overleaf, sube `informe/apendices/` y `informe/figuras/` y respeta las mismas rutas.
5. **Esquemático:** el vigente es `hardware/esquematico.pdf`, revisión B (23/10). El de tu carpeta es la revisión A: decía WROVER y SEL en GPIO0.

## 3. Qué cambió hoy en figuras y números

| Figura o archivo | Cambio | Qué revisar en el texto |
| --- | --- | --- |
| `figP9_respuesta.pdf` | **Error corregido**: la medida del ESP32 salía 12 dB abajo en graves y agudos por la preatenuación de P9c. Ahora se compensa | Diferencia medida − teórica: 0.14, 0.04 y 0.006 dB (`P9.txt`) |
| `figP8_predistorsion`, `figP8_fir_iir`, `figP8_esp32_respuesta` | Eje logarítmico y leyenda en cada panel | `P8e.txt` ahora incluye los errores: biquad 0.014 dB y −110 dB en el tiempo; FIR 0.33 dB y −140 dB en el tiempo |
| `figP1_subbandas` | Índice m sobre cada subbanda | — |
| `figP2_xmin` | `stem` en escala logarítmica | — |
| `figP4_reserva` | Título del panel de PE | `P4.txt`: motivos de parada del lazo externo (373 / 10 / 1); `P4b_busquedas.csv` |
| `figP6_espectrogramas`, `figP6_preeco` | Barra de color rotulada (\|STFT\| en dB, referencia 1) | — |
| `figP13_umbralado` | Eje vertical rotulado | Audios para la escucha en `datos/resultados/P13d_escucha/` |
| `figComparacion_tasa_distorsion` | Todas las tasas = archivo completo / duración (LAME ya no usa la tasa nominal; ADPCM incluye su cabecera) | Ya no es una "comparación con tasas no homogéneas" |
| Firmware P9e | El firmware aplica el polinomio de grado 3; `adc` muestra fábrica y polinomio | La validación con puntos nuevos la mide Erick (`P9e_validacion.csv`) |

Los tiempos de P6f cambian un poco en cada corrida (en la última, 0.49 y 2.03). Usa los de `P6.txt` e indica que dependen de la carga de la PC.

## 4. Texto que ya no aplica (quitar o actualizar)

- **Ya están hechos:**
  - "falta la ejecución completa desde otra carpeta" → se hizo; ver `reproducibilidad_main_parte1.txt`;
  - "46 × 64 frente a 46 × 65" → es 46 × 65, ya corregido en todos los documentos;
  - "falta README de mediciones" → existe;
  - "acuerdo SEL GPIO16 / agudos 6.4 kHz" → registrado en `CONTRATO.md`.
- **Frases de proceso en el informe:** "No se ejecutó MATLAB en este entorno", "No se recibió…", "código recibido", "instantánea" o "ZIP" describen cómo trabajaste tú, no el proyecto. En el informe final conviene hablar del sistema y sus resultados.
- **Secciones de control:** `20_revision_25`, `16_atlas_24`, `12_pendientes_evidencia` y los `\todo{}` son notas internas. Sugiero dejarlos fuera del PDF final (pueden seguir en `control/` si te sirven) y que el cuerpo siga la estructura de la sección 7 de la guía.
- **EasyEDA, Gerber, hash de dist10 y perfiles crudos:** la guía no los pide para una placa perforada. El esquemático vigente y la perfboard están documentados en `hardware/`.

## 5. Pendientes por persona

**Tú:**
1. **MUSHRA** con al menos 5 oyentes. Cada uno corre `p6d_mushra.m`, que guarda `datos/mediciones/P6d_mushra_<oyente>.csv` con las columnas `oyente, senal, condicion, puntaje`. Después, `p6d_mushra_resultados.m` genera la figura.
2. **Portada:** grupo, códigos y fecha oficial. Manuel: Manuel Ramos Rivera, 20221045A.
3. **Revisar que el cuerpo tenga ≤ 30 páginas**, sin contar los apéndices.

**Erick** (ver `GUIA_USO.md`, sección 8):
- Mediciones: P7c, P7d, voz para P10 y P13d, P9e de validación, P11c, P11d, P11e, P12b (eco ×4), P12c, P12d (30 min) y P13c.
- Fusionar su rama `erick/gabinete-v2` (STL del gabinete de 12 × 18).
- Fotos, video y la lista de materiales con costos.

Cuando Erick suba sus datos, Manuel corre `main_parte2.m` y aparecen las figuras de P7c, P7d y P11e en `informe/figuras/`.
