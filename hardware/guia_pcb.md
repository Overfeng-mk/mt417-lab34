# Esquemático en EasyEDA y montaje

El montaje final es en **perfboard de 12 × 18 cm** (46 × 65 agujeros) con los módulos enchufados y
cableado punto a punto por debajo, dentro del gabinete que diseña Erick. La distribución y la lista de cables están en
`perfboard.md` y `montaje.html` (sección «Datos para el gabinete» con las medidas). Los STL de `gabinete/` eran para una
placa de 9 × 15 cm y quedaron obsoletos (el gabinete nuevo de Erick está en la rama `erick/gabinete-v2`).

**El esquemático vigente es `esquematico.html` / `esquematico.pdf` (revisión B, 23/10)**, con las referencias
de `perfboard.md`. Donde esta guía (escrita para la PCB que no se fabricó) difiera de esos dos archivos, mandan
ellos: por ejemplo, en la perfboard no hay 10 µF junto a la ESP32 y C1 es de 470 µF 16 V.

Las redes están en `conexiones.csv`. Todos los módulos van enchufados en tiras de espadines hembra
de 2.54 mm; la PCB lleva solo conectores, potenciómetros, condensadores y borneras. Los pulsadores son
de panel (agujero de 12 mm en el gabinete) y llegan a la PCB por cable.

## 1. Módulos comprados y orden de sus pines

Dibujar cada módulo como conector genérico (`Header-Female-2.54_1xN`) con los pines en este orden.
No usar símbolos de librería de "ESP32 DevKit" o "MAX98357": cada fabricante cambia el orden.

| Módulo | Conector | Orden de pines (de izquierda a derecha, con el módulo mirado de frente) |
| --- | --- | --- |
| ESP32 DevKit V1, 30 pines, USB-C, CP2102 | 2 × 1×15 | Con el USB a la izquierda. Fila de arriba: VIN, GND, D13, D12, D14, D27, D26, D25, D33, D32, D35, D34, VN, VP, EN. Fila de abajo: 3V3, GND, D15, D2, D4, RX2, TX2, D5, D18, D19, D21, RX0, TX0, D22, D23 |
| MAX98357A (HW-792, morado) | 1×7 | LRC, BCLK, DIN, GAIN, SD, GND, Vin. Salida al parlante: 2 agujeros arriba (− y +) |
| microSD (azul, con AMS1117 y 74HC125) | 1×6 | GND, VCC, MISO, MOSI, SCK, CS |
| INMP441 (redondo) | 2×3 en el módulo | Una fila SD, VDD, GND y la otra L/R, WS, SCK (copiar la serigrafía del reverso). En la placa va un 1×6 y el micrófono llega por cable |
| OLED 0.96" I2C | 1×4 | GND, VCC, SCL, SDA (en algunas VCC y GND van al revés: mirar la serigrafía) |
| PAM8403 con perilla (GF1002) | pads | Entrada R, G, L; alimentación 5 V (+, −); salidas Lout (−, +) y Rout (+, −). Confirmar con la serigrafía antes de soldar |
| Potenciómetros B10K de panel | 3 patas | Extremo, cursor, extremo. Se sueldan a la PCB y el eje sale por el panel |
| Pulsadores de panel 12 mm, NA (3) | 2 terminales | Uno a GND y otro al GPIO; a la PCB por un conector de 2 pines |
| Parlante 4 Ω 3 W, 50 mm | 2 terminales | Bornera de 2 vías |
| Jack DC-022B (5.5 × 2.1 mm) | 2 terminales | En la pared del gabinete; a la PCB por cable 22 AWG a una bornera de 2 vías |

**Medir con vernier antes de dibujar las huellas:** la distancia entre las dos filas de la ESP32 (centro a
centro; suele ser 25.4 mm, pero varía), la posición de los agujeros de fijación de cada módulo y la
separación entre patas de los potenciómetros (suele ser 5 mm).

## 2. Esquemático

1. Un símbolo por módulo según la tabla. Poner etiquetas de red (`Net Label`) con los nombres de
   `conexiones.csv` (MIC_SCK, AMP_BCLK, SD_CS…) en lugar de cables largos: el esquemático queda legible.
2. Símbolos de alimentación `+5V`, `+3V3` y `GND`.
3. Componentes que agrega la PCB:
   - 100 nF cerámico junto a cada conector: INMP441, MAX98357A, microSD y la entrada de los potenciómetros.
   - 100 nF del cursor de cada potenciómetro a GND (filtra la lectura del ADC).
   - 10 µF electrolítico en +5V junto a la microSD (C11) y junto al PAM8403 (C10).
   - 470 µF 16 V electrolítico (C1) y 100 nF (C2) en +5V junto al Vin del MAX98357A (el clase D toma picos de ~1 A).
   - 1 kΩ en serie entre GPIO25 y la entrada L del PAM8403.
4. Selector de parlante para la prueba P11(e): el parlante va a una bornera; al lado, dos conectores
   de 2 pines, uno con la salida del MAX98357A y otro con la Lout del PAM8403. Se mueve el cable del
   parlante de uno a otro. Las dos salidas son en puente: nunca a GND y nunca unidas entre sí.
5. Correr el chequeo de reglas eléctricas (`Design > Check ERC`) y anotar el designador y valor de cada
   componente (U1 ESP32, U2 MAX98357A, C1 100 nF…). Lo pide la guía.

## 3. Placa

No se rutea una PCB: la perfboard sigue `perfboard.md`. Si más adelante se manda a fabricar, valen estas reglas:
plano de GND en la cara inferior, +5V del amplificador de 1 a 1.5 mm directo desde la bornera, señales de 0.4 mm y las
líneas I²S del micrófono lejos de las salidas de los amplificadores.

## 4. Archivos para el repositorio

- `hardware/easyeda/`: proyecto exportado (`File > Export > EasyEDA` en formato `.json` o `.epro`).
- `hardware/esquematico.pdf` y `hardware/pcb.pdf` en vector (apéndice del informe).
- `hardware/gabinete/base.stl` y `tapa.stl` (generados por `generador/gabinete.py`).
- `hardware/lista_materiales.csv` con precios (la arma Erick a partir de la lista de compras).
