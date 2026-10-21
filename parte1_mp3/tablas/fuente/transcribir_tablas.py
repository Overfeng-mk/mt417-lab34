"""Transcribe las tablas normativas de ISO/IEC 11172-3 a archivos de texto.

Fuente: codigo de referencia ISO "dist10" (directorio lsf/encoder/tables),
copia publica en https://github.com/joncampbell123/iso-dist10

Uso: python transcribir_tablas.py <ruta a dist10/lsf> <carpeta tablas destino>
"""
import os
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
tab = os.path.join(src, "encoder", "tables")


def leer(nombre):
    with open(os.path.join(tab, nombre)) as f:
        return f.read()


# --- Ventana C[i] del banco de analisis (tabla C.1 / B.3) ---
vals = [float(v) for v in re.findall(r"C\[\s*\d+\]=\s*(-?\d+\.\d+)", leer("enwindow"))]
assert len(vals) == 512
with open(os.path.join(dst, "ventana_C.txt"), "w") as f:
    f.write("".join(f"{v:.9f}\n" for v in vals))

# --- Ventana D[i] de sintesis (solo para validar D = 32*C) ---
txt = open(os.path.join(src, "decoder", "tables", "dewindow")).read()
vals = [float(v) for v in re.findall(r"D\[\s*\d+\]=\s*(-?\d+\.\d+)", txt)]
assert len(vals) == 512
with open(os.path.join(dst, "ventana_D.txt"), "w") as f:
    f.write("".join(f"{v:.9f}\n" for v in vals))

# --- Particiones del modelo psicoacustico II (tablas D.3) ---
psy = leer("psy_data").splitlines()


def bloque(encabezado_re, ocurrencia=1):
    # en psy_data cada frecuencia aparece primero para bloques largos y luego para cortos
    vistos = 0
    for i, linea in enumerate(psy):
        if re.match(encabezado_re, linea.strip()):
            vistos += 1
            if vistos == ocurrencia:
                n = int(re.findall(r"=\s*(\d+)\s*$", linea.strip())[0]) + 1
                return psy[i + 1:i + 1 + n]
    raise ValueError(encabezado_re)


def numeros(lineas):
    filas = []
    for linea in lineas:
        filas.append([float(x) for x in re.findall(r"=\s*(-?\d+\.?\d*)", linea)])
    return filas


for fs in ("44100", "48000", "32000"):
    largos = numeros(bloque(rf"freq = {fs}\.0 partition = \d+", 1))
    cortos = numeros(bloque(rf"freq = {fs}\.0 partition = \d+", 2))
    sfb_l = numeros(bloque(rf"freq={fs}(\.0)? sb=20"))
    sfb_s = numeros(bloque(rf"freq={fs}(\.0)? sb=11"))
    with open(os.path.join(dst, f"psico_largos_{fs}.txt"), "w") as f:
        f.write("% No  lineas  minval  qthr  norm  bval\n")
        for r in largos:
            f.write(f"{int(r[0])} {int(r[1])} {r[2]} {r[3]} {r[4]} {r[5]}\n")
    with open(os.path.join(dst, f"psico_cortos_{fs}.txt"), "w") as f:
        f.write("% No  lineas  qthr  norm  SNR  bval\n")
        for r in cortos:
            f.write(f"{int(r[0])} {int(r[1])} {r[2]} {r[3]} {r[4]} {r[5]}\n")
    for nombre, filas in (("largos", sfb_l), ("cortos", sfb_s)):
        with open(os.path.join(dst, f"psico_a_sfb_{nombre}_{fs}.txt"), "w") as f:
            f.write("% sb  cbw  bu  bo  w1  w2\n")
            for r in filas:
                f.write(f"{int(r[0])} {int(r[1])} {int(r[2])} {int(r[3])} {r[4]} {r[5]}\n")

# --- Bandas de factores de escala (tabla B.8) ---
sfb = {
    "44100": ([0, 4, 8, 12, 16, 20, 24, 30, 36, 44, 52, 62, 74, 90, 110, 134, 162, 196, 238, 288, 342, 418, 576],
              [0, 4, 8, 12, 16, 22, 30, 40, 52, 66, 84, 106, 136, 192]),
    "48000": ([0, 4, 8, 12, 16, 20, 24, 30, 36, 42, 50, 60, 72, 88, 106, 128, 156, 190, 230, 276, 330, 384, 576],
              [0, 4, 8, 12, 16, 22, 28, 38, 50, 64, 80, 100, 126, 192]),
    "32000": ([0, 4, 8, 12, 16, 20, 24, 30, 36, 44, 54, 66, 82, 102, 126, 156, 194, 240, 296, 364, 448, 550, 576],
              [0, 4, 8, 12, 16, 22, 30, 42, 58, 78, 104, 138, 180, 192]),
}
for fs, (l, s) in sfb.items():
    with open(os.path.join(dst, f"sfb_largos_{fs}.txt"), "w") as f:
        f.write("".join(f"{v}\n" for v in l))
    with open(os.path.join(dst, f"sfb_cortos_{fs}.txt"), "w") as f:
        f.write("".join(f"{v}\n" for v in s))

# --- Coeficientes de reduccion de alias (tabla B.9) y pretab (tabla B.6) ---
with open(os.path.join(dst, "alias_ci.txt"), "w") as f:
    f.write("".join(f"{v}\n" for v in [-0.6, -0.535, -0.33, -0.185, -0.095, -0.041, -0.0142, -0.0037]))
with open(os.path.join(dst, "pretab.txt"), "w") as f:
    f.write("".join(f"{v}\n" for v in [0] * 11 + [1, 1, 1, 1, 2, 2, 3, 3, 3, 2]))

# --- Tablas de Huffman (tabla B.7) ---
hdir = os.path.join(dst, "huffman")
indice = []
actual = None
for linea in leer("huffcode").splitlines():
    linea = linea.strip()
    if not linea or linea.startswith("#"):
        continue
    if linea.startswith(".table"):
        n, xlen, ylen, linbits = map(int, linea.split()[1:5])
        actual = {"n": n, "xlen": xlen, "ylen": ylen, "linbits": linbits, "ref": n, "filas": []}
        indice.append(actual)
    elif linea.startswith(".reference"):
        actual["ref"] = int(linea.split()[1])
    elif linea.startswith(".end"):
        break
    else:
        actual["filas"].append(linea.split())

with open(os.path.join(hdir, "indice.txt"), "w") as f:
    f.write("% tabla  xlen  ylen  linbits  tabla_con_los_codigos\n")
    for t in indice:
        f.write(f"{t['n']} {t['xlen']} {t['ylen']} {t['linbits']} {t['ref']}\n")
for t in indice:
    if not t["filas"]:
        continue
    with open(os.path.join(hdir, f"tabla_{t['n']:02d}.txt"), "w") as f:
        if t["n"] >= 32:
            f.write("vwxy,hlen,hcod\n")
            for v, hlen, hcod in t["filas"]:
                f.write(f"{v},{hlen},{hcod}\n")
        else:
            f.write("x,y,hlen,hcod\n")
            for x, y, hlen, hcod in t["filas"]:
                f.write(f"{x},{y},{hlen},{hcod}\n")
print("tablas escritas en", dst)
