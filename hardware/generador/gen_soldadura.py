"""Genera hardware/guia_soldadura.html: la soldadura de la perfboard paso a paso, a partir de perfboard.py.
Cada paso trae su propio dibujo (lo nuevo resaltado, lo anterior atenuado) y la lista de uniones con casillas.
"""
import html
import os
import perfboard as pb
import gen_perfboard as gp

AQUI = os.path.dirname(os.path.abspath(__file__))
P, M = 13, 34                      # pixeles por paso de 2.54 mm y margen del dibujo
W = M * 2 + (pb.COLS - 1) * P
H = M * 2 + (pb.FILAS - 1) * P


def xy(c, f, abajo):
    cc = pb.COLS + 1 - c if abajo else c
    return M + (cc - 1) * P, M + (f - 1) * P


COLOR = {"w-5v": "var(--w5v)", "w-gnd": "var(--wgnd)", "w-3v3": "var(--w3v3)", "w-mic": "var(--wmic)",
         "w-amp": "var(--wamp)", "w-sd": "var(--wsd)", "w-pot": "var(--wpot)", "w-btn": "var(--wbtn)",
         "w-oled": "var(--woled)", "w-dac": "var(--wdac)", "w-otro": "var(--ink)"}
NOMBRE_TIPO = {"gruesa": "cable 22 AWG", "cable": "alambre aislado", "puente": "puente de alambre desnudo"}
GRUPO_TEXTO = {"w-5v": "rojo (+5 V)", "w-gnd": "negro (GND)", "w-3v3": "naranja (+3.3 V)"}


NOMBRE_REF = {"U1": "ESP32", "U2": "MAX98357A", "J3": "micrófono", "J4": "potenciómetros", "J5": "pulsadores",
              "J6": "OLED", "J7": "microSD", "J8": "parlante", "J9": "PAM8403", "TB1": "entrada de 5 V"}
LADO_PATA = {"+5V": "lado 5 V", "GND": "lado GND", "+3V3": "lado 3.3 V", "POT_GRAVES": "lado cursor",
             "POT_MEDIOS": "lado cursor", "POT_AGUDOS": "lado cursor", "DAC": "lado ESP32", "DAC_R": "lado PAM8403"}


def pin_txt(c, f):
    """Nombre del agujero por el pin que tiene: 'VIN de la ESP32', 'C1 +', 'GND del micrófono (J3)'..."""
    for ref, (_, tipo, pines) in pb.COMPONENTES.items():
        for i, (cc, ff, e) in enumerate(pines):
            if (cc, ff) != (c, f):
                continue
            iguales = [q for q in pines if q[2] == e]
            if ref == "U1":
                extra = (" (fila de arriba)" if ff == pines[0][1] else " (fila de abajo)") if len(iguales) > 1 else ""
                return f"{e}{extra} de la ESP32"
            if ref == "U2":
                return f"{e} del {NOMBRE_REF[ref]}"
            if len(iguales) > 1:
                e = f"{e} ({['1.er', '2.º', '3.er', '4.º', '5.º', '6.º'][i]} pin)"
            if ref == "J9":
                return {"PWR+": "+ de power del PAM8403", "PWR-": "− de power del PAM8403",
                        "L": "entrada L del PAM8403", "G": "entrada G del PAM8403"}[e] + " (J9)"
            if ref in NOMBRE_REF:
                return f"{e} de {NOMBRE_REF[ref]} ({ref})" if ref != "TB1" else f"{e} de la {NOMBRE_REF[ref]} (TB1)"
            if e in ("+", "-"):
                return f"{ref} {'+' if e == '+' else '−'}"
            red = gp.RED_PATA.get((ref, i))
            return f"{ref} ({LADO_PATA.get(red, 'pata ' + str(i + 1))})"
    if f == pb.BUS_GND[0] and pb.BUS_GND[1] <= c <= pb.BUS_GND[2]:
        return "bus de GND"
    return "agujero libre"


# ---------------------------------------------------------------- pasos
def cables(cond):
    return [k for k, cab in enumerate(pb.CABLES) if cond(*cab)]


def red_en(*prefijos):
    return lambda red, tipo, a, b, n: tipo != "puente" and any(red.startswith(p) for p in prefijos)


PASOS = [
    dict(fase="Arriba", titulo="R1: resistencia de 1 kΩ", comp=["R1"], cara="arriba",
         texto="Patas dobladas a 4 agujeros de distancia. No tiene polaridad. Soldar por debajo y cortar las patas sobrantes."),
    dict(fase="Arriba", titulo="Condensadores cerámicos de 100 nF", comp=["C3", "C4", "C5", "C7", "C8", "C9", "C6"], cara="arriba",
         texto="Marcados 104, sin polaridad. Todos van en vertical, con las patas en dos agujeros de la misma columna. "
               "Dejar las patas largas por debajo: después se doblan para hacer los puentes."),
    dict(fase="Arriba", titulo="Condensadores electrolíticos", comp=["C1", "C10", "C11"], cara="arriba",
         texto="Tienen polaridad: la pata larga es +, la franja del cuerpo marca la pata −. En el dibujo, + en rojo."),
    dict(fase="Arriba", titulo="Tiras hembra de la ESP32 y del MAX98357A", comp=["U1", "U2"], cara="arriba",
         texto="Cortar una tira de 40 en 15 + 15 + 8. Enchufar la ESP32 en las dos tiras de 15, apoyarla en la placa y "
               "soldar primero un pin de cada esquina; revisar que quede recta y recién soldar el resto. Igual con el MAX98357A "
               "en la de 8 (el octavo hueco queda libre, a la derecha). Sacar los módulos antes de seguir."),
    dict(fase="Abajo", titulo="Bus de tierra", bus=True, cara="abajo",
         texto="Alambre desnudo (por ejemplo, de un cable UTP pelado) a lo largo de una fila, soldado cada 4 o 5 agujeros. "
               "Todas las tierras de los conectores llegan aquí."),
    dict(fase="Abajo", titulo="Puentes cortos", cables=cables(lambda red, tipo, a, b, n: tipo == "puente"), cara="abajo",
         texto="Con las patas sobrantes de los condensadores o con alambre desnudo, de agujero a agujero por debajo. "
               "Si un puente pasa sobre otro agujero, que ese agujero quede libre."),
    dict(fase="Abajo", titulo="Potencia con cable de 22 AWG", cables=cables(lambda red, tipo, a, b, n: tipo == "gruesa"), cara="abajo",
         texto="Rojo para +5 V y negro para GND. Es el camino de la corriente del amplificador: cables cortos y bien soldados."),
    dict(fase="Abajo", titulo="5 V y tierras con alambre aislado",
         cables=cables(lambda red, tipo, a, b, n: tipo == "cable" and red in ("+5V", "GND")), cara="abajo",
         texto="Alambre aislado fino (UTP). Pelar solo 3 mm en cada punta."),
    dict(fase="Abajo", titulo="3.3 V", cables=cables(red_en("+3V3")), cara="abajo",
         texto="Del pin 3V3 de la ESP32 al micrófono, a los potenciómetros y a la OLED, encadenados."),
    dict(fase="Abajo", titulo="Micrófono y amplificador (I²S)", cables=cables(red_en("MIC", "AMP")), cara="abajo",
         texto="Seis señales digitales. Que los cables del micrófono no pasen pegados a los del amplificador."),
    dict(fase="Abajo", titulo="Salida del DAC al PAM8403", cables=cables(red_en("DAC")), cara="abajo",
         texto="GPIO25 a R1 y de R1 a la entrada del PAM8403."),
    dict(fase="Abajo", titulo="Potenciómetros y pulsadores", cables=cables(red_en("POT", "BTN")), cara="abajo",
         texto="De los pines de la ESP32 a J4 (potenciómetros) y J5 (pulsadores)."),
    dict(fase="Abajo", titulo="OLED y microSD", cables=cables(red_en("OLED", "SD_")), cara="abajo",
         texto="I²C a J6 y SPI a J7. Los de la microSD son los más rápidos: llevarlos por el camino más corto posible."),
    dict(fase="Abajo", titulo="C2 por debajo del MAX98357A", comp=["C2"], cara="abajo",
         texto="Un cerámico de 100 nF soldado por debajo entre los pads de GND y Vin del MAX98357A, con las patas cortas."),
]

FUERA = [
    ("TB1", "Jack DC-022B", "Cable rojo 22 AWG del terminal central del jack a TB1 +5V (47,11) y negro del terminal exterior a TB1 GND (49,11). Medir con el multímetro cuál es el central antes de soldar."),
    ("J8", "Parlante", "2 cables 22 AWG de la salida + y − del MAX98357A a J8 (35,11 y 36,11) y 2 más de J8 al parlante."),
] + [(j, d, n) for j, d, n in pb.TAPA if j not in ("J8",)]


def dibujo(i):
    paso = PASOS[i]
    abajo = paso["cara"] == "abajo"
    s = [f'<svg viewBox="0 0 {W} {H}" class="placa" role="img" aria-label="Paso {i + 1}: {html.escape(paso["titulo"])}">']
    s.append(f'<rect x="4" y="4" width="{W - 8}" height="{H - 8}" rx="10" class="fondo"/>')
    s.append(f'<rect x="{M - P / 2}" y="{M - P / 2}" width="{(pb.COLS) * P}" height="{(pb.FILAS) * P}" fill="url(#agujeros)"/>')
    for c in range(1, pb.COLS + 1):
        if c == 1 or c % 5 == 0:
            x, _ = xy(c, 1, abajo)
            s.append(f'<text x="{x}" y="{M - 14}" class="eje">{c}</text>')
    for f in range(1, pb.FILAS + 1):
        if f == 1 or f % 5 == 0:
            _, y = xy(1, f, abajo)
            s.append(f'<text x="{(W - M + 16) if abajo else (M - 16)}" y="{y + 3}" class="eje">{f}</text>')
    # componentes (atenuados salvo los del paso)
    hechos_comp = {r for p in PASOS[:i] for r in p.get("comp", [])}
    for ref, (desc, tipo, pines) in pb.COMPONENTES.items():
        clase = "act" if ref in paso.get("comp", []) else ("hecho" if ref in hechos_comp else "pend")
        if abajo and clase != "act":
            clase = "pend"
        pts = [xy(c, f, abajo) for c, f, _ in pines]
        x0 = min(p[0] for p in pts); x1 = max(p[0] for p in pts)
        y0 = min(p[1] for p in pts); y1 = max(p[1] for p in pts)
        if tipo == "esp32" and not abajo:
            s.append(f'<rect x="{x0 - (3.2 * P if not abajo else 1 * P)}" y="{y0 - 7}" width="{x1 - x0 + 4.2 * P}" height="{y1 - y0 + 14}" rx="6" class="caja {clase}"/>')
        elif tipo != "ceramico_abajo" or clase == "act":
            s.append(f'<rect x="{x0 - 7}" y="{y0 - 7}" width="{x1 - x0 + 14}" height="{y1 - y0 + 14}" rx="5" class="caja {clase}"/>')
        for (x, y), (c, f, e) in zip(pts, pines):
            s.append(f'<circle cx="{x}" cy="{y}" r="3.6" class="pad {clase}"/>')
            if clase == "act" and tipo == "electrolitico" and e:
                s.append(f'<text x="{x - 11}" y="{y + 4}" class="pol {"pos" if e == "+" else "neg"}">{"+" if e == "+" else "−"}</text>')
        if clase == "act" or tipo in ("esp32", "modulo", "header", "bornera"):
            if tipo == "esp32":
                lx, ly = (x0 + x1) / 2, (y0 + y1) / 2 + 4
            else:
                lx, ly = (x0 + x1) / 2, y0 - 12
            s.append(f'<text x="{lx}" y="{ly}" class="ref {clase}">{ref}</text>')
    # bus
    fb, c0, c1 = pb.BUS_GND
    bus_hecho = any(p.get("bus") for p in PASOS[:i])
    if abajo or paso.get("bus"):
        xa, y = xy(c0, fb, abajo); xb, _ = xy(c1, fb, abajo)
        clase = "act" if paso.get("bus") else ("hecho" if bus_hecho else "pend")
        s.append(f'<line x1="{xa}" y1="{y}" x2="{xb}" y2="{y}" class="bus {clase}"/>')
    # cables
    hechos = {k for p in PASOS[:i] for k in p.get("cables", [])}
    actuales = paso.get("cables", [])
    if abajo:
        for k, (red, tipo, a, b, nota) in enumerate(pb.CABLES):
            if k in hechos or k in actuales:
                xa, ya = xy(*a, abajo); xb, yb = xy(*b, abajo)
                act = k in actuales
                ancho = {"gruesa": 4, "cable": 2.2, "puente": 2.8}[tipo] + (1.2 if act else 0)
                color = COLOR[gp.grupo_red(red)]
                op = "1" if act else "0.22"
                if tipo == "puente":
                    s.append(f'<line x1="{xa}" y1="{ya}" x2="{xb}" y2="{yb}" stroke="{color}" stroke-width="{ancho}" '
                             f'stroke-linecap="round" opacity="{op}"/>')
                else:
                    dx, dy = xb - xa, yb - ya
                    L = (dx * dx + dy * dy) ** 0.5 or 1
                    sig = 1 if k % 2 == 0 else -1
                    off = sig * min(0.2 * L, 4 * P)
                    cx, cy = (xa + xb) / 2 - dy / L * off, (ya + yb) / 2 + dx / L * off
                    s.append(f'<path d="M{xa},{ya} Q{cx:.1f},{cy:.1f} {xb},{yb}" fill="none" stroke="{color}" '
                             f'stroke-width="{ancho}" stroke-linecap="round" opacity="{op}"/>')
                if act:
                    n = actuales.index(k) + 1
                    for (x, y) in ((xa, ya), (xb, yb)):
                        s.append(f'<circle cx="{x}" cy="{y}" r="5.2" class="punta"/>')
                    mx, my = (xa + xb) / 2, (ya + yb) / 2
                    if tipo != "puente":
                        mx, my = (xa + 2 * cx + xb) / 4, (ya + 2 * cy + yb) / 4
                    s.append(f'<circle cx="{mx:.1f}" cy="{my:.1f}" r="8" class="nfondo"/>'
                             f'<text x="{mx:.1f}" y="{my + 3.5:.1f}" class="num">{n}</text>')
    s.append('</svg>')
    return "\n".join(s)


def lista(i):
    paso = PASOS[i]
    filas = []
    if paso.get("bus"):
        fb, c0, c1 = pb.BUS_GND
        filas.append(("bus", f"Alambre desnudo por la fila {fb}, de la columna {c0} a la {c1}", "soldado cada 4 o 5 agujeros"))
    for ref in paso.get("comp", []):
        desc, tipo, pines = pb.COMPONENTES[ref]
        if tipo == "esp32":
            donde = f"filas {pines[0][1]} y {pines[15][1]}, columnas {pines[0][0]} a {pines[14][0]}"
        elif ref == "U2":
            donde = f"fila {pines[0][1]}, columnas {pines[0][0]} a {pines[-1][0] + 1} (tira de 8)"
        else:
            partes = []
            for k, (c, f, e) in enumerate(pines):
                red = gp.RED_PATA.get((ref, k))
                pata = {"+": "pata +", "-": "pata −"}.get(e) or ("pata " + LADO_PATA.get(red, str(k + 1)).replace("lado ", ""))
                if tipo == "ceramico_abajo":
                    partes.append(f"{pata} en {pin_txt(c, f)}")
                    continue
                otros = [pin_txt(*(b if a == (c, f) else a)) for _, _, a, b, _ in pb.CABLES if (c, f) in (a, b)]
                if f == pb.BUS_GND[0] and pb.BUS_GND[1] <= c <= pb.BUS_GND[2]:
                    otros = ["al bus de GND"] + [o for o in otros if "GND" not in o]
                partes.append(f"{pata} ({c},{f}) va " + " y ".join(o if o.startswith("al ") else "a " + o for o in otros) if otros else f"{pata} en {c},{f}")
            donde = "; ".join(partes)
        filas.append((ref, desc, donde))
    for n, k in enumerate(paso.get("cables", [])):
        red, tipo, a, b, nota = pb.CABLES[k]
        color = GRUPO_TEXTO.get(gp.grupo_red(red), "")
        filas.append((str(n + 1), f"{pin_txt(*a)} → {pin_txt(*b)}",
                      f"{NOMBRE_TIPO[tipo]}{', ' + color if color else ''} · agujeros {a[0]},{a[1]} → {b[0]},{b[1]}"))
    out = []
    for j, (ref, que, detalle) in enumerate(filas):
        cid = f"p{i + 1}-{j + 1}"
        out.append(f'<li><input type="checkbox" id="{cid}"><label for="{cid}"><span class="tag">{html.escape(ref)}</span>'
                   f'<span class="que">{html.escape(que)}</span><span class="det">{html.escape(detalle)}</span></label></li>')
    return "\n".join(out)


def pagina():
    patron = (f'<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs>'
              f'<pattern id="agujeros" x="{M - P / 2}" y="{M - P / 2}" width="{P}" height="{P}" patternUnits="userSpaceOnUse">'
              f'<circle cx="{P / 2}" cy="{P / 2}" r="1.7" class="aguj"/></pattern></defs></svg>')
    pasos = []
    for i, paso in enumerate(PASOS):
        vista = ("Vista por debajo (la columna 1 queda a la derecha)" if paso["cara"] == "abajo"
                 else "Vista de la cara de componentes")
        pasos.append(f'''<section class="paso" id="paso{i + 1}">
  <div class="cab"><span class="n">{i + 1}</span><div><div class="fase">{paso["fase"]} · {vista}</div><h2>{html.escape(paso["titulo"])}</h2></div></div>
  <p>{html.escape(paso["texto"])}</p>
  <div class="lienzo">{dibujo(i)}</div>
  <ol class="uniones">{lista(i)}</ol>
</section>''')
    fuera = "\n".join(f'<li><input type="checkbox" id="f{k}"><label for="f{k}"><span class="tag">{html.escape(j)}</span>'
                      f'<span class="que">{html.escape(d)}</span><span class="det">{html.escape(n)}</span></label></li>'
                      for k, (j, d, n) in enumerate(FUERA))
    plantilla = open(os.path.join(AQUI, "plantilla_soldadura.html")).read()
    return (plantilla.replace("{{PATRON}}", patron).replace("{{PASOS}}", "\n".join(pasos)).replace("{{FUERA}}", fuera)
            .replace("{{NPASOS}}", str(len(PASOS))).replace("{{NUNIONES}}", str(len(pb.CABLES))))


if __name__ == "__main__":
    assert not gp.verificar()
    usados = sorted(k for p in PASOS for k in p.get("cables", []))
    assert usados == list(range(len(pb.CABLES))), "cada union debe estar en exactamente un paso"
    comps = sorted(r for p in PASOS for r in p.get("comp", []))
    faltan = set(pb.COMPONENTES) - set(comps) - {"J3", "J4", "J5", "J6", "J7", "J8", "J9", "TB1"}
    assert not faltan, faltan
    open(os.path.join(AQUI, "..", "guia_soldadura.html"), "w").write(pagina())
    print("ok:", len(PASOS), "pasos,", len(usados), "uniones")
