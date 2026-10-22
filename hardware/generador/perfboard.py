"""Distribucion de la perfboard de 9 x 15 cm (34 x 52 agujeros, paso 2.54 mm).
Columnas 1..52 de izquierda a derecha y filas 1..34 de arriba abajo, mirando la cara de componentes con el
USB-C de la ESP32 a la izquierda. Es la unica fuente de datos: de aqui salen los diagramas y la lista de cables.
"""

COLS, FILAS = 52, 34

# ---------------------------------------------------------------- componentes
# Cada pin: (columna, fila, etiqueta)
def fila_pines(c0, f, etiquetas):
    return [(c0 + k, f, e) for k, e in enumerate(etiquetas)]

ESP_ARRIBA = ["VIN", "GND", "D13", "D12", "D14", "D27", "D26", "D25", "D33", "D32", "D35", "D34", "VN", "VP", "EN"]
ESP_ABAJO = ["3V3", "GND", "D15", "D2", "D4", "RX2", "TX2", "D5", "D18", "D19", "D21", "RX0", "TX0", "D22", "D23"]

COMPONENTES = {
    # ref: (descripcion, tipo, pines)
    "U1": ("ESP32 DevKit V1 (30 pines) en 2 tiras hembra 1x15", "esp32",
           fila_pines(2, 5, ESP_ARRIBA) + fila_pines(2, 15, ESP_ABAJO)),
    "U2": ("MAX98357A en tira hembra 1x7 (queda parado)", "modulo",
           fila_pines(26, 5, ["LRC", "BCLK", "DIN", "GAIN", "SD", "GND", "Vin"])),
    "J8": ("Parlante desde el MAX98357A: espadines macho 1x2", "header", fila_pines(35, 5, ["+", "-"])),
    "TB1": ("Bornera 2 vías 5.08 mm: entrada de 5 V", "bornera", [(47, 5, "+5V"), (49, 5, "GND")]),
    "C1": ("470 uF 16 V electrolítico", "electrolitico", [(34, 9, "+"), (34, 11, "-")]),
    "C2": ("100 nF cerámico, por debajo entre GND y Vin del MAX", "ceramico_abajo", [(31, 5, ""), (32, 5, "")]),
    "J9": ("PAM8403: espadines macho 1x4", "header", fila_pines(42, 10, ["+5V", "GND", "AUD", "GND"])),
    "C10": ("10 uF electrolítico (5 V del PAM8403)", "electrolitico", [(42, 12, "+"), (43, 12, "-")]),
    "R1": ("1 kohm 1/4 W (salida del DAC)", "resistencia", [(38, 14, ""), (42, 14, "")]),
    "J3": ("Micrófono INMP441: espadines macho 1x6", "header",
           fila_pines(3, 28, ["3V3", "GND", "SCK", "WS", "SD", "L/R"])),
    "J4": ("Potenciómetros: espadines macho 1x5", "header",
           fila_pines(11, 28, ["3V3", "GND", "GRA", "MED", "AGU"])),
    "J5": ("Pulsadores: espadines macho 1x4", "header", fila_pines(18, 28, ["GND", "MOD", "ACC", "SEL"])),
    "J6": ("OLED 0.96\": espadines macho 1x4", "header", fila_pines(24, 28, ["GND", "VCC", "SCL", "SDA"])),
    "J7": ("Módulo microSD: espadines macho 1x6", "header",
           fila_pines(30, 28, ["GND", "VCC", "MISO", "MOSI", "SCK", "CS"])),
    "C3": ("100 nF (3V3 del micrófono)", "ceramico", [(3, 29, ""), (3, 31, "")]),
    "C4": ("100 nF (3V3 de los potenciómetros)", "ceramico", [(11, 29, ""), (11, 31, "")]),
    "C5": ("100 nF (3V3 de la OLED)", "ceramico", [(25, 29, ""), (25, 31, "")]),
    "C6": ("100 nF (5 V de la microSD)", "ceramico", [(31, 29, ""), (31, 31, "")]),
    "C7": ("100 nF (cursor graves)", "ceramico", [(13, 29, ""), (13, 31, "")]),
    "C8": ("100 nF (cursor medios)", "ceramico", [(14, 29, ""), (14, 31, "")]),
    "C9": ("100 nF (cursor agudos)", "ceramico", [(15, 29, ""), (15, 31, "")]),
    "C11": ("10 uF electrolítico (5 V de la microSD)", "electrolitico", [(31, 25, "+"), (30, 25, "-")]),
}

# Bus de tierra: alambre desnudo por debajo a lo largo de la fila 31, de la columna 2 a la 50
BUS_GND = (31, 2, 50)


def pin(ref, etiqueta):
    for c, f, e in COMPONENTES[ref][2]:
        if e == etiqueta:
            return (c, f)
    raise KeyError((ref, etiqueta))


def esp(etq, fila="arriba"):
    lista = ESP_ARRIBA if fila == "arriba" else ESP_ABAJO
    return (2 + lista.index(etq), 5 if fila == "arriba" else 15)


# ---------------------------------------------------------------- uniones por debajo
# tipo: "gruesa" (cable 22 AWG, potencia), "cable" (alambre aislado fino, p. ej. de cable UTP),
#       "puente" (estano o pata doblada entre agujeros vecinos o casi vecinos), "desnudo" (bus de GND)
CABLES = [
    # Potencia
    ("+5V", "gruesa", (47, 5), (34, 9), "TB1 + a C1 +"),
    ("+5V", "gruesa", (34, 9), pin("U2", "Vin"), "C1 + a Vin del MAX98357A"),
    ("GND", "gruesa", (49, 5), (34, 11), "TB1 GND a C1 -"),
    ("GND", "gruesa", (34, 11), pin("U2", "GND"), "C1 - a GND del MAX98357A"),
    ("GND", "gruesa", (49, 5), (50, 31), "TB1 GND al extremo del bus de GND"),
    ("+5V", "cable", (47, 5), esp("VIN"), "5 V a VIN de la ESP32"),
    ("+5V", "cable", (47, 5), pin("J9", "+5V"), "5 V al PAM8403"),
    ("+5V", "cable", (34, 9), pin("J7", "VCC"), "5 V a la microSD"),
    ("GND", "cable", esp("GND"), esp("GND", "abajo"), "une los dos GND de la ESP32"),
    ("GND", "cable", esp("GND", "abajo"), (3, 31), "GND de la ESP32 al bus"),
    ("GND", "cable", pin("J9", "GND"), (45, 10), "une los dos GND de J9 "),
    ("GND", "cable", (45, 10), (49, 5), "GND de J9 a TB1"),
    ("+3V3", "cable", esp("3V3", "abajo"), pin("J3", "3V3"), "3V3 al micrófono"),
    ("+3V3", "cable", pin("J3", "3V3"), pin("J4", "3V3"), "3V3 a los potenciómetros"),
    ("+3V3", "cable", pin("J4", "3V3"), pin("J6", "VCC"), "3V3 a la OLED"),
    # Micrófono
    ("MIC_SCK", "cable", esp("D32"), pin("J3", "SCK"), ""),
    ("MIC_WS", "cable", esp("D33"), pin("J3", "WS"), ""),
    ("MIC_SD", "cable", esp("D35"), pin("J3", "SD"), ""),
    # Amplificador
    ("AMP_BCLK", "cable", esp("D27"), pin("U2", "BCLK"), ""),
    ("AMP_LRC", "cable", esp("D26"), pin("U2", "LRC"), ""),
    ("AMP_DIN", "cable", esp("D13"), pin("U2", "DIN"), ""),
    # DAC al PAM8403
    ("DAC", "cable", esp("D25"), (38, 14), "GPIO25 a R1"),
    ("DAC_R", "cable", (42, 14), pin("J9", "AUD"), "R1 a la entrada del PAM8403"),
    # Potenciómetros
    ("POT_GRAVES", "cable", esp("D34"), pin("J4", "GRA"), ""),
    ("POT_MEDIOS", "cable", esp("VP"), pin("J4", "MED"), "VP = GPIO36"),
    ("POT_AGUDOS", "cable", esp("VN"), pin("J4", "AGU"), "VN = GPIO39"),
    # Pulsadores
    ("BTN_MODO", "cable", esp("D4", "abajo"), pin("J5", "MOD"), ""),
    ("BTN_ACCION", "cable", esp("D14"), pin("J5", "ACC"), ""),
    ("BTN_SEL", "cable", esp("RX2", "abajo"), pin("J5", "SEL"), "RX2 = GPIO16"),
    # OLED
    ("OLED_SCL", "cable", esp("D22", "abajo"), pin("J6", "SCL"), ""),
    ("OLED_SDA", "cable", esp("D21", "abajo"), pin("J6", "SDA"), ""),
    # microSD
    ("SD_MISO", "cable", esp("D19", "abajo"), pin("J7", "MISO"), ""),
    ("SD_MOSI", "cable", esp("D23", "abajo"), pin("J7", "MOSI"), ""),
    ("SD_SCK", "cable", esp("D18", "abajo"), pin("J7", "SCK"), ""),
    ("SD_CS", "cable", esp("D5", "abajo"), pin("J7", "CS"), ""),
    # Tierras de los conectores al bus (alambre desnudo corto, de la fila 28 a la 31)
    ("GND", "puente", pin("J3", "GND"), (4, 31), "J3 GND al bus"),
    ("GND", "puente", pin("J3", "L/R"), (8, 31), "L/R del micrófono a GND (canal izquierdo)"),
    ("GND", "puente", pin("J4", "GND"), (12, 31), "J4 GND al bus"),
    ("GND", "puente", pin("J5", "GND"), (18, 31), "J5 GND al bus"),
    ("GND", "puente", pin("J6", "GND"), (24, 31), "J6 GND al bus"),
    ("GND", "puente", pin("J7", "GND"), (30, 31), "J7 GND al bus"),
    # Puentes de los condensadores a su pin (agujeros vecinos)
    ("+3V3", "puente", (3, 28), (3, 29), "C3 a 3V3 de J3"),
    ("+3V3", "puente", (11, 28), (11, 29), "C4 a 3V3 de J4"),
    ("+3V3", "puente", (25, 28), (25, 29), "C5 a VCC de J6"),
    ("+5V", "puente", (31, 28), (31, 29), "C6 a VCC de J7"),
    ("POT_GRAVES", "puente", (13, 28), (13, 29), "C7 al cursor"),
    ("POT_MEDIOS", "puente", (14, 28), (14, 29), "C8 al cursor"),
    ("POT_AGUDOS", "puente", (15, 28), (15, 29), "C9 al cursor"),
    ("+5V", "puente", (31, 25), (31, 28), "C11 + a VCC de J7 (por las filas 26 y 27)"),
    ("GND", "puente", (30, 25), (30, 28), "C11 - a GND de J7 (por las filas 26 y 27)"),
    ("+5V", "puente", (42, 12), (42, 10), "C10 + a +5V de J9 (por la fila 11)"),
    ("GND", "puente", (43, 12), (43, 10), "C10 - a GND de J9 (por la fila 11)"),
]

# Cables que van por arriba (no por debajo de la placa)
CABLES_ARRIBA = [
    ("SPK_MAX", "2 cables del + y - del MAX98357A (agujeros de la bornera del módulo) a J8"),
]

# ---------------------------------------------------------------- cables a la tapa (Dupont hembra-hembra)
TAPA = [
    ("J3", "INMP441", "6 cables: 3V3-VDD, GND-GND, SCK-SCK, WS-WS, SD-SD, L/R-L/R. Soldar espadines macho al micrófono"),
    ("J4", "Potenciómetros", "5 cables. En la tapa: 3V3 y GND encadenados entre los tres. Mirando el eje de frente con "
           "las patas abajo: izquierda GND, centro cursor, derecha 3V3 (así el giro horario sube la ganancia)"),
    ("J5", "Pulsadores", "4 cables: GND encadenado a una pata de cada pulsador; MOD, ACC y SEL a la otra pata"),
    ("J6", "OLED", "4 cables: revisar el orden impreso en la OLED (GND VCC SCL SDA o VCC GND SCL SDA) "
           "y cruzar los dos primeros si hace falta"),
    ("J7", "microSD", "6 cables en el mismo orden que el módulo: GND VCC MISO MOSI SCK CS"),
    ("J9", "PAM8403", "+5V al + de alimentación, GND al -, AUD a la entrada L, GND a la entrada G"),
    ("J8 o PAM Lout", "Parlante", "El parlante con 2 cables y conector hembra de 2 vías: en J8 suena el MAX98357A, "
           "en Lout del PAM8403 suena el DAC interno (P11e). Nunca conectar las dos salidas juntas"),
]
