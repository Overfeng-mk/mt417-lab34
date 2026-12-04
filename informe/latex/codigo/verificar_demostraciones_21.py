"""Verificacion algebraica propia; no implementa ni valida el codec del grupo.
Ejecutar desde cualquier carpeta. Requiere numpy y matplotlib.
Los coeficientes C del ensayo P1 son ARTIFICIALES, no la tabla ISO.
Los resultados internos se escriben en control/verificacion_21, no sustituyen
datos/resultados/P<n>.txt de la implementacion de Manuel.
"""
from pathlib import Path
import json
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/"control"/"verificacion_21"
FIG = ROOT.parent/"figuras"
OUT.mkdir(parents=True, exist_ok=True)
FIG.mkdir(exist_ok=True)
rng = np.random.default_rng(41721)
checks = []
def check(name, error, tol=1e-11):
    error = float(error)
    assert np.isfinite(error) and error <= tol, (name,error,tol)
    checks.append(dict(prueba=name,error=error,tolerancia=tol))

# P1: equivalencia en un estado de FIFO definido.
i = np.arange(512); m=np.arange(32)[:,None]; k=np.arange(64)
C=rng.normal(size=512); X=rng.normal(size=512)
M=np.cos((2*m+1)*(k-16)*np.pi/64)
S=M@(C*X).reshape(8,64).sum(axis=0)
h=(-1.)**(i//64)*C
H=h*np.cos((2*m+1)*(i-16)*np.pi/64)
check("P1a: directo y polifasico, C artificial",np.max(abs(H@X-S)))
cost=dict(directo_todas_salidas=16384,directo_diezmado=512,
          polifasico=80,factor_frente_directo_diezmado=6.4,
          reduccion_porcentual=84.375,sumas_polifasico=77)

def bark(f):
    return 13*np.arctan(.00076*f)+3.5*np.arctan((f/7500)**2)
def dbark(f):
    return 13*.00076/(1+(.00076*f)**2)+(7*f/7500**2)/(1+(f/7500)**4)
def ath(f):
    u=np.asarray(f)/1000
    return 3.64*u**(-.8)-6.5*np.exp(-.6*(u-3.3)**2)+.001*u**4

# P2b: predictor ideal y FFT Hann periodica de un tono centrado en un bin.
ctones={}
for N in (1024,256):
    hop=N//2; bin0=13; n=np.arange(N)
    w=.5-.5*np.cos(2*np.pi*n/N)
    spectra=[]
    for t in range(3):
        x=np.cos(2*np.pi*bin0*(n+t*hop)/N+.37)
        spectra.append(np.fft.fft(w*x)[bin0])
    r=np.abs(spectra); phi=np.angle(spectra)
    rp=2*r[1]-r[0]; pp=2*phi[1]-phi[0]
    c=abs(spectra[2]-rp*np.exp(1j*pp))/(r[2]+abs(rp))
    ctones[str(N)]=float(c)
    check(f"P2b: c tono Hann N={N}",c,1e-12)
delta=rng.uniform(-np.pi,np.pi,200000)
crandom=abs(np.sin(delta/2))
random_result=dict(media_muestral=float(crandom.mean()),
                   media_teorica=float(2/np.pi),
                   fraccion_c_ge_05=float(np.mean(crandom>=.5)),
                   probabilidad_teorica=2/3)
# La media Monte Carlo es ilustrativa: no se prueba igualdad determinista.
energies=np.array([1.,9.]); c=np.array([.8,.1]); weights=np.array([.25,1.])
weighted=np.sum(weights*energies*c)/np.sum(weights*energies)
check("P2c: promedio ponderado de ejemplo",abs(weighted-1.1/9.25),1e-15)

# P3: matriz coseno y operadores analisis-sintesis.
def cosine(N):
    n=np.arange(2*N); k=np.arange(N)[:,None]
    return np.cos(np.pi/(4*N)*(2*n+1+N)*(2*k+1))
def sine(N):
    return np.sin(np.pi/(2*N)*(np.arange(2*N)+.5))
N=18; J=np.fliplr(np.eye(N))
Q=np.block([[np.eye(N)-J,np.zeros((N,N))],
            [np.zeros((N,N)),np.eye(N)+J]])
C18=cosine(18)
check("P3a: identidad 2/N C^T C",np.max(abs(2/N*C18.T@C18-Q)))
L=sine(18)
I=np.r_[L[:18],np.ones(6),sine(6)[6:],np.zeros(6)]
P=np.r_[np.zeros(6),sine(6)[:6],np.ones(6),L[18:]]
Ws=sine(6)
E=np.r_[np.zeros(6),Ws[:6],np.ones(12),Ws[6:],np.zeros(6)]
windows={"L":L,"I":I,"C":E,"P":P}
ops={}
for key in ("L","I","P"):
    A=C18*windows[key][None,:]
    ops[key]=(2/18)*A.T@A
# Bloque corto REAL: tres matrices 6x12 en 6, 12 y 18.
Kshort=np.zeros((36,36))
for start in (6,12,18):
    A=cosine(6)*Ws[None,:]
    Kshort[start:start+12,start:start+12]+=(2/6)*A.T@A
ops["C"]=Kshort
check("P3b: operador corto real y envolvente equivalente",
      np.max(abs(Kshort-E[:,None]*Q*E[None,:])))
rows=[]
for ka in ("L","I","C","P"):
    for kb in ("L","I","C","P"):
        a,b=windows[ka],windows[kb]
        gain=a[18:]**2+b[:18]**2-1
        alias=a[18:]*a[18:][::-1]-b[:18]*b[:18][::-1]
        err_matrix=np.max(abs(ops[ka][18:,18:]+ops[kb][:18,:18]-np.eye(18)))
        rows.append(dict(par=ka+"-"+kb,ganancia=float(max(abs(gain))),
                         alias=float(max(abs(alias))),matriz=float(err_matrix)))
        # La ecuacion (8) y el operador completo deben coincidir.
        analytic=np.diag(gain)+np.diag(alias)@J
        actual=ops[ka][18:,18:]+ops[kb][:18,:18]-np.eye(18)
        check("P3b: ecuacion (8) frente a operador "+ka+"-"+kb,
              np.max(abs(analytic-actual)))
usual=["L-L","L-I","I-C","C-C","C-P","P-L"]
for row in rows:
    if row["par"] in usual+["P-I","I-P"]:
        check("P3b: reconstruccion en frontera "+row["par"],row["matriz"])
assert next(r for r in rows if r["par"]=="L-C")["matriz"]>.1
assert next(r for r in rows if r["par"]=="C-L")["matriz"]>.1

# Reconstruccion completa con todos los estados y casos de retorno.
sequence=["L","L","I","C","C","P","L","I","C","P","I","C","P","L","L"]
x=rng.normal(size=18*(len(sequence)+1)); y=np.zeros_like(x)
for frame,kind in enumerate(sequence):
    start=18*frame
    # Se aplica el operador construido con matrices MDCT e IMDCT reales.
    y[start:start+36]+=ops[kind]@x[start:start+36]
check("P3a-b: reconstruccion de secuencia completa sin bordes",
      np.max(abs(x[18:-18]-y[18:-18])))

# P3c: invertir en impares es una involucion y corrige el plegamiento.
S=rng.normal(size=(18,32))
signs=(-1.)**(np.arange(18)[:,None]*np.arange(32)[None,:])
check("P3c: aplicar dos veces la inversion",np.max(abs(S*signs*signs-S)),0)
nu=.3*np.pi
check("P3c: orientacion impar tras modulacion",abs(abs((np.pi+nu)-2*np.pi+np.pi)-nu),1e-14)

# P3d: prueba universal con ocho ci de ensayo, NO tabla normativa.
csamples=np.linspace(-.7,.4,8)
for index,ci in enumerate(csamples):
    cs=1/np.sqrt(1+ci*ci);ca=ci*cs
    R=np.array([[cs,ca],[-ca,cs]])
    check("P3d: ortogonalidad ci de ensayo "+str(index),np.max(abs(R.T@R-np.eye(2))),1e-14)
    check("P3d: determinante ci de ensayo "+str(index),abs(np.linalg.det(R)-1),1e-14)
    q=rng.normal(size=2)
    check("P3d: inversa transpuesta ci de ensayo "+str(index),np.max(abs(R.T@(R@q)-q)),1e-14)

fs=44100.; fsb=fs/32
resolution={str(N):dict(N=N,fs_subbanda=fsb,soporte_ms=2000*N/fsb,
                       salto_ms=1000*N/fsb,separacion_hz=fsb/(2*N)) for N in (18,6)}
frequencies=np.array([100.,1000.,5000.,10000.,20000.])
bark_table=[dict(f=float(f),z=float(bark(f)),tercio_bark_hz=float(1/(3*dbark(f))),
                 ATH=float(ath(f))) for f in frequencies]
data=dict(semilla=41721,checks=checks,costos=cost,c_tono=ctones,fase_aleatoria=random_result,
          promedio_ponderado=float(weighted),bark=bark_table,fronteras=rows,
          resoluciones=resolution,
          gamma_t0=float(np.exp(-.299/.43)),gamma_t1=float(np.exp(-1.299/.43)),
          fraccion_ruido_tonal=float(10**(-2.9)),fraccion_ruido_ruidoso=float(10**(-.6)))
(OUT/"resultados.json").write_text(json.dumps(data,indent=2,ensure_ascii=False)+"\n")
lines=["VERIFICACION ANALITICA PROPIA - 21/10/2026",
       "No son mediciones del codec ni validacion de las tablas ISO.",
       f"{len(checks)} comprobaciones satisfactorias.",
       "Criterio: maximo absoluto en float64; FFT solo para el contraste.",
       "MATLAB: archivo entregado para ejecutar, NO ejecutado en este entorno.",""]
lines += [f"{r['prueba']}: error={r['error']:.9e}; tolerancia={r['tolerancia']:.1e}" for r in checks]
lines += ["","FRONTERAS (ganancia, alias, operador)"]
lines += [f"{r['par']}: {r['ganancia']:.9e}, {r['alias']:.9e}, {r['matriz']:.9e}" for r in rows]
lines += ["","Fase aleatoria: "+str(random_result),"","Bark: "+str(bark_table)]
(OUT/"VERIFICACION_21.txt").write_text("\n".join(lines)+"\n")

# Tablas para incorporar exactamente los errores calculados en el PDF.
tex=[r"\begin{tabular}{lrrr}\toprule Frontera & $e_g$ & $e_a$ & $e_K$\\\midrule"]
for r in rows:
    tex.append(f"{r['par']} & {r['ganancia']:.2e} & {r['alias']:.2e} & {r['matriz']:.2e}"+r"\\")
tex.append(r"\bottomrule\end{tabular}")
(OUT/"fronteras.tex").write_text("\n".join(tex)+"\n")
tex=[r"\begin{tabular}{rrrr}\toprule $f$ (Hz) & $z(f)$ (Bark) & $\Delta f_{1/3}$ (Hz) & $T_q$ (dB SPL)\\\midrule"]
for r in bark_table:
    tex.append(f"{r['f']:.0f} & {r['z']:.3f} & {r['tercio_bark_hz']:.2f} & {r['ATH']:.3f}"+r"\\")
tex.append(r"\bottomrule\end{tabular}")
(OUT/"bark.tex").write_text("\n".join(tex)+"\n")

plt.rcParams.update({"font.size":10,"font.family":"DejaVu Sans",
                     "axes.spines.top":False,"axes.spines.right":False})
f=np.geomspace(20,20000,1000)
fig,axes=plt.subplots(2,1,figsize=(6.5,5.5),sharex=True)
axes[0].semilogx(f,bark(f),color="#1b5a85");axes[0].set_ylabel("Tasa (Bark)")
axes[0].set_title("Escala de bandas criticas y umbral absoluto")
axes[1].semilogx(f,ath(f),color="#ac6723");axes[1].set_ylabel("Umbral (dB SPL)")
axes[1].set_xlabel("Frecuencia (Hz)")
for ax in axes:ax.grid(True,which="both",alpha=.25);ax.set_xlim(20,20000)
fig.tight_layout();fig.savefig(FIG/"figP2_bark_ath_teoria.pdf");plt.close(fig)
fig,axes=plt.subplots(4,1,figsize=(6.5,6.2),sharex=True)
for ax,key,title in zip(axes,["L","I","C","P"],["Larga (36 muestras)","Inicio (36 muestras)",
                                                     "Corta: tres ventanas de 12","Parada (36 muestras)"]):
    if key=="C":
        for j,start in enumerate((6,12,18)):
            markerline,stemlines,baseline=ax.stem(np.arange(12)+start,Ws,
                linefmt=f"C{j}-",markerfmt=f"C{j}o",basefmt=" ",label=f"Ventana {j+1}")
            plt.setp(markerline,markersize=3)
        ax.legend(fontsize=7,ncol=3,loc="upper right")
    else:
        markerline,stemlines,baseline=ax.stem(np.arange(36),windows[key],
                                             linefmt="C0-",markerfmt="C0o",basefmt=" ")
        plt.setp(markerline,markersize=3)
    ax.set(title=title,ylabel="Peso");ax.set_ylim(-.05,1.2);ax.grid(alpha=.2)
axes[-1].set_xlabel("Indice n (muestras de subbanda)")
fig.tight_layout();fig.savefig(FIG/"figP3_ventanas_teoria.pdf");plt.close(fig)
print(f"{len(checks)} comprobaciones satisfactorias.")
print("Fronteras de error < 1e-11:",[r["par"] for r in rows if r["matriz"]<1e-11])
print("Ejemplo aleatorio:",random_result)
print("Bark:",bark_table)
