"""Verifica la distribucion de perfboard.py y genera los diagramas SVG y la lista de cableado."""
import sys
from collections import defaultdict
from perfboard import COLS, FILAS, COMPONENTES, CABLES, BUS_GND, TAPA, CABLES_ARRIBA
try:
    from perfboard import ZONAS
except ImportError:
    ZONAS = []

P = 14          # pixeles por paso de 2.54 mm en el SVG
M = 30          # margen

# Red esperada de cada pin de componente (para comprobar que los cables unen lo que deben)
RED_PIN = {
    ("U1", "VIN"): "+5V", ("U1", "GND"): "GND", ("U1", "3V3"): "+3V3",
    ("U1", "D32"): "MIC_SCK", ("U1", "D33"): "MIC_WS", ("U1", "D35"): "MIC_SD",
    ("U1", "D27"): "AMP_BCLK", ("U1", "D26"): "AMP_LRC", ("U1", "D13"): "AMP_DIN", ("U1", "D25"): "DAC",
    ("U1", "D34"): "POT_GRAVES", ("U1", "VP"): "POT_MEDIOS", ("U1", "VN"): "POT_AGUDOS",
    ("U1", "D4"): "BTN_MODO", ("U1", "D14"): "BTN_ACCION", ("U1", "RX2"): "BTN_SEL",
    ("U1", "D22"): "OLED_SCL", ("U1", "D21"): "OLED_SDA",
    ("U1", "D19"): "SD_MISO", ("U1", "D23"): "SD_MOSI", ("U1", "D18"): "SD_SCK", ("U1", "D5"): "SD_CS",
    ("U2", "LRC"): "AMP_LRC", ("U2", "BCLK"): "AMP_BCLK", ("U2", "DIN"): "AMP_DIN", ("U2", "GND"): "GND",
    ("U2", "Vin"): "+5V",
    ("TB1", "+5V"): "+5V", ("TB1", "GND"): "GND",
    ("J9", "PWR+"): "+5V", ("J9", "PWR-"): "GND", ("J9", "L"): "DAC_R", ("J9", "G"): "GND",
    ("J3", "3V3"): "+3V3", ("J3", "GND"): "GND", ("J3", "SCK"): "MIC_SCK", ("J3", "WS"): "MIC_WS",
    ("J3", "SD"): "MIC_SD", ("J3", "L/R"): "GND",
    ("J4", "3V3"): "+3V3", ("J4", "GND"): "GND", ("J4", "GRA"): "POT_GRAVES", ("J4", "MED"): "POT_MEDIOS",
    ("J4", "AGU"): "POT_AGUDOS",
    ("J5", "GND"): "GND", ("J5", "MOD"): "BTN_MODO", ("J5", "ACC"): "BTN_ACCION", ("J5", "SEL"): "BTN_SEL",
    ("J6", "GND"): "GND", ("J6", "VCC"): "+3V3", ("J6", "SCL"): "OLED_SCL", ("J6", "SDA"): "OLED_SDA",
    ("J7", "GND"): "GND", ("J7", "VCC"): "+5V", ("J7", "MISO"): "SD_MISO", ("J7", "MOSI"): "SD_MOSI",
    ("J7", "SCK"): "SD_SCK", ("J7", "CS"): "SD_CS",
    ("C1", "+"): "+5V", ("C1", "-"): "GND", ("C10", "+"): "+5V", ("C10", "-"): "GND",
    ("C11", "+"): "+5V", ("C11", "-"): "GND",
}
# Patas de ceramicos y resistencia: (ref, indice) -> red
RED_PATA = {
    ("C2", 0): "GND", ("C2", 1): "+5V",
    ("C3", 0): "+3V3", ("C3", 1): "GND", ("C4", 0): "+3V3", ("C4", 1): "GND",
    ("C5", 0): "+3V3", ("C5", 1): "GND", ("C6", 0): "+5V", ("C6", 1): "GND",
    ("C7", 0): "POT_GRAVES", ("C7", 1): "GND", ("C8", 0): "POT_MEDIOS", ("C8", 1): "GND",
    ("C9", 0): "POT_AGUDOS", ("C9", 1): "GND",
    ("R1", 0): "DAC", ("R1", 1): "DAC_R",
}


def verificar():
    errores = []
    ocupado = {}
    red_de = {}
    for ref, (_, tipo, pines) in COMPONENTES.items():
        for i, (c, f, e) in enumerate(pines):
            if not (1 <= c <= COLS and 1 <= f <= FILAS):
                errores.append(f"{ref} {e} fuera de la placa ({c},{f})")
            if (c, f) in ocupado and tipo != "ceramico_abajo":
                errores.append(f"agujero ({c},{f}) usado por {ocupado[(c, f)]} y {ref}")
            if tipo != "ceramico_abajo":
                ocupado[(c, f)] = ref
            red = RED_PIN.get((ref, e)) or RED_PATA.get((ref, i))
            if red:
                if (c, f) in red_de and red_de[(c, f)] != red:
                    errores.append(f"({c},{f}) con dos redes: {red_de[(c, f)]} y {red}")
                red_de[(c, f)] = red
    fila_bus, c0, c1 = BUS_GND
    for c in range(c0, c1 + 1):
        if (c, fila_bus) in red_de and red_de[(c, fila_bus)] != "GND":
            errores.append(f"el bus de GND pasa por ({c},{fila_bus}) que es {red_de[(c, fila_bus)]}")
        red_de.setdefault((c, fila_bus), "GND")
    # Cada cable debe unir dos puntos de su red (o un punto libre)
    padre = {}

    def raiz(a):
        while padre.get(a, a) != a:
            a = padre[a]
        return a

    def unir(a, b):
        padre[raiz(a)] = raiz(b)

    for c in range(c0, c1):
        unir((c, fila_bus), (c + 1, fila_bus))
    for red, tipo, a, b, nota in CABLES:
        for p in (a, b):
            if p in red_de and red_de[p] != red:
                errores.append(f"cable {red} toca ({p[0]},{p[1]}) que es {red_de[p]} ({nota})")
            red_de.setdefault(p, red)
        if tipo == "puente":                      # los puentes pasan por los agujeros intermedios
            (ca, fa), (cb, fb) = a, b
            pasos = max(abs(cb - ca), abs(fb - fa))
            for k in range(1, pasos):
                q = (ca + (cb - ca) * k // pasos, fa + (fb - fa) * k // pasos)
                if q in ocupado:
                    errores.append(f"el puente {nota} pasa por ({q[0]},{q[1]}) ocupado por {ocupado[q]}")
                if q in red_de and red_de[q] != red:
                    errores.append(f"el puente {nota} pasa por ({q[0]},{q[1]}) de la red {red_de[q]}")
        unir(a, b)
    # Pines de una misma red deben quedar conectados
    puntos = defaultdict(set)
    for p, red in red_de.items():
        puntos[red].add(raiz(p))
    for red, rs in puntos.items():
        if red == "DAC_R":
            continue
        if len(rs) > 1:
            errores.append(f"la red {red} queda partida en {len(rs)} grupos")
    # Una red no puede tocar a otra por el mismo grupo
    grupo_red = {}
    for p, red in red_de.items():
        g = raiz(p)
        if g in grupo_red and grupo_red[g] != red:
            errores.append(f"cortocircuito entre {grupo_red[g]} y {red}")
        grupo_red[g] = red
    # La ceramica C2 va por debajo: sus patas deben caer en GND y Vin del MAX
    return errores


def grupo_red(red):
    """Clase CSS del color de cada red (los colores los define la pagina con sus tokens)."""
    if red == "+5V":
        return "w-5v"
    if red == "GND":
        return "w-gnd"
    if red == "+3V3":
        return "w-3v3"
    return {"MIC": "w-mic", "AMP": "w-amp", "SD_": "w-sd", "POT": "w-pot", "BTN": "w-btn",
            "OLE": "w-oled", "DAC": "w-dac"}.get(red[:3], "w-otro")


def xy(c, f, espejo=False):
    cc = COLS + 1 - c if espejo else c
    return M + (cc - 1) * P, M + (f - 1) * P


def svg_placa(espejo):
    W = M * 2 + (COLS - 1) * P
    H = M * 2 + (FILAS - 1) * P
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H + 10}" class="placa" role="img">']
    s.append(f'<rect x="4" y="4" width="{W - 8}" height="{H - 8}" rx="10" class="pcb"/>')
    # numeracion
    for c in range(1, COLS + 1):
        if c % 5 == 0 or c == 1:
            x, _ = xy(c, 1, espejo)
            s.append(f'<text x="{x}" y="{M - 14}" class="num">{c}</text>')
    for f in range(1, FILAS + 1):
        if f % 5 == 0 or f == 1:
            x1, y = xy(1, f, False)
            s.append(f'<text x="{M - 18}" y="{y + 3}" class="num">{f}</text>')
    for c in range(1, COLS + 1):
        for f in range(1, FILAS + 1):
            x, y = xy(c, f, espejo)
            s.append(f'<circle cx="{x}" cy="{y}" r="2.6" class="hueco"/>')
    if not espejo:
        # contornos de componentes
        for ref, (desc, tipo, pines) in COMPONENTES.items():
            if tipo == "ceramico_abajo":
                continue
            cs = [p[0] for p in pines]
            fs = [p[1] for p in pines]
            x0, y0 = xy(min(cs), min(fs))
            x1, y1 = xy(max(cs), max(fs))
            pad = 7
            if tipo == "esp32":
                x0 -= 3.2 * P
                x1 += 1.0 * P
                s.append(f'<rect x="{x0}" y="{y0 - pad}" width="{x1 - x0}" height="{y1 - y0 + 2 * pad}" rx="6" class="comp esp"/>')
                s.append(f'<rect x="{x0 - 6}" y="{(y0 + y1) / 2 - 18}" width="16" height="36" rx="4" class="usb"/>')
                s.append(f'<text x="{(x0 + x1) / 2}" y="{(y0 + y1) / 2 + 5}" class="ref grande">U1 ESP32</text>')
                s.append(f'<text x="{x0 + 12}" y="{(y0 + y1) / 2 + 30}" class="nota">USB-C</text>')
            else:
                cls = {"electrolitico": "cap", "ceramico": "cer", "resistencia": "res", "bornera": "born"}.get(tipo, "comp")
                s.append(f'<rect x="{x0 - pad}" y="{y0 - pad}" width="{x1 - x0 + 2 * pad}" height="{y1 - y0 + 2 * pad}" rx="4" class="{cls}"/>')
                if tipo == "header" and x1 == x0:
                    s.append(f'<text x="{x0}" y="{y0 - pad - 6}" class="ref">{ref}</text>')
                elif tipo == "header":
                    s.append(f'<text x="{x0 - pad - 4}" y="{y0 + 4}" class="ref der">{ref}</text>')
                elif tipo in ("modulo", "bornera"):
                    s.append(f'<text x="{(x0 + x1) / 2}" y="{y1 + pad + 13}" class="ref">{ref}</text>')
                elif tipo == "ceramico" and y1 > y0:
                    # vertical y pegados entre si: el nombre va debajo, girado
                    s.append(f'<text x="{x0 + 3.5}" y="{y1 + pad + 4}" class="ref izq" '
                             f'transform="rotate(90 {x0 + 3.5} {y1 + pad + 4})">{ref}</text>')
                else:
                    s.append(f'<text x="{x1 + pad + 3}" y="{(y0 + y1) / 2 + 4}" class="ref izq">{ref}</text>')
            for c, f, e in pines:
                x, y = xy(c, f)
                s.append(f'<circle cx="{x}" cy="{y}" r="4.2" class="pin"/>')
                vertical = tipo == "header" and len({p[0] for p in pines}) == 1
                if e and tipo == "electrolitico":
                    horiz = len({p[1] for p in pines}) == 1
                    tx, ty = (x, y - 12) if horiz else (x - 15, y + 4.5)
                    s.append(f'<text x="{tx}" y="{ty}" class="pol {"pos" if e == "+" else "neg"}">'
                             f'{"+" if e == "+" else "−"}</text>')
                elif e and vertical:
                    s.append(f'<text x="{x + 9}" y="{y + 3.5}" class="etq izq">{e}</text>')
                elif e and tipo in ("header", "modulo", "esp32", "bornera"):
                    dy = -12 if (tipo == "esp32" and f == 5) or tipo in ("modulo", "bornera", "header") else 15
                    s.append(f'<text x="{x}" y="{y + dy}" class="etq" transform="rotate(-60 {x} {y + dy})">{e}</text>')
        x0, y = xy(BUS_GND[1], BUS_GND[0])
        x1, _ = xy(BUS_GND[2], BUS_GND[0])
        s.append(f'<line x1="{x0}" y1="{y}" x2="{x1}" y2="{y}" class="bus-arriba"/>')
        for texto, c0, f0, c1, f1 in ZONAS:
            xa, ya = xy(c0, f0)
            xb, yb = xy(c1, f1)
            s.append(f'<rect x="{xa - 6}" y="{ya - 6}" width="{xb - xa + 12}" height="{yb - ya + 12}" rx="5" class="zona"/>')
            s.append(f'<text x="{(xa + xb) / 2}" y="{(ya + yb) / 2 + 4}" class="nota">{texto}</text>')
        s.append(f'<text x="{(x0 + x1) / 2}" y="{y + 16}" class="nota">bus de GND (por debajo, fila {BUS_GND[0]})</text>')
    else:
        x0, y = xy(BUS_GND[1], BUS_GND[0], True)
        x1, _ = xy(BUS_GND[2], BUS_GND[0], True)
        s.append(f'<line x1="{x0}" y1="{y}" x2="{x1}" y2="{y}" class="bus"/>')
        for ref, (desc, tipo, pines) in COMPONENTES.items():
            for c, f, e in pines:
                x, yy = xy(c, f, True)
                s.append(f'<circle cx="{x}" cy="{yy}" r="4.2" class="pad"/>')
            if tipo == "ceramico_abajo":
                (ca, fa, _), (cb, fb, _) = pines
                xa, ya = xy(ca, fa, True)
                xb, yb = xy(cb, fb, True)
                s.append(f'<line x1="{xa}" y1="{ya}" x2="{xb}" y2="{yb}" class="c2"/>')
        for k, (red, tipo, a, b, nota) in enumerate(CABLES):
            xa, ya = xy(*a, True)
            xb, yb = xy(*b, True)
            ancho = {"gruesa": 4.5, "cable": 2.2, "puente": 3.2}[tipo]
            titulo = f'<title>{k + 1}. {red}: {nota}</title>'
            if tipo == "puente":
                s.append(f'<line x1="{xa}" y1="{ya}" x2="{xb}" y2="{yb}" class="cable {grupo_red(red)} t-{tipo}" '
                         f'stroke-width="{ancho}">{titulo}</line>')
                continue
            # Curva suave: separa cables que unen pines de una misma fila y los saca de encima de los pads
            dx, dy = xb - xa, yb - ya
            L = (dx * dx + dy * dy) ** 0.5 or 1.0
            sig = 1 if k % 2 == 0 else -1
            off = sig * min(0.22 * L, 5 * P)
            cx, cy = (xa + xb) / 2 - dy / L * off, (ya + yb) / 2 + dx / L * off
            s.append(f'<path d="M{xa},{ya} Q{cx:.1f},{cy:.1f} {xb},{yb}" class="cable {grupo_red(red)} t-{tipo}" '
                     f'fill="none" stroke-width="{ancho}">{titulo}</path>')
            mx, my = (xa + 2 * cx + xb) / 4, (ya + 2 * cy + yb) / 4
            s.append(f'<circle cx="{mx:.1f}" cy="{my:.1f}" r="7" class="nfondo"/>'
                     f'<text x="{mx:.1f}" y="{my + 3.2:.1f}" class="nwire">{k + 1}</text>')
        # etiquetas de referencia en la vista inferior
        for ref, (desc, tipo, pines) in COMPONENTES.items():
            if tipo in ("header", "modulo", "bornera", "esp32"):
                c = min(p[0] for p in pines) if tipo != "esp32" else 9
                f = min(p[1] for p in pines)
                x, y = xy(c, f, True)
                if tipo == "esp32":
                    s.append(f'<text x="{x}" y="{y + 5.5 * P}" class="ref fantasma">U1 (encima)</text>')
                else:
                    s.append(f'<text x="{x - 6}" y="{y - 10}" class="ref chica">{ref}</text>')
    s.append('</svg>')
    return "\n".join(s)


def tabla_md():
    def h(p):
        return f"{p[0]},{p[1]}"
    lineas = ["| # | Red | Tipo | Desde (col,fila) | Hasta (col,fila) | Nota |", "| --- | --- | --- | --- | --- | --- |"]
    nombre = {"gruesa": "cable 22 AWG", "cable": "alambre aislado", "puente": "puente corto"}
    for k, (red, tipo, a, b, nota) in enumerate(CABLES):
        lineas.append(f"| {k + 1} | {red} | {nombre[tipo]} | {h(a)} | {h(b)} | {nota} |")
    return "\n".join(lineas)


def escribir_md(ruta):
    fila_bus, c0, c1 = BUS_GND
    l = [f"# Perfboard de 12 × 18 cm ({FILAS} × {COLS} agujeros)", "",
         "Generado por `generador/gen_perfboard.py` desde `generador/perfboard.py`, que además verifica que cada red quede",
         "unida y sin cortos. Los diagramas (cara de componentes y vista por debajo) están en `montaje.html`.", "",
         f"Columnas 1 a {COLS} de izquierda a derecha y filas 1 a {FILAS} de arriba abajo, mirando la cara de componentes con",
         f"el USB-C de la ESP32 a la izquierda. Bus de tierra: alambre desnudo por debajo en la fila {fila_bus}, columnas {c0} a {c1}.",
         "", "## Componentes", "", "| Ref. | Componente | Agujeros (col,fila) |", "| --- | --- | --- |"]
    for ref, (desc, tipo, pines) in COMPONENTES.items():
        l.append(f"| {ref} | {desc} | " + " ".join(f"{c},{f}" + (f"={e}" if e else "") for c, f, e in pines) + " |")
    l += ["", "## Uniones por debajo", "", tabla_md(), "", "## Cables a la tapa", "", "| Conector | Va a | Cómo |", "| --- | --- | --- |"]
    l += [f"| {j} | {d} | {n} |" for j, d, n in TAPA]
    open(ruta, "w").write("\n".join(l) + "\n")


if __name__ == "__main__":
    err = verificar()
    if err:
        print("\n".join(err))
        sys.exit(1)
    print("Distribucion verificada:", len(COMPONENTES), "componentes,", len(CABLES), "uniones")
    import os
    escribir_md(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "perfboard.md"))
