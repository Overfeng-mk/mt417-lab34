"""MT417, Braulio: controles matematicos del avance para el jueves 22.

Ejecutar desde cualquier carpeta: python /ruta/codigo/verificar_demostraciones_22.py
Requiere Python, NumPy, SciPy y Matplotlib. No codifica MP3 ni mide hardware.
Escribe solo en informe/control/verificacion_22 e informe/figuras.
Todas las muestras, reservas y probabilidades son ejemplos teoricos declarados.
"""
from pathlib import Path
import sys, json, math, itertools, heapq
import numpy as np
import scipy
from scipy.special import gammainc, gamma
from scipy.integrate import quad
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "control" / "verificacion_22"
FIG = ROOT.parent / "figuras"
OUT.mkdir(parents=True, exist_ok=True)
FIG.mkdir(exist_ok=True)
SEED, N = 41722, 1_000_000
rng = np.random.default_rng(SEED)
checks = []
results = {"alcance": "Matematica y ejemplos sinteticos; no resultados del codec",
           "semilla": SEED, "muestras_monte_carlo": N,
           "versiones": {"python": sys.version.split()[0], "numpy": np.__version__,
                        "scipy": scipy.__version__, "matplotlib": matplotlib.__version__}}

def check(name, condition):
    checks.append({"control": name, "ok": bool(condition)})
    if not condition:
        raise AssertionError(name)

def quantize(x, delta=1., alpha=.0946):
    """Signo por separado; nint no negativo = floor(z+1/2)."""
    q = np.maximum(0., np.floor((np.abs(x)/delta)**.75 + .5 - alpha))
    return np.sign(x)*q, np.sign(x)*delta*q**(4/3)

def laplace_mse(beta, alpha):
    """E[(|x|-q^(4/3))^2], Delta=1, |x| exponencial de media beta.

    Integra cada celda mediante sus momentos incompletos exactos;
    la unica truncacion es una cola de probabilidad menor que exp(-45).
    """
    k = np.arange(math.ceil((45*beta)**.75)+3, dtype=float)
    lo = np.maximum(k-.5+alpha, 0.)**(4/3)
    lo[0] = 0.
    hi = (k+.5+alpha)**(4/3)
    rec = k**(4/3)
    moments = [beta**s*gamma(s+1) *
               (gammainc(s+1, hi/beta)-gammainc(s+1, lo/beta))
               for s in range(3)]
    value = np.sum(moments[2]-2*rec*moments[1]+rec*rec*moments[0])
    return float(value), float(np.exp(-hi[-1]/beta))

def laplace_mse_quad(beta, alpha):
    """Integracion numerica independiente de los momentos incompletos."""
    total = 0.
    for k in range(math.ceil((45*beta)**.75)+3):
        lo = 0. if k == 0 else (k-.5+alpha)**(4/3)
        hi = (k+.5+alpha)**(4/3)
        r = k**(4/3)
        total += quad(lambda u: (u-r)**2*np.exp(-u/beta)/beta,
                      lo, hi, epsabs=1e-13, epsrel=1e-11)[0]
    return total

alpha_star = 2**(-.75)-.5
check("Umbral inicial optimo en amplitud = Delta/2",
      abs((.5+alpha_star)**(4/3)-.5) < 1e-14)
check("La constante de guia aproxima el primer umbral optimo",
      abs(alpha_star-.0946) < 4e-6)
betas = [.05, .1, .2, .3, .5, 1., 2., 4., 10.]
laplace_rows = []
for beta in betas:
    d0, tail0 = laplace_mse(beta, 0.)
    d1, tail1 = laplace_mse(beta, .0946)
    laplace_rows.append({"beta": beta, "D_sin": d0, "D_con": d1,
                        "cambio_porcentaje": 100*(d1/d0-1),
                        "cota_probabilidad_cola": max(tail0, tail1)})
check("Mejora laplaciana para b/Delta=0.2",
      laplace_rows[2]["D_con"] < laplace_rows[2]["D_sin"])
check("Contraejemplo laplaciano para b/Delta=2",
      laplace_rows[6]["D_con"] > laplace_rows[6]["D_sin"])
for beta in [.2, 1., 2., 10.]:
    discrepancies = [abs(laplace_mse(beta,a)[0]-laplace_mse_quad(beta,a))
                     for a in [0., .0946]]
    check(f"Integracion independiente, beta={beta}", max(discrepancies) < 2e-11)

z = rng.laplace(0., 1., N)  # misma realizacion para ambas variantes
monte_carlo = []
for beta in [.2, 1., 2., 10.]:
    x = beta*z
    _, x0 = quantize(x, alpha=0.)
    _, x1 = quantize(x, alpha=.0946)
    e0, e1 = (x-x0)**2, (x-x1)**2
    dif = e1-e0
    exact = laplace_mse(beta,.0946)[0]-laplace_mse(beta,0.)[0]
    se = float(np.std(dif, ddof=1)/np.sqrt(N))
    check(f"Diferencia Monte Carlo a menos de 6 errores estandar, beta={beta}",
          abs(float(np.mean(dif))-exact) < 6*se)
    u = np.abs(x)
    k = np.floor(u**.75)
    rlo, rhi = k**(4/3), (k+1)**(4/3)
    rbest = np.where(u <= (rlo+rhi)/2, rlo, rhi)
    check(f"Umbrales punto medio minimizan cada error, beta={beta}",
          np.all((u-rbest)**2 <= np.minimum(e0,e1)+2e-12))
    monte_carlo.append({"beta": beta, "D_sin": float(np.mean(e0)),
                       "D_con": float(np.mean(e1)), "diferencia": float(np.mean(dif)),
                       "diferencia_integral": exact, "error_estandar_diferencia": se})
results["cuantificacion"] = {"alpha_primer_umbral": alpha_star,
                            "integrales": laplace_rows, "monte_carlo": monte_carlo}

p = np.array([.4,.3,.2,.1])
codes = {"A":"0", "B":"10", "C":"110", "D":"111"}
lengths = np.array([len(v) for v in codes.values()])
H, L = float(-np.sum(p*np.log2(p))), float(p@lengths)
pool = list(p); heapq.heapify(pool); merge_cost=0.
while len(pool)>1:
    q=heapq.heappop(pool)+heapq.heappop(pool)
    merge_cost += q; heapq.heappush(pool,q)
possible = [float(p@np.array(ls)) for ls in itertools.product(range(1,4),repeat=4)
            if sum(2.**(-l) for l in ls)<=1+1e-14]
check("Huffman: costo por fusiones = longitud media", abs(merge_cost-L)<1e-14)
check("Huffman: minimo entre longitudes admisibles para cuatro simbolos",
      abs(min(possible)-L)<1e-14)
check("Huffman: cota H <= L < H+1 del ejemplo", H <= L < H+1)
check("Huffman: ninguna palabra es prefijo de otra",
      all(not a.startswith(b) for a in codes.values() for b in codes.values() if a!=b))
results["huffman"]={"probabilidades":p.tolist(),"codigos":codes,
                    "H_bits_simbolo":H,"L_bits_simbolo":L,"redundancia":L-H}

def padding(rate, fs, n):
    """rate en bit/s, fs en muestras/s. Fase inicial del acumulador = 0."""
    base, rem = divmod(144*rate, fs)
    acc=0; bits=[]; sizes=[]
    for _ in range(n):
        acc += rem
        pad=int(acc>=fs)
        if pad: acc-=fs
        bits.append(pad); sizes.append(base+pad)
    return np.array(sizes), np.array(bits)

pad_rows=[]
for rate in [64000,96000,128000,192000]:
    size, pad=padding(rate,44100,49)
    # Comprobacion entera: discrepancia acumulada en bytes menor que uno.
    num=144*rate*np.arange(1,50)-44100*np.cumsum(size)
    check(f"Padding {rate}: presupuesto acumulado a menos de un byte",
          np.all((num>=0)&(num<44100)))
    check(f"Padding {rate}: tasa exacta al cerrar periodo de 49 tramas",
          int(np.sum(size))*8 == rate*1.28)
    pad_rows.append({"R_kbit_s":rate//1000,"L_base":int(size.min()),
                     "L_rellena":int(size.max()),"rellenas_de_49":int(pad.sum()),
                     "bytes_49":int(size.sum())})
results["padding"]=pad_rows

sizes,_=padding(128000,44100,5)
capacity=sizes-4-17   # MPEG-1 mono, sin CRC; incluye 1 byte de padding si existe
demand=np.array([280,320,520,450,300])
rb=[]; ra=[]; r=0
for c,d in zip(capacity,demand):
    rb.append(r); r += int(c)-int(d); ra.append(r)
rb,ra=np.array(rb),np.array(ra)
physical=np.r_[0,np.cumsum(capacity)]
logical=np.r_[0,np.cumsum(demand)]
check("Reserva: nunca negativa ni mayor que 511 bytes", np.all((ra>=0)&(ra<=511)))
check("Reserva: main_data_begin coincide con distancia en flujo principal",
      np.array_equal(physical[:-1]-logical[:-1],rb))
check("Reserva: conservacion del presupuesto", demand.sum()==capacity.sum()-ra[-1])
check("Reserva: transitorio ilustrativo usa mas de su capacidad fisica",
      demand[2]>capacity[2] and demand[2]-capacity[2]<=rb[2])
reserve_rows=[{"trama":i+1,"L":int(sizes[i]),"C":int(capacity[i]),
               "D":int(demand[i]),"R_antes":int(rb[i]),"R_despues":int(ra[i])}
              for i in range(5)]
results["reserva_ejemplo_sintetico"]=reserve_rows

def decode_toy(bits):
    inverse={v:k for k,v in codes.items()}
    word=""; result=""
    for bit in bits:
        word += bit
        if word in inverse:
            result += inverse[word]; word=""
    return result,word

message="ABCDA"
original="".join(codes[ch] for ch in message)
corrupt=original[:1]+str(1-int(original[1]))+original[2:]
decoded,remainder=decode_toy(corrupt)
check("Error Huffman: ejemplo con cambio de numero de simbolos",
      decode_toy(original)==(message,"") and (decoded,remainder)==("AAACDA",""))
ber_rows=[{"p":pbit, "N":397*8, "media_errores":397*8*pbit,
           "prob_al_menos_uno":-math.expm1(397*8*math.log1p(-pbit))}
          for pbit in [1e-5,1e-4]]
results["errores"]={"original":original,"corrupto":corrupt,
                   "mensaje":message,"decodificado":decoded,"ber_ejemplo":ber_rows}

energy=np.array([1.,.01]); threshold=np.array([.01,1e-5])
errorA=np.array([.001,0.]); errorB=np.array([0.,.001])
snrA=10*np.log10(energy.sum()/errorA.sum())
snrB=10*np.log10(energy.sum()/errorB.sum())
with np.errstate(divide="ignore"):
    nmrA=10*np.log10(errorA/threshold); nmrB=10*np.log10(errorB/threshold)
check("SNR: igual energia de error produce igual SNR global", abs(snrA-snrB)<1e-14)
check("SNR: mismo SNR, distinto cumplimiento de mascara",
      np.all(errorA<=threshold) and np.any(errorB>threshold))
results["snr_ejemplo"]={"energia":energy.tolist(),"umbrales_ilustrativos":threshold.tolist(),
                       "error_A":errorA.tolist(),"error_B":errorB.tolist(),
                       "SNR_ambas_dB":float(snrA),
                       "NMR_max_A_dB":float(np.max(nmrA)),
                       "NMR_max_B_dB":float(np.max(nmrB))}

mic_rows=[]
for fs in [16000,32000,44100,48000]:
    mic_rows.append({"fs_Hz":fs,"Nyquist_Hz":fs/2,"banda_digital_Hz":.423*fs,
                     "SCK_Hz":64*fs,"T_bloque_ms":256/fs*1000,
                     "PCM16_mono_bytes_s":2*fs})
check("INMP441: reloj a 32 kHz dentro de limites publicados",
      .5e6 <= 64*32000 <= 3.2e6 and 7.8e3<=32000<=50e3)
check("INMP441: limite de banda digital a 32 kHz", abs(.423*32000-13536)<1e-10)
check("Contrato: duracion de 256 muestras a 32 kHz = 8 ms", 256/32000 == .008)
results["INMP441_calculos"]={"filas":mic_rows,
                            "fs_min_para_15k_en_banda_digital":15000/.423,
                            "reduccion_pcm32_frente441_porcentaje":100*(1-32000/44100),
                            "amplitud_pico_a_94dBSPL":10**(-26/20),
                            "rms_a_94dBSPL":10**(-26/20)/np.sqrt(2),
                            "retardo_filtro_32k_ms":17.2/32000*1000}

plt.rcParams.update({"font.family":"DejaVu Sans","font.size":10,
                     "axes.spines.top":False,"axes.spines.right":False,
                     "pdf.fonttype":42, "savefig.bbox":"tight"})
fig,axes=plt.subplots(2,1,figsize=(6.4,6.8),layout="constrained")
u=np.linspace(0,2.2,4000)
axes[0].plot(u,u,color=".65",lw=1,label="Identidad")
for a,color,lab in [(0.,"#32699b","Sin desplazamiento"),
                     (.0946,"#b25432","Con −0,0946")]:
    _,xh=quantize(u,alpha=a)
    axes[0].plot(u,xh,color=color,label=lab,lw=1.6)
axes[0].set(xlabel="Amplitud de entrada |xr| / Δ",
            ylabel="Amplitud reconstruida / Δ",
            title="P4(a): cuantificador de la guía (Δ = 1)")
axes[0].legend(fontsize=9); axes[0].grid(alpha=.2)
grid=np.geomspace(.05,10,150)
change=np.array([100*(laplace_mse(b,.0946)[0]/laplace_mse(b,0)[0]-1) for b in grid])
axes[1].semilogx(grid,change,color="#32699b")
axes[1].scatter([r["beta"] for r in laplace_rows],
                [r["cambio_porcentaje"] for r in laplace_rows],s=16,color="#b25432")
axes[1].axhline(0,color=".4",lw=1)
axes[1].set(xlabel="Escala laplaciana β = b / Δ (sin unidad)",
            ylabel="Cambio del ECM reconstruido (%)",
            title="Negativo: mejora; positivo: empeoramiento")
axes[1].grid(alpha=.2,which="both")
fig.savefig(FIG/"figP4_cuantizacion_teoria.pdf");plt.close(fig)

fig,ax=plt.subplots(figsize=(6.4,3.0),layout="constrained")
colors=["#496c8e","#538c8c","#b98b39","#995d6e","#64804e"]
for i,(c,d) in enumerate(zip(capacity,demand)):
    for y,start,width,lab in [(1.05,physical[i],c,f"T{i+1}"),
                              (.25,logical[i],d,f"U{i+1}")]:
        ax.broken_barh([(start,width)],(y,.48),facecolors=colors[i],
                       edgecolor="white",lw=1)
        ax.text(start+width/2,y+.24,lab,color="white",ha="center",va="center",fontsize=9)
ax.broken_barh([(logical[-1],physical[-1]-logical[-1])],(.25,.48),
               facecolors="none",edgecolor=".4",hatch="///")
ax.set(yticks=[.49,1.29],yticklabels=["Datos lógicos U","Tramas físicas T"],
       xlabel="Posición en el flujo de datos principales (bytes)",
       title="P4(f): ejemplo sintético, 128 kbit/s, mono, sin CRC",
       ylim=(0,1.75),xlim=(0,physical[-1]))
fig.savefig(FIG/"figP4_reserva_teoria.pdf");plt.close(fig)

fig,ax=plt.subplots(figsize=(6.4,3.4),layout="constrained")
fsarr=np.array([16000,32000,44100,48000])
for i,fs in enumerate(fsarr):
    ax.plot([1000,.423*fs],[i,i],color="#32699b",lw=3,
            label="Banda pasante del filtro digital (extremo superior)" if i==0 else None)
ax.scatter(.423*fsarr,np.arange(4),color="#32699b",s=35,marker="o")
ax.scatter(fsarr/2,np.arange(4),color="#b25432",s=45,marker="|",
           label="Nyquist, fs/2")
ax.axvline(15000,color=".35",ls="--",lw=1.2,
           label="15 kHz: punto −3 dB de respuesta nominal publicada")
ax.set_xscale("log");ax.set_xlim(1000,28000)
ax.set(yticks=range(4),yticklabels=["16 kHz","32 kHz","44,1 kHz","48 kHz"],
       xlabel="Frecuencia de la señal (Hz, escala logarítmica)",
       ylabel="Frecuencia de muestreo",title="P7(a): límites publicados y calculados")
ax.grid(axis="x",which="both",alpha=.2);ax.legend(loc="upper left",fontsize=8,
                                                        bbox_to_anchor=(0,-.25))
fig.savefig(FIG/"figP7_limites_muestreo_teoria.pdf");plt.close(fig)

def tex_table(filename, rows):
    headings = {
        "laplace.tex": (4, r"$\beta=b/\Delta$ & $D_0/\Delta^2$ & $D_{0.0946}/\Delta^2$ & Cambio"),
        "padding.tex": (5, r"$R$ (kbit/s) & Base (B) & Rellena (B) & Rellenas / 49 & Total (B)"),
        "reserva.tex": (6, r"$t$ & $L_t$ & $C_t$ & $D_t$ & $R_{t-1}$ & $R_t$"),
        "microfono.tex": (5, r"$f_s$ (kHz) & Nyquist (kHz) & $0.423f_s$ (kHz) & SCK (MHz) & Bloque (ms)")
    }
    ncols, header = headings[filename]
    content = (r"\begin{tabular}{"+"r"*ncols+r"}\toprule"+"\n"+
               header+r"\\\midrule"+"\n"+
               "\n".join(" & ".join(r)+r" \\" for r in rows)+"\n"+
               r"\bottomrule\end{tabular}"+"\n")
    (OUT/filename).write_text(content, encoding="utf-8")
tex_table("laplace.tex",[[f'{r["beta"]:g}',f'{r["D_sin"]:.8f}',f'{r["D_con"]:.8f}',
                         f'{r["cambio_porcentaje"]:+.3f}\\%' ] for r in laplace_rows])
tex_table("padding.tex",[[str(r[k]) for k in ["R_kbit_s","L_base","L_rellena",
                                            "rellenas_de_49","bytes_49"]] for r in pad_rows])
tex_table("reserva.tex",[[str(r[k]) for k in ["trama","L","C","D","R_antes","R_despues"]]
                        for r in reserve_rows])
tex_table("microfono.tex",[[f'{r["fs_Hz"]/1000:g}',f'{r["Nyquist_Hz"]/1000:g}',
                           f'{r["banda_digital_Hz"]/1000:g}',f'{r["SCK_Hz"]/1e6:g}',
                           f'{r["T_bloque_ms"]:.3f}'] for r in mic_rows])
results["controles"]=checks
(OUT/"resultados.json").write_text(json.dumps(results,ensure_ascii=False,indent=2)+"\n",
                                   encoding="utf-8")
(OUT/"VERIFICACION_22.txt").write_text(
    f"CONTROLES MATEMATICOS INTERNOS: {len(checks)} / {len(checks)} satisfactorios.\n"
    f"Semilla {SEED}; N Monte Carlo = {N}; Delta = 1.\n"
    "No es una ejecucion del codec, una medicion ni una prueba de escucha.\n"
    "La version MATLAB se proporciona como apoyo y no se ha ejecutado aqui.\n\n"+
    "\n".join("OK  "+c["control"] for c in checks)+"\n",encoding="utf-8")
print(f"{len(checks)} controles satisfactorios. Evidencia: {OUT}")
print(f"ECM beta=0.2: {laplace_rows[2]['cambio_porcentaje']:+.6f}%; "
      f"beta=2: {laplace_rows[6]['cambio_porcentaje']:+.6f}%")
