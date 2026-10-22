"""Gabinete imprimible en dos piezas (base y tapa) para la Bambu Lab P2S.
Coordenadas del interior: x de 0 a LX (pared izquierda, la del USB-C, en x = 0), y de 0 a LY (pared trasera, la de la
microSD, en y = 0), z desde el piso (el piso va de z = 0 a z = PISO).
"""
import math
from malla import extruir, rect, circulo, transformar, stl_binario, revisar_estanca

LX, LY, LZ = 190.0, 106.0, 65.0        # interior
T = 2.5                                # paredes
PISO = 2.5
TAPA = 3.0
ZTOP = PISO + LZ                       # borde superior de las paredes
TORRE = 7.0                            # torres de tornillo en las esquinas interiores
PILOTO = 2.6                           # agujero para tornillo M3 autorroscante
PASANTE = 3.4                          # agujero de la tapa para M3

# Perfboard 9 x 15 cm (150 x 90) apoyada en 4 esquinas a 6 mm del piso
PB_X0, PB_Y0, PB_W, PB_H = 2.0, 8.0, 150.0, 90.0
PB_APOYO = 6.0
MARGEN_X = (150.0 - 51 * 2.54) / 2     # del borde de la placa al primer agujero (34 x 52 agujeros)
MARGEN_Y = (90.0 - 33 * 2.54) / 2


def agujero(col, fila):
    """Posicion (x, y) en el gabinete del agujero (col, fila) de la perfboard."""
    return PB_X0 + MARGEN_X + (col - 1) * 2.54, PB_Y0 + MARGEN_Y + (fila - 1) * 2.54


Z_PB = PISO + PB_APOYO + 1.6           # cara superior de la perfboard
# USB-C de la ESP32: tira hembra 8.5 + separador de los pines 2.5 + placa 1.6 + medio conector 1.6
USB_Y = 0.5 * (agujero(2, 5)[1] + agujero(2, 15)[1])
USB_Z = Z_PB + 8.5 + 2.5 + 1.6 + 1.6
USB_W, USB_H = 16.0, 10.0

# Modulo microSD (24 x 42) sobre 4 apoyos de 4 mm, con la ranura contra la pared trasera
SD_X0, SD_Y0, SD_W, SD_L = 156.0, 1.0, 24.5, 42.5
SD_APOYO = 4.0
SD_RANURA_X = SD_X0 + SD_W / 2
SD_RANURA_Z = PISO + SD_APOYO + 1.6 + 1.2
SD_RANURA_W, SD_RANURA_H = 17.0, 5.0

# Jack DC-022B en la pared derecha
JACK_Y, JACK_Z, JACK_D = 88.0, 25.0, 8.0

# Tapa (vista desde arriba, mismas x, y que el interior)
OLED_C, OLED_VENTANA = (35.0, 24.0), (25.0, 14.0)
PAM_PERILLA = (112.0, 22.0)
POTS = [(70.0, 52.0), (92.0, 52.0), (114.0, 52.0)]
BOTONES = [(70.0, 84.0), (92.0, 84.0), (114.0, 84.0)]
D_POT, D_BOTON = 7.5, 12.2
PARLANTE_C, PARLANTE_R = (158.0, 64.0), 25.0
REJILLA_R, REJILLA_D, REJILLA_PASO = 20.0, 3.0, 5.0
MIC_C, MIC_D = (16.0, 88.0), 2.5
TORRES = [(TORRE / 2, TORRE / 2), (LX - TORRE / 2, TORRE / 2), (TORRE / 2, LY - TORRE / 2), (LX - TORRE / 2, LY - TORRE / 2)]


def pared(eje, pos, largo0, largo1, z0, z1, huecos, espesor_hacia):
    """Pared plana. eje 'x': pared perpendicular a x (en x = pos), su plano es (y, z).
    eje 'y': perpendicular a y. huecos: poligonos en coordenadas (u, z) del plano."""
    tris = extruir(rect(largo0, z0, largo1, z1), huecos, 0.0, T)
    s = espesor_hacia
    if eje == "x":
        f = lambda u, v, w: (pos + s * w, u, v)
        inv = (s > 0)          # (u,v,w)->(w,u,v) es rotacion; con s<0 invierte
        return transformar(tris, f, invertir=not inv)
    else:
        f = lambda u, v, w: (u, pos + s * w, v)
        inv = (s < 0)
        return transformar(tris, f, invertir=not inv)


def caja(x0, y0, x1, y1, z0, z1, huecos=()):
    return extruir(rect(x0, y0, x1, y1), list(huecos), z0, z1)


def base():
    tris = []
    # Piso
    tris += caja(-T, -T, LX + T, LY + T, 0, PISO)
    # Paredes: delantera y trasera de lado a lado, izquierda y derecha entre ellas (se solapan 0.01 mm)
    sd = [rect(SD_RANURA_X - SD_RANURA_W / 2, SD_RANURA_Z - SD_RANURA_H / 2,
               SD_RANURA_X + SD_RANURA_W / 2, SD_RANURA_Z + SD_RANURA_H / 2)]
    tris += pared("y", 0.0, -T, LX + T, PISO - 0.01, ZTOP, sd, -1)                  # trasera (microSD)
    tris += pared("y", LY, -T, LX + T, PISO - 0.01, ZTOP, [], +1)                   # delantera
    usb = [rect(USB_Y - USB_W / 2, USB_Z - USB_H / 2, USB_Y + USB_W / 2, USB_Z + USB_H / 2)]
    tris += pared("x", 0.0, -0.01, LY + 0.01, PISO - 0.01, ZTOP, usb, -1)           # izquierda (USB-C)
    jack = [circulo(JACK_Y, JACK_Z, JACK_D / 2)]
    tris += pared("x", LX, -0.01, LY + 0.01, PISO - 0.01, ZTOP, jack, +1)           # derecha (jack)
    # Torres de tornillo en las esquinas, con agujero piloto en los 15 mm de arriba
    for cx, cy in TORRES:
        x0, y0 = cx - TORRE / 2 - 0.01, cy - TORRE / 2 - 0.01
        x1, y1 = cx + TORRE / 2 + 0.01, cy + TORRE / 2 + 0.01
        tris += caja(x0, y0, x1, y1, PISO - 0.01, ZTOP - 15)
        tris += caja(x0, y0, x1, y1, ZTOP - 15, ZTOP, [circulo(cx, cy, PILOTO / 2)])
    # Apoyos de la perfboard: bloque de 8 x 8 bajo cada esquina y guia en L de 1.5 mm por fuera
    hol = 0.5
    for (ex, ey, sx, sy) in [(PB_X0, PB_Y0, 1, 1), (PB_X0 + PB_W, PB_Y0, -1, 1),
                             (PB_X0, PB_Y0 + PB_H, 1, -1), (PB_X0 + PB_W, PB_Y0 + PB_H, -1, -1)]:
        bx0, bx1 = sorted([ex, ex + 8 * sx])
        by0, by1 = sorted([ey, ey + 8 * sy])
        tris += caja(bx0, by0, bx1, by1, PISO - 0.01, PISO + PB_APOYO)
        # guias (fuera de la placa, sin tocar las paredes ni las torres)
        gx = ex - sx * (hol + 1.5)
        gy = ey - sy * (hol + 1.5)
        a0, a1 = sorted([gx, gx + sx * 1.5])
        b0, b1 = sorted([ey - sy * hol, ey + 10 * sy])
        if a0 > -0.01 and a1 < LX + 0.01:
            tris += caja(max(a0, 0.0), b0, a1, b1, PISO - 0.01, PISO + PB_APOYO + 4)
        c0, c1 = sorted([ex - sx * hol, ex + 10 * sx])
        d0, d1 = sorted([gy, gy + sy * 1.5])
        if d0 > -0.01 and d1 < LY + 0.01:
            tris += caja(c0, max(d0, 0.0), c1, d1, PISO - 0.01, PISO + PB_APOYO + 4)
    # Apoyos del modulo microSD (4 de 4 x 4) y guias laterales
    for cx in (SD_X0 + 2, SD_X0 + SD_W - 2):
        for cy in (SD_Y0 + 4, SD_Y0 + SD_L - 2):
            tris += caja(cx - 2, cy - 2, cx + 2, cy + 2, PISO - 0.01, PISO + SD_APOYO)
    for gx in (SD_X0 - 1.7, SD_X0 + SD_W + 0.2):
        tris += caja(gx, 8.0, gx + 1.5, 36.0, PISO - 0.01, PISO + SD_APOYO + 3)
    return tris


def rejilla():
    huecos = []
    cx, cy = PARLANTE_C
    paso_y = REJILLA_PASO * math.sqrt(3) / 2
    j = 0
    y = -REJILLA_R
    while y <= REJILLA_R + 1e-9:
        off = (REJILLA_PASO / 2) if j % 2 else 0.0
        x = -REJILLA_R - off
        while x <= REJILLA_R + 1e-9:
            if math.hypot(x, y) + REJILLA_D / 2 <= REJILLA_R:
                huecos.append(circulo(cx + x, cy + y, REJILLA_D / 2, 12))
            x += REJILLA_PASO
        y += paso_y
        j += 1
    return huecos


def tapa_huecos():
    h = []
    ox, oy = OLED_C
    w, hh = OLED_VENTANA
    h.append(rect(ox - w / 2, oy - hh / 2, ox + w / 2, oy + hh / 2))
    h.append(circulo(*PAM_PERILLA, D_POT / 2))
    h += [circulo(x, y, D_POT / 2) for x, y in POTS]
    h += [circulo(x, y, D_BOTON / 2) for x, y in BOTONES]
    h += rejilla()
    h.append(circulo(*MIC_C, MIC_D / 2))
    h += [circulo(x, y, PASANTE / 2) for x, y in TORRES]
    return h


def tapa():
    """Tapa en su posicion de uso (apoyada en z = ZTOP)."""
    tris = extruir(rect(-T, -T, LX + T, LY + T), tapa_huecos(), ZTOP, ZTOP + TAPA)
    # Pestana interior que centra la tapa (holgura 0.4 mm), cortada en las esquinas por las torres
    hol, e, alto = 0.4, 2.0, 5.0
    z0, z1 = ZTOP - alto, ZTOP + 0.01
    a = TORRE + 1.0
    tris += caja(a, hol, LX - a, hol + e, z0, z1)
    tris += caja(a, LY - hol - e, LX - a, LY - hol, z0, z1)
    tris += caja(hol, a, hol + e, LY - a, z0, z1)
    tris += caja(LX - hol - e, a, LX - hol, LY - a, z0, z1)
    # Anillo que centra el parlante (50 mm) y anillo del microfono (modulo de 14 mm)
    tris += extruir(circulo(*PARLANTE_C, PARLANTE_R + 2.3), [circulo(*PARLANTE_C, PARLANTE_R + 0.6)], ZTOP - 3, z1)
    tris += extruir(circulo(*MIC_C, 8.6), [circulo(*MIC_C, 7.4)], ZTOP - 2, z1)
    return tris


def para_imprimir_tapa(tris):
    """Da vuelta la tapa (cara de arriba sobre la cama) y la apoya en z = 0."""
    zmax = ZTOP + TAPA
    return transformar(tris, lambda x, y, z: (x, LY - y, zmax - z))


if __name__ == "__main__":
    import sys
    b = base()
    t = tapa()
    print("base:", len(b), "triangulos; tapa:", len(t))
    stl_binario(sys.argv[1] if len(sys.argv) > 1 else "base.stl", b)
    stl_binario(sys.argv[2] if len(sys.argv) > 2 else "tapa.stl", para_imprimir_tapa(t))
