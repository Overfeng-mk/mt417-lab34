# Perfboard de 12 × 18 cm (46 × 65 agujeros)

Generado por `generador/gen_perfboard.py` desde `generador/perfboard.py`, que además verifica que cada red quede
unida y sin cortos. Los diagramas (cara de componentes y vista por debajo) están en `montaje.html`.

Columnas 1 a 65 de izquierda a derecha y filas 1 a 46 de arriba abajo, mirando la cara de componentes con
el USB-C de la ESP32 a la izquierda. Bus de tierra: alambre desnudo por debajo en la fila 37, columnas 2 a 50.

## Componentes

| Ref. | Componente | Agujeros (col,fila) |
| --- | --- | --- |
| U1 | ESP32 DevKit V1 (30 pines) en 2 tiras hembra 1x15 | 2,11=VIN 3,11=GND 4,11=D13 5,11=D12 6,11=D14 7,11=D27 8,11=D26 9,11=D25 10,11=D33 11,11=D32 12,11=D35 13,11=D34 14,11=VN 15,11=VP 16,11=EN 2,21=3V3 3,21=GND 4,21=D15 5,21=D2 6,21=D4 7,21=RX2 8,21=TX2 9,21=D5 10,21=D18 11,21=D19 12,21=D21 13,21=RX0 14,21=TX0 15,21=D22 16,21=D23 |
| U2 | MAX98357A en tira hembra de 8 (usa 7; queda parado) | 26,11=LRC 27,11=BCLK 28,11=DIN 29,11=GAIN 30,11=SD 31,11=GND 32,11=Vin |
| J8 | Parlante: 2 puntos de soldadura (cables 22 AWG del MAX98357A y del parlante) | 35,11=+ 36,11=- |
| TB1 | Entrada de 5 V: 2 puntos donde se sueldan los cables 22 AWG del jack DC-022B | 47,11=+5V 49,11=GND |
| C1 | 470 uF 16 V electrolítico | 34,15=+ 34,17=- |
| C2 | 100 nF cerámico, por debajo entre GND y Vin del MAX | 31,11 32,11 |
| J9 | PAM8403: 4 puntos donde se sueldan sus cables | 42,16=PWR+ 43,16=PWR- 44,16=L 45,16=G |
| C10 | 10 uF electrolítico (5 V del PAM8403) | 42,18=+ 43,18=- |
| R1 | 1 kohm 1/4 W (salida del DAC) | 38,20 42,20 |
| J3 | Micrófono INMP441: 6 puntos donde se sueldan los cables Dupont | 3,34=3V3 4,34=GND 5,34=SCK 6,34=WS 7,34=SD 8,34=L/R |
| J4 | Potenciómetros: 5 puntos donde se sueldan sus cables | 11,34=3V3 12,34=GND 13,34=GRA 14,34=MED 15,34=AGU |
| J5 | Pulsadores: 4 puntos donde se sueldan sus cables | 18,34=GND 19,34=MOD 20,34=ACC 21,34=SEL |
| J6 | OLED 0.96": 4 puntos donde se sueldan los cables Dupont | 24,34=GND 25,34=VCC 26,34=SCL 27,34=SDA |
| J7 | Módulo microSD: 6 puntos en vertical, junto al módulo, donde se sueldan los cables Dupont | 46,27=GND 46,28=VCC 46,29=MISO 46,30=MOSI 46,31=SCK 46,32=CS |
| C3 | 100 nF (3V3 del micrófono) | 3,35 3,37 |
| C4 | 100 nF (3V3 de los potenciómetros) | 11,35 11,37 |
| C5 | 100 nF (3V3 de la OLED) | 25,35 25,37 |
| C6 | 100 nF (5 V de la microSD) | 44,28 44,27 |
| C7 | 100 nF (cursor graves) | 13,35 13,37 |
| C8 | 100 nF (cursor medios) | 14,35 14,37 |
| C9 | 100 nF (cursor agudos) | 15,35 15,37 |
| C11 | 10 uF electrolítico (5 V de la microSD) | 41,28=+ 41,27=- |

## Uniones por debajo

| # | Red | Tipo | Desde (col,fila) | Hasta (col,fila) | Nota |
| --- | --- | --- | --- | --- | --- |
| 1 | +5V | cable 22 AWG | 47,11 | 34,15 | TB1 + a C1 + |
| 2 | +5V | cable 22 AWG | 34,15 | 32,11 | C1 + a Vin del MAX98357A |
| 3 | GND | cable 22 AWG | 49,11 | 34,17 | TB1 GND a C1 - |
| 4 | GND | cable 22 AWG | 34,17 | 31,11 | C1 - a GND del MAX98357A |
| 5 | GND | cable 22 AWG | 49,11 | 50,37 | TB1 GND al extremo del bus de GND |
| 6 | +5V | alambre aislado | 47,11 | 2,11 | 5 V a VIN de la ESP32 |
| 7 | +5V | alambre aislado | 47,11 | 42,16 | 5 V al + de power del PAM8403 |
| 8 | +5V | alambre aislado | 47,11 | 46,28 | 5 V a la microSD |
| 9 | GND | alambre aislado | 3,11 | 3,21 | une los dos GND de la ESP32 |
| 10 | GND | alambre aislado | 3,21 | 3,37 | GND de la ESP32 al bus |
| 11 | GND | alambre aislado | 43,16 | 45,16 | une el - de power con la G de entrada |
| 12 | GND | alambre aislado | 45,16 | 49,11 | G de J9 a GND de TB1 |
| 13 | +3V3 | alambre aislado | 2,21 | 3,34 | 3V3 al micrófono |
| 14 | +3V3 | alambre aislado | 3,34 | 11,34 | 3V3 a los potenciómetros |
| 15 | +3V3 | alambre aislado | 11,34 | 25,34 | 3V3 a la OLED |
| 16 | MIC_SCK | alambre aislado | 11,11 | 5,34 |  |
| 17 | MIC_WS | alambre aislado | 10,11 | 6,34 |  |
| 18 | MIC_SD | alambre aislado | 12,11 | 7,34 |  |
| 19 | AMP_BCLK | alambre aislado | 7,11 | 27,11 |  |
| 20 | AMP_LRC | alambre aislado | 8,11 | 26,11 |  |
| 21 | AMP_DIN | alambre aislado | 4,11 | 28,11 |  |
| 22 | DAC | alambre aislado | 9,11 | 38,20 | GPIO25 a R1 |
| 23 | DAC_R | alambre aislado | 42,20 | 44,16 | R1 a la entrada L del PAM8403 |
| 24 | POT_GRAVES | alambre aislado | 13,11 | 13,34 |  |
| 25 | POT_MEDIOS | alambre aislado | 15,11 | 14,34 | VP = GPIO36 |
| 26 | POT_AGUDOS | alambre aislado | 14,11 | 15,34 | VN = GPIO39 |
| 27 | BTN_MODO | alambre aislado | 6,21 | 19,34 |  |
| 28 | BTN_ACCION | alambre aislado | 6,11 | 20,34 |  |
| 29 | BTN_SEL | alambre aislado | 7,21 | 21,34 | RX2 = GPIO16 |
| 30 | OLED_SCL | alambre aislado | 15,21 | 26,34 |  |
| 31 | OLED_SDA | alambre aislado | 12,21 | 27,34 |  |
| 32 | SD_MISO | alambre aislado | 11,21 | 46,29 |  |
| 33 | SD_MOSI | alambre aislado | 16,21 | 46,30 |  |
| 34 | SD_SCK | alambre aislado | 10,21 | 46,31 |  |
| 35 | SD_CS | alambre aislado | 9,21 | 46,32 |  |
| 36 | GND | puente corto | 4,34 | 4,37 | J3 GND al bus |
| 37 | GND | puente corto | 8,34 | 8,37 | L/R del micrófono a GND (canal izquierdo) |
| 38 | GND | puente corto | 12,34 | 12,37 | J4 GND al bus |
| 39 | GND | puente corto | 18,34 | 18,37 | J5 GND al bus |
| 40 | GND | puente corto | 24,34 | 24,37 | J6 GND al bus |
| 41 | GND | alambre aislado | 46,27 | 47,37 | J7 GND al extremo del bus |
| 42 | +3V3 | puente corto | 3,34 | 3,35 | C3 a 3V3 de J3 |
| 43 | +3V3 | puente corto | 11,34 | 11,35 | C4 a 3V3 de J4 |
| 44 | +3V3 | puente corto | 25,34 | 25,35 | C5 a VCC de J6 |
| 45 | +5V | puente corto | 44,28 | 46,28 | C6 a VCC de J7 |
| 46 | GND | puente corto | 44,27 | 46,27 | C6 a GND de J7 |
| 47 | POT_GRAVES | puente corto | 13,34 | 13,35 | C7 al cursor |
| 48 | POT_MEDIOS | puente corto | 14,34 | 14,35 | C8 al cursor |
| 49 | POT_AGUDOS | puente corto | 15,34 | 15,35 | C9 al cursor |
| 50 | +5V | puente corto | 41,28 | 44,28 | C11 + a C6 (por encima de 2 agujeros libres) |
| 51 | GND | puente corto | 41,27 | 44,27 | C11 - a C6 (por encima de 2 agujeros libres) |
| 52 | +5V | puente corto | 42,18 | 42,16 | C10 + al + de power (PWR+) de J9 (pasa por el agujero de en medio) |
| 53 | GND | puente corto | 43,18 | 43,16 | C10 - al - de power (PWR-) de J9 (pasa por el agujero de en medio) |

## Cables a la tapa

| Conector | Va a | Cómo |
| --- | --- | --- |
| J3 | INMP441 | 6 cables Dupont hembra-hembra cortados: el extremo cortado se suelda en J3 y el hembra se enchufa en los pines del micrófono (3V3-VDD, GND-GND, SCK-SCK, WS-WS, SD-SD, L/R-L/R) |
| J4 | Potenciómetros | 5 cables soldados en J4 y en las patas. En la tapa, 3V3 y GND encadenados entre los tres. Mirando el eje de frente con las patas abajo: izquierda GND, centro cursor, derecha 3V3 (así el giro horario sube la ganancia) |
| J5 | Pulsadores | 4 cables soldados en J5 y en los pulsadores: GND encadenado a una pata de cada uno; MOD, ACC y SEL a la otra pata |
| J6 | OLED | 4 cables Dupont hembra-hembra cortados: extremo cortado soldado en J6, hembra en los pines de la OLED (no se suelda a la placa: va pegada detrás de la ventana de la tapa). Revisar el orden impreso en la OLED (GND VCC SCL SDA o VCC GND SCL SDA) y cruzar los dos primeros si hace falta |
| J7 | microSD | 6 cables Dupont hembra-hembra cortados a unos 10 cm: extremo cortado soldado en J7, hembra en los pines doblados del módulo, en el mismo orden (GND VCC MISO MOSI SCK CS). El módulo va plano, con la ranura contra la pared derecha |
| J9 | PAM8403 | 4 cables soldados en J9 y en el PAM8403, cada uno a su pad del mismo nombre: PWR+ al + de power, PWR- al - de power, L a la entrada L y G a la entrada G. La entrada B y las salidas Rout quedan sin nada |
| J8 | Parlante | 2 cables 22 AWG de la salida del MAX98357A a J8 y otros 2 de J8 al parlante. Para la prueba P11(e) se pasan los 2 del parlante a la salida Lout del PAM8403 (nunca las dos salidas juntas) |
