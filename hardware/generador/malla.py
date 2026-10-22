"""Mallas cerradas sin dependencias: extrusion de poligonos con agujeros por descomposicion en trapecios.
Cada placa sale estanca (sin uniones en T), asi Bambu Studio la toma como solido valido."""
import math
import struct

EPS = 1e-7


def circulo(cx, cy, r, n=None):
    if n is None:
        n = max(16, int(2 * math.pi * r / 0.8))
    return [(cx + r * math.cos(2 * math.pi * k / n), cy + r * math.sin(2 * math.pi * k / n)) for k in range(n)]


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def area(p):
    return 0.5 * sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))


def orientar(p, ccw):
    return list(p) if (area(p) > 0) == ccw else list(reversed(p))


def _r(v):
    return round(v, 6)


def extruir(exterior, agujeros, z0, z1):
    """Prisma de altura z0..z1 con el contorno 'exterior' y los 'agujeros' (que no deben tocarse entre si ni al borde).
    Devuelve una lista de triangulos ((x,y,z),(x,y,z),(x,y,z)) con orientacion hacia afuera."""
    anillos = [[(_r(x), _r(y)) for x, y in orientar(exterior, True)]]
    anillos += [[(_r(x), _r(y)) for x, y in orientar(a, False)] for a in agujeros]
    aristas = []
    for a in anillos:
        for i in range(len(a)):
            aristas.append((a[i], a[(i + 1) % len(a)]))
    xs = sorted({p[0] for a in anillos for p in a})

    def y_en(e, x):
        (xa, ya), (xb, yb) = e
        return ya + (yb - ya) * (x - xa) / (xb - xa)

    # Puntos de cada linea de evento x: vertices y cruces de aristas
    puntos_x = {x: set() for x in xs}
    for a in anillos:
        for p in a:
            puntos_x[p[0]].add(p[1])
    import bisect
    for e in aristas:
        (xa, ya), (xb, yb) = e
        if xa == xb:
            continue
        lo, hi = min(xa, xb), max(xa, xb)
        i0 = bisect.bisect_right(xs, lo)
        i1 = bisect.bisect_left(xs, hi)
        for x in xs[i0:i1]:
            puntos_x[x].add(_r(y_en(e, x)))
    puntos_x = {x: sorted(v) for x, v in puntos_x.items()}

    tris = []
    # Caras superior e inferior por franjas
    no_vert = [e for e in aristas if e[0][0] != e[1][0]]
    no_vert.sort(key=lambda e: min(e[0][0], e[1][0]))
    for j in range(len(xs) - 1):
        xa, xb = xs[j], xs[j + 1]
        xm = 0.5 * (xa + xb)
        act = [e for e in no_vert if min(e[0][0], e[1][0]) <= xa + EPS and max(e[0][0], e[1][0]) >= xb - EPS]
        act.sort(key=lambda e: y_en(e, xm))
        for k in range(0, len(act) - 1, 2):
            e0, e1 = act[k], act[k + 1]
            ya0, yb0 = _r(y_en(e0, xa)), _r(y_en(e0, xb))
            ya1, yb1 = _r(y_en(e1, xa)), _r(y_en(e1, xb))
            poli = [(xa, ya0), (xb, yb0)]
            poli += [(xb, y) for y in puntos_x[xb] if yb0 + EPS < y < yb1 - EPS]
            poli += [(xb, yb1), (xa, ya1)]
            poli += [(xa, y) for y in reversed(puntos_x[xa]) if ya0 + EPS < y < ya1 - EPS]
            # quitar repetidos (trapecio degenerado en triangulo)
            limpio = []
            for p in poli:
                if not limpio or abs(limpio[-1][0] - p[0]) > EPS or abs(limpio[-1][1] - p[1]) > EPS:
                    limpio.append(p)
            if abs(limpio[0][0] - limpio[-1][0]) < EPS and abs(limpio[0][1] - limpio[-1][1]) < EPS:
                limpio.pop()
            cx = sum(p[0] for p in limpio) / len(limpio)
            cy = sum(p[1] for p in limpio) / len(limpio)
            for i in range(len(limpio)):
                p, q = limpio[i], limpio[(i + 1) % len(limpio)]
                tris.append(((cx, cy, z1), (p[0], p[1], z1), (q[0], q[1], z1)))
                tris.append(((cx, cy, z0), (q[0], q[1], z0), (p[0], p[1], z0)))
    # Paredes laterales, partidas en cada punto de evento que cae sobre la arista
    for e in aristas:
        (xa, ya), (xb, yb) = e
        if xa == xb:
            lo, hi = min(ya, yb), max(ya, yb)
            ys = [y for y in puntos_x[xa] if lo + EPS < y < hi - EPS]
            ys = ys if ya < yb else list(reversed(ys))
            pts = [(xa, ya)] + [(xa, y) for y in ys] + [(xb, yb)]
        else:
            lo, hi = min(xa, xb), max(xa, xb)
            inter = [x for x in xs if lo + EPS < x < hi - EPS]
            inter = inter if xa < xb else list(reversed(inter))
            pts = [(xa, ya)] + [(x, _r(y_en(e, x))) for x in inter] + [(xb, yb)]
        for i in range(len(pts) - 1):
            p, q = pts[i], pts[i + 1]
            tris.append(((p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1)))
            tris.append(((p[0], p[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)))
    return tris


def transformar(tris, f, invertir=False):
    out = []
    for t in tris:
        a, b, c = (f(*p) for p in t)
        out.append((a, c, b) if invertir else (a, b, c))
    return out


def stl_binario(ruta, tris, nombre=b"mt417"):
    with open(ruta, "wb") as fh:
        fh.write(nombre.ljust(80, b" "))
        fh.write(struct.pack("<I", len(tris)))
        for a, b, c in tris:
            ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
            vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
            n = (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
            l = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) or 1.0
            fh.write(struct.pack("<12fH", n[0] / l, n[1] / l, n[2] / l, *a, *b, *c, 0))


def revisar_estanca(tris):
    """Cada arista debe aparecer exactamente una vez en cada sentido."""
    from collections import Counter
    cuenta = Counter()
    for t in tris:
        for i in range(3):
            a = tuple(round(v, 4) for v in t[i])
            b = tuple(round(v, 4) for v in t[(i + 1) % 3])
            cuenta[(a, b)] += 1
    malas = [k for k, n in cuenta.items() if n != 1 or cuenta.get((k[1], k[0]), 0) != 1]
    return len(malas)
