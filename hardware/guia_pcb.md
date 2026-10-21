# Guía de la PCB (base impresa en 3D con pistas de cinta de cobre)

Las conexiones completas están en `conexiones.csv`. Todos los módulos van montados en
conectores hembra; la placa solo lleva conectores, pulsadores, potenciómetros y condensadores.

## 1. Esquemático en KiCad

1. Crear el proyecto `hardware/mt417_audio` en KiCad.
2. Usar símbolos de conector genérico (`Conn_01xNN`) para cada módulo, con los pines en el
   mismo orden que tiene el módulo físico:
   - ESP32 DevKit: dos `Conn_01x19` (o el número de pines de su placa; contar antes de dibujar).
   - INMP441: `Conn_01x06`. MAX98357A: `Conn_01x07`. microSD: `Conn_01x06`. OLED: `Conn_01x04`.
   - Potenciómetros: símbolo `R_Potentiometer`. Pulsadores: `SW_Push`.
   - Condensadores de 100 nF junto a INMP441, MAX98357A y microSD; uno de 10 µF en la entrada de 5 V del amplificador.
3. Unir las redes según `conexiones.csv` y correr la verificación eléctrica (ERC).

## 2. Ruteo (una sola capa)

- Huellas: `PinSocket_1x..._P2.54mm_Vertical` para los módulos.
- Tamaño de placa sugerido: 100 mm × 80 mm.
- Ubicación:
  - Micrófono en un borde, lejos del parlante y del amplificador.
  - Amplificador en el borde opuesto, cerca de la salida al parlante.
  - microSD en el borde con acceso desde el gabinete.
  - Potenciómetros y pulsadores alineados en un lado para el panel.
- Anchos de pista (la cinta se corta a este ancho):
  - Alimentación del amplificador (+5 V, GND, salidas al parlante): 5 mm.
  - Señales y 3.3 V: 2.5 mm.
  - Separación mínima entre pistas: 1.5 mm.
- Plano de tierra: una franja ancha (cinta de 25 mm) que pase por debajo de todos los módulos.
  Las líneas I²S del micrófono no deben cruzar cerca de las salidas del amplificador clase D.
- Si dos pistas se cruzan, usar un puente de alambre aislado.

## 3. Base impresa en 3D

1. En KiCad: `Archivo > Trazar` la capa `F.Cu` y `Edge.Cuts` en DXF.
2. Importar el DXF en el CAD de la base (Fusion, Onshape o FreeCAD) y extruir:
   - placa de 3 mm de espesor en PETG o ASA;
   - canales hundidos 0.2 mm con la forma de cada pista;
   - agujeros de 1.2 mm donde van los pines de los conectores.
3. Imprimir con 100 % de relleno en las capas superiores para que la cinta asiente plana.

## 4. Montaje con cinta de cobre

1. Pegar la franja de tierra primero y luego las pistas, siguiendo los canales.
2. Atravesar los pines de los conectores por los agujeros y soldar la cinta al pin,
   rápido y con flux; nunca sostener el cautín sobre el plástico.
3. Soldar cada empalme entre dos tramos de cinta (el adhesivo no garantiza contacto).
4. Medir continuidad de cada red de `conexiones.csv` y aislamiento entre redes vecinas.
5. Sellar con barniz o cinta kapton, dejando libres los puntos de soldadura.

## 5. Archivos para el repositorio

- `hardware/mt417_audio/` (proyecto KiCad: esquemático y PCB).
- `hardware/esquematico.pdf` y `hardware/pcb.pdf` exportados en vector (apéndice C del informe).
- `hardware/base_3d.step` y `hardware/base_3d.stl`.
- `hardware/lista_materiales.csv` (la arma Erick con los precios de compra).
