# Perfboard 9 × 15 cm (34 × 52 agujeros)

Generado por `generador/gen_perfboard.py` desde `generador/perfboard.py`, que además verifica que cada red quede
unida y sin cortos. Los diagramas (cara de componentes y vista por debajo) están en `montaje.html`.

Columnas 1 a 52 de izquierda a derecha y filas 1 a 34 de arriba abajo, mirando la cara de componentes con el USB-C de
la ESP32 a la izquierda. Bus de tierra: alambre desnudo por debajo en la fila 31, columnas 2 a 50.

## Componentes

| Ref. | Componente | Agujeros (col,fila) |
| --- | --- | --- |
| U1 | ESP32 DevKit V1 (30 pines) en 2 tiras hembra 1x15 | 2,5=VIN 3,5=GND 4,5=D13 5,5=D12 6,5=D14 7,5=D27 8,5=D26 9,5=D25 10,5=D33 11,5=D32 12,5=D35 13,5=D34 14,5=VN 15,5=VP 16,5=EN 2,15=3V3 3,15=GND 4,15=D15 5,15=D2 6,15=D4 7,15=RX2 8,15=TX2 9,15=D5 10,15=D18 11,15=D19 12,15=D21 13,15=RX0 14,15=TX0 15,15=D22 16,15=D23 |
| U2 | MAX98357A en tira hembra 1x7 (queda parado) | 26,5=LRC 27,5=BCLK 28,5=DIN 29,5=GAIN 30,5=SD 31,5=GND 32,5=Vin |
| J8 | Parlante desde el MAX98357A: espadines macho 1x2 | 35,5=+ 36,5=- |
| TB1 | Bornera 2 vías 5.08 mm: entrada de 5 V | 47,5=+5V 49,5=GND |
| C1 | 470 uF 16 V electrolítico | 34,9=+ 34,11=- |
| C2 | 100 nF cerámico, por debajo entre GND y Vin del MAX | 31,5 32,5 |
| J9 | PAM8403: espadines macho 1x4 | 42,10=+5V 43,10=GND 44,10=AUD 45,10=GND |
| C10 | 10 uF electrolítico (5 V del PAM8403) | 42,12=+ 43,12=- |
| R1 | 1 kohm 1/4 W (salida del DAC) | 38,14 42,14 |
| J3 | Micrófono INMP441: espadines macho 1x6 | 3,28=3V3 4,28=GND 5,28=SCK 6,28=WS 7,28=SD 8,28=L/R |
| J4 | Potenciómetros: espadines macho 1x5 | 11,28=3V3 12,28=GND 13,28=GRA 14,28=MED 15,28=AGU |
| J5 | Pulsadores: espadines macho 1x4 | 18,28=GND 19,28=MOD 20,28=ACC 21,28=SEL |
| J6 | OLED 0.96": espadines macho 1x4 | 24,28=GND 25,28=VCC 26,28=SCL 27,28=SDA |
| J7 | Módulo microSD: espadines macho 1x6 | 30,28=GND 31,28=VCC 32,28=MISO 33,28=MOSI 34,28=SCK 35,28=CS |
| C3 | 100 nF (3V3 del micrófono) | 3,29 3,31 |
| C4 | 100 nF (3V3 de los potenciómetros) | 11,29 11,31 |
| C5 | 100 nF (3V3 de la OLED) | 25,29 25,31 |
| C6 | 100 nF (5 V de la microSD) | 31,29 31,31 |
| C7 | 100 nF (cursor graves) | 13,29 13,31 |
| C8 | 100 nF (cursor medios) | 14,29 14,31 |
| C9 | 100 nF (cursor agudos) | 15,29 15,31 |
| C11 | 10 uF electrolítico (5 V de la microSD) | 31,25=+ 30,25=- |

## Uniones por debajo (52)

| # | Red | Tipo | Desde (col,fila) | Hasta (col,fila) | Nota |
| --- | --- | --- | --- | --- | --- |
| 1 | +5V | cable 22 AWG | 47,5 | 34,9 | TB1 + a C1 + |
| 2 | +5V | cable 22 AWG | 34,9 | 32,5 | C1 + a Vin del MAX98357A |
| 3 | GND | cable 22 AWG | 49,5 | 34,11 | TB1 GND a C1 - |
| 4 | GND | cable 22 AWG | 34,11 | 31,5 | C1 - a GND del MAX98357A |
| 5 | GND | cable 22 AWG | 49,5 | 50,31 | TB1 GND al extremo del bus de GND |
| 6 | +5V | alambre aislado | 47,5 | 2,5 | 5 V a VIN de la ESP32 |
| 7 | +5V | alambre aislado | 47,5 | 42,10 | 5 V al PAM8403 |
| 8 | +5V | alambre aislado | 34,9 | 31,28 | 5 V a la microSD |
| 9 | GND | alambre aislado | 3,5 | 3,15 | une los dos GND de la ESP32 |
| 10 | GND | alambre aislado | 3,15 | 3,31 | GND de la ESP32 al bus |
| 11 | GND | alambre aislado | 43,10 | 45,10 | une los dos GND de J9  |
| 12 | GND | alambre aislado | 45,10 | 49,5 | GND de J9 a TB1 |
| 13 | +3V3 | alambre aislado | 2,15 | 3,28 | 3V3 al micrófono |
| 14 | +3V3 | alambre aislado | 3,28 | 11,28 | 3V3 a los potenciómetros |
| 15 | +3V3 | alambre aislado | 11,28 | 25,28 | 3V3 a la OLED |
| 16 | MIC_SCK | alambre aislado | 11,5 | 5,28 |  |
| 17 | MIC_WS | alambre aislado | 10,5 | 6,28 |  |
| 18 | MIC_SD | alambre aislado | 12,5 | 7,28 |  |
| 19 | AMP_BCLK | alambre aislado | 7,5 | 27,5 |  |
| 20 | AMP_LRC | alambre aislado | 8,5 | 26,5 |  |
| 21 | AMP_DIN | alambre aislado | 4,5 | 28,5 |  |
| 22 | DAC | alambre aislado | 9,5 | 38,14 | GPIO25 a R1 |
| 23 | DAC_R | alambre aislado | 42,14 | 44,10 | R1 a la entrada del PAM8403 |
| 24 | POT_GRAVES | alambre aislado | 13,5 | 13,28 |  |
| 25 | POT_MEDIOS | alambre aislado | 15,5 | 14,28 | VP = GPIO36 |
| 26 | POT_AGUDOS | alambre aislado | 14,5 | 15,28 | VN = GPIO39 |
| 27 | BTN_MODO | alambre aislado | 6,15 | 19,28 |  |
| 28 | BTN_ACCION | alambre aislado | 6,5 | 20,28 |  |
| 29 | BTN_SEL | alambre aislado | 7,15 | 21,28 | RX2 = GPIO16 |
| 30 | OLED_SCL | alambre aislado | 15,15 | 26,28 |  |
| 31 | OLED_SDA | alambre aislado | 12,15 | 27,28 |  |
| 32 | SD_MISO | alambre aislado | 11,15 | 32,28 |  |
| 33 | SD_MOSI | alambre aislado | 16,15 | 33,28 |  |
| 34 | SD_SCK | alambre aislado | 10,15 | 34,28 |  |
| 35 | SD_CS | alambre aislado | 9,15 | 35,28 |  |
| 36 | GND | puente corto | 4,28 | 4,31 | J3 GND al bus |
| 37 | GND | puente corto | 8,28 | 8,31 | L/R del micrófono a GND (canal izquierdo) |
| 38 | GND | puente corto | 12,28 | 12,31 | J4 GND al bus |
| 39 | GND | puente corto | 18,28 | 18,31 | J5 GND al bus |
| 40 | GND | puente corto | 24,28 | 24,31 | J6 GND al bus |
| 41 | GND | puente corto | 30,28 | 30,31 | J7 GND al bus |
| 42 | +3V3 | puente corto | 3,28 | 3,29 | C3 a 3V3 de J3 |
| 43 | +3V3 | puente corto | 11,28 | 11,29 | C4 a 3V3 de J4 |
| 44 | +3V3 | puente corto | 25,28 | 25,29 | C5 a VCC de J6 |
| 45 | +5V | puente corto | 31,28 | 31,29 | C6 a VCC de J7 |
| 46 | POT_GRAVES | puente corto | 13,28 | 13,29 | C7 al cursor |
| 47 | POT_MEDIOS | puente corto | 14,28 | 14,29 | C8 al cursor |
| 48 | POT_AGUDOS | puente corto | 15,28 | 15,29 | C9 al cursor |
| 49 | +5V | puente corto | 31,25 | 31,28 | C11 + a VCC de J7 (por las filas 26 y 27) |
| 50 | GND | puente corto | 30,25 | 30,28 | C11 - a GND de J7 (por las filas 26 y 27) |
| 51 | +5V | puente corto | 42,12 | 42,10 | C10 + a +5V de J9 (por la fila 11) |
| 52 | GND | puente corto | 43,12 | 43,10 | C10 - a GND de J9 (por la fila 11) |

## Cables a la tapa (Dupont hembra-hembra)

| Conector | Va a | Cómo |
| --- | --- | --- |
| J3 | INMP441 | 6 cables: 3V3-VDD, GND-GND, SCK-SCK, WS-WS, SD-SD, L/R-L/R. Soldar espadines macho al micrófono |
| J4 | Potenciómetros | 5 cables. En la tapa: 3V3 y GND encadenados entre los tres. Mirando el eje de frente con las patas abajo: izquierda GND, centro cursor, derecha 3V3 (así el giro horario sube la ganancia) |
| J5 | Pulsadores | 4 cables: GND encadenado a una pata de cada pulsador; MOD, ACC y SEL a la otra pata |
| J6 | OLED | 4 cables: revisar el orden impreso en la OLED (GND VCC SCL SDA o VCC GND SCL SDA) y cruzar los dos primeros si hace falta |
| J7 | microSD | 6 cables en el mismo orden que el módulo: GND VCC MISO MOSI SCK CS |
| J9 | PAM8403 | +5V al + de alimentación, GND al -, AUD a la entrada L, GND a la entrada G |
| J8 o PAM Lout | Parlante | El parlante con 2 cables y conector hembra de 2 vías: en J8 suena el MAX98357A, en Lout del PAM8403 suena el DAC interno (P11e). Nunca conectar las dos salidas juntas |
