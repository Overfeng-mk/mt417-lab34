"""Distribucion de la perfboard de 12 x 18 cm (46 x 65 agujeros, paso 2.54 mm, doble cara).
Columnas 1..65 de izquierda a derecha y filas 1..46 de arriba abajo, mirando la cara de componentes con el
USB-C de la ESP32 a la izquierda. Es la unica fuente de datos: de aqui salen los diagramas y la lista de cables.

El circuito se diseno primero para una placa de 34 x 52 agujeros (coordenadas de abajo) y se coloca en la de
12 x 18 desplazado DF filas hacia abajo: la ESP32 queda en el borde izquierdo (USB-C accesible desde la pared del
gabinete), hay 6 filas libres arriba y abajo (lejos de los agujeros de fijacion de las esquinas) y las columnas
53 a 65 quedan libres a la derecha: ahi va el modulo microSD sobre separadores, con la ranura
hacia la pared derecha.
"""

COLS, FILAS = 65, 46
DC, DF = 0, 6           # desplazamiento del circuito dentro de la placa (columnas, filas)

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
    "U2": ("MAX98357A en tira hembra de 8 (usa 7; queda parado)", "modulo",
           fila_pines(26, 5, ["LRC", "BCLK", "DIN", "GAIN", "SD", "GND", "Vin"])),
    "J8": ("Parlante: 2 puntos de soldadura (cables 22 AWG del MAX98357A y del parlante)", "header", fila_pines(35, 5, ["+", "-"])),
    "TB1": ("Entrada de 5 V: 2 puntos donde se sueldan los cables 22 AWG del jack DC-022B", "bornera",
            [(47, 5, "+5V"), (49, 5, "GND")]),
    "C1": ("470 uF 16 V electrolítico", "electrolitico", [(34, 9, "+"), (34, 11, "-")]),
    "C2": ("100 nF cerámico, por debajo entre GND y Vin del MAX", "ceramico_abajo", [(31, 5, ""), (32, 5, "")]),
    "J9": ("PAM8403: 4 puntos donde se sueldan sus cables", "header", fila_pines(42, 10, ["PWR+", "PWR-", "L", "G"])),
    "C10": ("10 uF electrolítico (5 V del PAM8403)", "electrolitico", [(42, 12, "+"), (43, 12, "-")]),
    "R1": ("1 kohm 1/4 W (salida del DAC)", "resistencia", [(38, 14, ""), (42, 14, "")]),
    "J3": ("Micrófono INMP441: 6 puntos donde se sueldan los cables Dupont", "header",
           fila_pines(3, 28, ["3V3", "GND", "SCK", "WS", "SD", "L/R"])),
    "J4": ("Potenciómetros: 5 puntos donde se sueldan sus cables", "header",
           fila_pines(11, 28, ["3V3", "GND", "GRA", "MED", "AGU"])),
    "J5": ("Pulsadores: 4 puntos donde se sueldan sus cables", "header", fila_pines(18, 28, ["GND", "MOD", "ACC", "SEL"])),
    "J6": ("OLED 0.96\": 4 puntos donde se sueldan los cables Dupont", "header", fila_pines(24, 28, ["GND", "VCC", "SCL", "SDA"])),
    "J7": ("Módulo microSD: 6 puntos en vertical, junto al módulo, donde se sueldan los cables Dupont", "header",
           [(46, 21, "GND"), (46, 22, "VCC"), (46, 23, "MISO"), (46, 24, "MOSI"), (46, 25, "SCK"), (46, 26, "CS")]),
    "C3": ("100 nF (3V3 del micrófono)", "ceramico", [(3, 29, ""), (3, 31, "")]),
    "C4": ("100 nF (3V3 de los potenciómetros)", "ceramico", [(11, 29, ""), (11, 31, "")]),
    "C5": ("100 nF (3V3 de la OLED)", "ceramico", [(25, 29, ""), (25, 31, "")]),
    "C6": ("100 nF (5 V de la microSD)", "ceramico", [(44, 22, ""), (44, 21, "")]),
    "C7": ("100 nF (cursor graves)", "ceramico", [(13, 29, ""), (13, 31, "")]),
    "C8": ("100 nF (cursor medios)", "ceramico", [(14, 29, ""), (14, 31, "")]),
    "C9": ("100 nF (cursor agudos)", "ceramico", [(15, 29, ""), (15, 31, "")]),
    "C11": ("10 uF electrolítico (5 V de la microSD)", "electrolitico", [(41, 22, "+"), (41, 21, "-")]),
}

# Bus de tierra: alambre desnudo por debajo a lo largo de una fila (fila 31 antes del desplazamiento)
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
    ("+5V", "cable", (47, 5), pin("J9", "PWR+"), "5 V al + de power del PAM8403"),
    ("+5V", "cable", (47, 5), pin("J7", "VCC"), "5 V a la microSD"),
    ("GND", "cable", esp("GND"), esp("GND", "abajo"), "une los dos GND de la ESP32"),
    ("GND", "cable", esp("GND", "abajo"), (3, 31), "GND de la ESP32 al bus"),
    ("GND", "cable", pin("J9", "PWR-"), (45, 10), "une el - de power con la G de entrada"),
    ("GND", "cable", (45, 10), (49, 5), "G de J9 a GND de TB1"),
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
    ("DAC_R", "cable", (42, 14), pin("J9", "L"), "R1 a la entrada L del PAM8403"),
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
    # Tierras de los conectores al bus (alambre desnudo corto, de la fila de conectores a la del bus)
    ("GND", "puente", pin("J3", "GND"), (4, 31), "J3 GND al bus"),
    ("GND", "puente", pin("J3", "L/R"), (8, 31), "L/R del micrófono a GND (canal izquierdo)"),
    ("GND", "puente", pin("J4", "GND"), (12, 31), "J4 GND al bus"),
    ("GND", "puente", pin("J5", "GND"), (18, 31), "J5 GND al bus"),
    ("GND", "puente", pin("J6", "GND"), (24, 31), "J6 GND al bus"),
    ("GND", "cable", pin("J7", "GND"), (47, 31), "J7 GND al extremo del bus"),
    # Puentes de los condensadores a su pin (agujeros vecinos)
    ("+3V3", "puente", (3, 28), (3, 29), "C3 a 3V3 de J3"),
    ("+3V3", "puente", (11, 28), (11, 29), "C4 a 3V3 de J4"),
    ("+3V3", "puente", (25, 28), (25, 29), "C5 a VCC de J6"),
    ("+5V", "puente", (44, 22), (46, 22), "C6 a VCC de J7"),
    ("GND", "puente", (44, 21), (46, 21), "C6 a GND de J7"),
    ("POT_GRAVES", "puente", (13, 28), (13, 29), "C7 al cursor"),
    ("POT_MEDIOS", "puente", (14, 28), (14, 29), "C8 al cursor"),
    ("POT_AGUDOS", "puente", (15, 28), (15, 29), "C9 al cursor"),
    ("+5V", "puente", (41, 22), (44, 22), "C11 + a C6 (por encima de 2 agujeros libres)"),
    ("GND", "puente", (41, 21), (44, 21), "C11 - a C6 (por encima de 2 agujeros libres)"),
    ("+5V", "puente", (42, 12), (42, 10), "C10 + al + de power (PWR+) de J9 (pasa por el agujero de en medio)"),
    ("GND", "puente", (43, 12), (43, 10), "C10 - al - de power (PWR-) de J9 (pasa por el agujero de en medio)"),
]

# ---------------------------------------------------------------- colocacion en la placa de 12 x 18
def _mover(p):
    return (p[0] + DC, p[1] + DF)


COMPONENTES = {ref: (d, t, [(c + DC, f + DF, e) for c, f, e in pines]) for ref, (d, t, pines) in COMPONENTES.items()}
CABLES = [(red, tipo, _mover(a), _mover(b), nota) for red, tipo, a, b, nota in CABLES]
BUS_GND = (BUS_GND[0] + DF, BUS_GND[1] + DC, BUS_GND[2] + DC)

# Zonas sin soldar que conviene marcar: (texto, col0, fila0, col1, fila1), ya en coordenadas de la placa de 12 x 18
ZONAS = [("módulo microSD →", 52, 25, 65, 34)]

# Cables que van por arriba (no por debajo de la placa)
CABLES_ARRIBA = [
    ("SPK_MAX", "2 cables 22 AWG del + y - del MAX98357A (agujeros de salida del módulo) a J8"),
]

# ---------------------------------------------------------------- cables a la tapa (Dupont hembra-hembra)
TAPA = [
    # Sin espadines en los J: cada cable se suelda por un extremo a la placa (entra por el agujero y se suelda
    # por debajo) y por el otro se enchufa al módulo (conector hembra del cable Dupont) o se suelda a la pieza.
    ("J3", "INMP441", "6 cables Dupont hembra-hembra cortados: el extremo cortado se suelda en J3 y el hembra se enchufa "
           "en los pines del micrófono (3V3-VDD, GND-GND, SCK-SCK, WS-WS, SD-SD, L/R-L/R)"),
    ("J4", "Potenciómetros", "5 cables soldados en J4 y en las patas. En la tapa, 3V3 y GND encadenados entre los tres. "
           "Mirando el eje de frente con las patas abajo: izquierda GND, centro cursor, derecha 3V3 (así el giro "
           "horario sube la ganancia)"),
    ("J5", "Pulsadores", "4 cables soldados en J5 y en los pulsadores: GND encadenado a una pata de cada uno; MOD, ACC y "
           "SEL a la otra pata"),
    ("J6", "OLED", "4 cables Dupont hembra-hembra cortados: extremo cortado soldado en J6, hembra en los pines de la "
           "OLED (no se suelda a la placa: va pegada detrás de la ventana de la tapa). Revisar el orden impreso en la "
           "OLED (GND VCC SCL SDA o VCC GND SCL SDA) y cruzar los dos primeros si hace falta"),
    ("J7", "microSD", "6 cables Dupont hembra-hembra cortados a unos 10 cm: extremo cortado soldado en J7, hembra en los "
           "pines doblados del módulo, en el mismo orden (GND VCC MISO MOSI SCK CS). El módulo va plano, con la ranura "
           "contra la pared derecha"),
    ("J9", "PAM8403", "4 cables soldados en J9 y en el PAM8403, cada uno a su pad del mismo nombre: PWR+ al + de power, "
           "PWR- al - de power, L a la entrada L y G a la entrada G. La entrada B y las salidas Rout quedan sin nada"),
    ("J8", "Parlante", "2 cables 22 AWG de la salida del MAX98357A a J8 y otros 2 de J8 al parlante. Para la prueba "
           "P11(e) se pasan los 2 del parlante a la salida Lout del PAM8403 (nunca las dos salidas juntas)"),
]
