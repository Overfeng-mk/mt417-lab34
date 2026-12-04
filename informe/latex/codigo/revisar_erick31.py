#!/usr/bin/env python3
"""Análisis reproducible de las mediciones del 29-30/10/2026.

Ejecutar desde cualquier carpeta con Python 3, NumPy, SciPy y Matplotlib.
Lee las fuentes sin modificarlas. Escribe resultados propios en
datos/resultados/revision_erick31 y figuras figE31_* en informe/figuras.
Los resultados del 25/10 y el firmware no se sobrescriben.
"""
from pathlib import Path
import csv, hashlib, json, re, struct, sys
import numpy as np
import scipy
from scipy import signal
from scipy.io import wavfile
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

ROOT = Path(__file__).resolve().parents[3]
MED = ROOT/'datos/mediciones'
OUT = ROOT/'datos/resultados/revision_erick31'
FIG = ROOT/'informe/figuras'
OUT.mkdir(parents=True, exist_ok=True)
FIG.mkdir(parents=True, exist_ok=True)
used = {}
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,
                     'axes.spines.top':False,'axes.spines.right':False,
                     'pdf.fonttype':42, 'savefig.bbox':'tight'})

def source(p):
    p=Path(p); data=p.read_bytes()
    used[p.relative_to(ROOT).as_posix()]=hashlib.sha256(data).hexdigest()
    return data

def table(name, rows):
    with (OUT/name).open('w', newline='', encoding='utf-8') as f:
        w=csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)

def savefig(name):
    plt.savefig(FIG/(name+'.pdf')); plt.close()

def chunks(data):
    assert data[:4]==b'RIFF' and data[8:12]==b'WAVE'
    assert struct.unpack_from('<I',data,4)[0]+8==len(data)
    r={};p=12
    while p+8<=len(data):
        tag=data[p:p+4];n=struct.unpack_from('<I',data,p+4)[0]
        r[tag]=data[p+8:p+8+n];p+=8+n+(n%2)
    return r

tab=source(ROOT/'parte2_firmware/matlab/ima_tablas.m').decode()
STEPS=list(map(int,re.findall(r'\d+',tab.split('paso = [')[1].split('];')[0])))
ADJUST=[-1,-1,-1,-1,2,4,6,8]
assert len(STEPS)==89

def decode_ima(blocks, length):
    y=[]
    for p in range(0,len(blocks),256):
        b=blocks[p:p+256]; assert len(b)==256
        pred,idx,reserved=struct.unpack_from('<hBB',b)
        assert idx<=88 and reserved==0
        y.append(pred)
        for byte in b[4:]:
            for c in [byte&15,byte>>4]:
                delta=((2*(c&7)+1)*STEPS[idx])//8
                pred=max(-32768,min(32767,pred+(-delta if c&8 else delta)))
                idx=max(0,min(88,idx+ADJUST[c&7]));y.append(pred)
    assert length<=len(y)
    return np.array(y[:length],dtype=np.int16)

def wav(p):
    data=source(p); c=chunks(data)
    tag,ch,fs,avg,align,bits=struct.unpack_from('<HHIIHH',c[b'fmt '])
    assert ch==1
    if tag==1:
        assert bits==16; y=np.frombuffer(c[b'data'],dtype='<i2')
    else:
        assert tag==17 and align==256 and bits==4
        length=struct.unpack_from('<I',c[b'fact'])[0]
        y=decode_ima(c[b'data'],length)
    info={'archivo':Path(p).name,'formato':tag,'fs_Hz':fs,'muestras':len(y),
          'duracion_s':len(y)/fs,'bytes':len(data),'saturadas':int(np.sum((y==-32768)|(y==32767)))}
    return fs,y.astype(float)/32768,info

def encode_ima(x):
    # Misma ecuación de reconstrucción y continuidad del índice que ima_adpcm_cod.m.
    xi=np.rint(np.clip(x,-1,32767/32768)*32768).astype(np.int16)
    padded=np.pad(xi,(0,(-len(xi))%505)); out=bytearray();idx=0
    for b in padded.reshape(-1,505):
        pred=int(b[0]);out.extend(struct.pack('<hBB',pred,idx,0)); codes=[]
        for val in b[1:]:
            d=int(val)-pred;c=8 if d<0 else 0;d=abs(d);q=STEPS[idx]
            if d>=q:c|=4;d-=q
            q//=2
            if d>=q:c|=2;d-=q
            q//=2
            if d>=q:c|=1
            v=((2*(c&7)+1)*STEPS[idx])//8
            pred=max(-32768,min(32767,pred+(-v if c&8 else v)))
            idx=max(0,min(88,idx+ADJUST[c&7]));codes.append(c)
        out.extend(codes[k]+16*codes[k+1] for k in range(0,504,2))
    return bytes(out)

def write_ima(path, blocks, fs, n):
    fmt=struct.pack('<HHIIHHHH',17,1,fs,fs*256//505,256,4,2,505)
    body=b'WAVE'+b'fmt '+struct.pack('<I',20)+fmt+b'fact'+struct.pack('<II',4,n)
    body+=b'data'+struct.pack('<I',len(blocks))+blocks
    path.write_bytes(b'RIFF'+struct.pack('<I',len(body))+body)

def metrics(x,y,fs):
    e=y-x;snr=10*np.log10(np.sum(x*x)/np.sum(e*e));n=round(.020*fs);K=len(x)//n
    E=np.sum(e[:K*n].reshape(K,n)**2,axis=1)
    X=np.sum(x[:K*n].reshape(K,n)**2,axis=1);active=X>X.max()*1e-5
    seg=np.mean(np.clip(10*np.log10(X[active]/np.maximum(E[active],np.finfo(float).eps)),-10,35))
    return {'SNR_dB':float(snr),'SNR_segmentada_dB':float(seg)}

def dwt(x,J=5):
    a=x.copy();c=np.zeros_like(a);end=len(a);r=np.sqrt(3)
    for j in range(J):
        e,o=a[::2],a[1::2];s1=e+r*o
        d1=o-r/4*s1-(r-2)/4*np.roll(s1,1)
        a=(r-1)/np.sqrt(2)*(s1-np.roll(d1,-1));d=(r+1)/np.sqrt(2)*d1
        c[end-len(d):end]=d;end-=len(d)
    c[:len(a)]=a;return c

def idwt(c,J=5):
    n=len(c)//2**J;a=c[:n].copy();idx=n;r=np.sqrt(3)
    for j in range(J):
        d=c[idx:idx+len(a)];idx+=len(a)
        d1=d*np.sqrt(2)/(r+1);s1=a*np.sqrt(2)/(r-1)+np.roll(d1,-1)
        o=d1+r/4*s1+(r-2)/4*np.roll(s1,1);e=s1-r*o
        a=np.empty(len(e)*2);a[::2]=e;a[1::2]=o
    return a

def denoise(x, mode='wola', kind='soft', bypass=False):
    N=1024;H=512;L=len(x)
    def block(z):
        c=dwt(z)
        if not bypass:
            lam=np.median(np.abs(c[N//2:]))/.6745*np.sqrt(2*np.log(N));d=c[N//32:]
            c[N//32:]=np.sign(d)*np.maximum(np.abs(d)-lam,0) if kind=='soft' else d*(np.abs(d)>lam)
        return idwt(c)
    if mode=='blocks':
        z=np.pad(x,(0,(-L)%N));return np.concatenate([block(b) for b in z.reshape(-1,N)])[:L]
    K=int(np.ceil(L/H))+1;z=np.pad(x,(H,K*H+N-L));y=np.zeros_like(z)
    w=np.sqrt(.5*(1-np.cos(2*np.pi*np.arange(N)/N)))
    for k in range(K):
        sl=slice(k*H,k*H+N);y[sl]+=w*block(w*z[sl])
    return y[H:H+L]

report={'versiones':{'Python':sys.version.split()[0],'NumPy':np.__version__,'SciPy':scipy.__version__,'Matplotlib':matplotlib.__version__}}

# P7(c): amplitud y presencia de los tonos, sin tratar la app como instrumento calibrado.
tones=[]
for f0 in [100,200,500,1000,2000,4000,6000,8000]:
    fs,x,info=wav(MED/f'P7c_tono_{f0}.wav');t=np.arange(len(x))/fs
    M=np.column_stack([np.sin(2*np.pi*f0*t),np.cos(2*np.pi*f0*t),np.ones(len(x))])
    c=np.linalg.lstsq(M,x,rcond=None)[0];ampl=float(np.hypot(*c[:2]));fit=M[:,:2]@c[:2]
    p=np.abs(np.fft.rfft((x-x.mean())*signal.windows.hann(len(x),sym=False)))**2
    peak=np.fft.rfftfreq(len(x),1/fs)[np.argmax(p)]
    tones.append({**info,'nominal_Hz':f0,'pico_principal_Hz':float(peak),
                  'amplitud_tono_dBFS':float(20*np.log10(ampl)),
                  'RMS_dBFS':float(20*np.log10(np.sqrt(np.mean(x*x)))),
                  'energia_tono_porcentaje':float(100*np.sum(fit*fit)/np.sum((x-x.mean())**2))})
table('P7c_tonos.csv',tones);report['P7c']=tones
fig,axs=plt.subplots(2,1,figsize=(7.4,6.2),layout='constrained')
f=[r['nominal_Hz'] for r in tones]
axs[0].semilogx(f,[r['amplitud_tono_dBFS'] for r in tones],'o-',label='Seno ajustado a frecuencia nominal')
axs[0].set(ylabel='Amplitud de pico (dBFS)',title='P7(c): tonos acústicos, referencia de la laptop a 30 cm')
axs[1].semilogx(f,[r['energia_tono_porcentaje'] for r in tones],'o-',color='#b15c21')
axs[1].set(ylabel='Energía del seno ajustado (%)',xlabel='Frecuencia nominal (Hz)',ylim=(-3,105))
for ax in axs:ax.grid(alpha=.3);ax.set_xticks(f);ax.set_xticklabels(f)
axs[0].legend(fontsize=8)
savefig('figE31_P7_tonos')

# P7(d): Welch por tramo, no se concatenan discontinuidades. Hann simétrica, 8192 muestras, 50%.
noise=[];weighted=0;total=0;raw=0
for path in sorted(MED.glob('P7d_silencio_48k_*.wav')):
    fs,x,info=wav(path);assert fs==48000;raw+=len(x);x=x[round(.05*fs):]
    f,p=signal.welch(x,fs,window=signal.windows.hann(8192,sym=True),nperseg=8192,noverlap=4096,detrend=False)
    weighted+=p*len(x);total+=len(x);noise.append({**info,'RMS_dBFS':float(20*np.log10(np.sqrt(np.mean(x*x))))})
P=weighted/total
def ra(f):
    f=np.asarray(f,dtype=float);f2=f*f
    return 12194**2*f2*f2/((f2+20.6**2)*np.sqrt((f2+107.7**2)*(f2+737.9**2))*(f2+12194**2))
A=(ra(f)/ra(1000))**2;band=(f>=20)&(f<=20000);df=f[1]-f[0]
pa=np.sum(P[band]*A[band])*df;pz=np.sum(P[band])*df
na=float(10*np.log10(pa/.5));nz=float(10*np.log10(pz/.5))
report['P7d']={'tramos':len(noise),'muestras_originales':raw,'duracion_original_s':raw/fs,
               'duracion_analizada_s':total/fs,'ruido_A_dBFS_seno':na,'ruido_Z_dBFS_seno':nz,
               'SNR_aparente_dBA':-26-na,'EIN_aparente_dBA_SPL':120+na,
               'referencia_dBFS':'seno de amplitud 1, potencia 0.5; diferente de 20 log10(RMS/1)',
               'limite':'Montaje y ambiente incluidos; sensibilidad nominal, no calibración acústica.'}
table('P7d_tramos.csv',noise)
fig,ax=plt.subplots(figsize=(7.4,3.5),layout='constrained')
ax.semilogx(f[1:],10*np.log10(P[1:]/.5),label='Sin ponderar',lw=.7)
ax.semilogx(f[1:],10*np.log10(P[1:]*A[1:]/.5),label='Ponderación A',lw=.8)
ax.set(xlim=(20,24000),ylim=(-155,-70),xlabel='Frecuencia (Hz)',ylabel='DEP (dBFS/Hz)',title='P7(d): siete tramos; 5.325 s analizados a 48 kHz')
ax.grid(alpha=.3);ax.legend();savefig('figE31_P7_ruido')

# P9(e): validación independiente de los quince puntos, sin reajustar con estos puntos.
v=list(csv.DictReader(source(MED/'P9e_validacion.csv').decode('utf-8-sig').splitlines()))
for row in v:
    for key in list(row):
        if key!='canal':row[key]=int(row[key])
    row['error_fabrica_mV']=row['mv_fabrica']-row['v_multimetro_mV']
    row['error_polinomio_mV']=row['mv_polinomio']-row['v_multimetro_mV']
def errors(rows,key):
    e=np.array([r[key] for r in rows]);return {'max_abs_mV':float(np.max(np.abs(e))),'RMS_mV':float(np.sqrt(np.mean(e*e))),'sesgo_mV':float(e.mean())}
report['P9e']={c:{'fabrica':errors([r for r in v if c=='todos' or r['canal']==c],'error_fabrica_mV'),
                  'polinomio':errors([r for r in v if c=='todos' or r['canal']==c],'error_polinomio_mV')}
                for c in ['todos','graves','medios','agudos']}
table('P9e_validacion_analisis.csv',v)
fig,axs=plt.subplots(1,3,figsize=(9,3.2),sharey=True,layout='constrained')
for ax,ch in zip(axs,['graves','medios','agudos']):
    rows=[r for r in v if r['canal']==ch]
    for key,label,style in [('error_fabrica_mV','Fábrica','o-'),('error_polinomio_mV','Polinomio','s-')]:
        ax.plot([r['v_multimetro_mV']/1000 for r in rows],[r[key] for r in rows],style,label=label)
    ax.axhline(0,color='k',lw=.5);ax.grid(alpha=.3);ax.set(title=ch.capitalize(),xlabel='Multímetro (V)')
axs[0].set_ylabel('Estimado - multímetro (mV)');axs[-1].legend(fontsize=8)
savefig('figE31_P9_validacion')

# P11(e): reproduce el estimador acústico documentado (Hann, +/-5 Hz, hasta Nyquist).
harm=[];spectra=[]
for name in ['P11e_max.wav','P11e_max_igualado.wav','P11e_dac.wav']:
    fs,x,info=wav(MED/name);w=signal.windows.hann(len(x),sym=False)
    f=np.fft.rfftfreq(len(x),1/fs);p=np.abs(np.fft.rfft((x-x.mean())*w))**2
    ids=np.flatnonzero((f>=700)&(f<=1300));k=ids[np.argmax(p[ids])]
    a,b,c=np.log(p[k-1:k+2]);d=.5*(a-c)/(a-2*b+c);f0=(k+d)*fs/len(x)
    mask=np.abs(f-f0)<=5;P1=p[mask].sum();ph=0;nh=0
    for h in range(2,int((fs/2-5)//f0)+1):
        ph+=p[np.abs(f-h*f0)<=5].sum();nh+=1
    harm.append({**info,'f0_Hz':float(f0),'RMS_dBFS':float(20*np.log10(np.sqrt(np.mean(x*x)))),
                 'armonicos_porcentaje':float(100*np.sqrt(ph/P1)),'armonicos_incluidos':nh})
    spectra.append((f,10*np.log10(np.maximum(p,1e-30)/np.max(p))))
report['P11e']=harm;table('P11e_armonicos.csv',harm)
fig,ax=plt.subplots(figsize=(7.4,3.7),layout='constrained')
for i,label in [(1,'MAX98357A, nivel ajustado'),(2,'DAC interno + PAM8403')]:
    f,p=spectra[i];ax.plot(f/1000,p,lw=.7,label=label)
ax.set(xlim=(0,16),ylim=(-90,5),xlabel='Frecuencia (kHz)',ylabel='Potencia relativa al pico (dB)',
       title='P11(e): comparación acústica alrededor de 925 Hz')
ax.legend(fontsize=9);ax.grid(alpha=.3);savefig('figE31_P11_espectros')

# P12: estadísticos calculados desde las líneas numéricas del registro.
eco=source(MED/'P12b_eco.txt').decode('utf-8-sig')
n=np.array([int(s) for s in re.findall(r'microfono: (\d+) muestras',eco)])
assert len(n)==4
report['P12b']={'muestras':n.tolist(),'media_ms':float(n.mean()/32),'desviacion_muestral_ms':float(n.std(ddof=1)/32),
               'desviacion_poblacional_ms':float(n.std()/32),'rango_ms':float(np.ptp(n)/32),
               'aire_ms':.22/343*1000,'sin_aire_ms':float(n.mean()/32-.22/343*1000)}
loadtext=source(MED/'P12c_carga.txt').decode('utf-8-sig')
loadrows=[];tasks=[]
sections=re.split(r'--- \d[b]?\)',loadtext)[1:]
names=['Monitor','Grabar PCM','MP3 L2 128','MP3 M2 320','RAM en espera','Wavelet en vivo']
for name,sec in zip(names,sections):
    a=re.search(r'Carga: nucleo 0 ([\d.]+) %, nucleo 1 ([\d.]+) %',sec)
    b=re.search(r'Memoria: interna libre (\d+) B \(minimo historico (\d+) B, bloque mayor (\d+) B\)',sec)
    loadrows.append({'modo':name,'CPU0_pct':float(a[1]),'CPU1_pct':float(a[2]),'heap_libre_B':int(b[1]),'heap_minimo_B':int(b[2]),'bloque_mayor_B':int(b[3])})
    for task,prio,core,cpu,stack in re.findall(r'^\s+(\w+)\s+(\d+)\s+(\d+)\s+([\d.]+)\s+(\d+) B',sec,re.M):
        tasks.append({'modo':name,'tarea':task,'prioridad':int(prio),'nucleo':int(core),'CPU_pct':float(cpu),'pila_libre_min_B':int(stack)})
assert len(loadrows)==6 and len(tasks)==66
report['P12c']=loadrows;table('P12c_modos.csv',loadrows);table('P12c_tareas.csv',tasks)
rt=source(MED/'P12d_resistencia.txt').decode('utf-8-sig')
cycles=[]
for vals in re.findall(r'^\[resistencia\] ciclo (\d+): perdidos (\d+), subdesbordes (\d+), RAM libre (\d+) B \(minimo (\d+) B\), fallos (\d+)',rt,re.M):
    cycles.append(dict(zip(['ciclo','perdidos_acumulados','contador_TX_incremento','heap_libre_B','heap_minimo_B','fallos'],map(int,vals))))
assert len(cycles)==24
table('P12d_ciclos.csv',cycles);report['P12d']={'ciclos':24,'perdidos':cycles[-1]['perdidos_acumulados'],'heap_inicial_B':156000,'heap_final_B':cycles[-1]['heap_libre_B'],'heap_minimo_B':min(r['heap_minimo_B'] for r in cycles),'fallos_reportados':cycles[-1]['fallos']}
fig,ax=plt.subplots(figsize=(7.4,3.3),layout='constrained')
ax.step([r['ciclo'] for r in cycles],[r['perdidos_acumulados'] for r in cycles],where='mid')
ax.set(xlabel='Ciclo',ylabel='Bloques de entrada perdidos',title='P12(d): acumulación durante 24 ciclos de resistencia',xticks=range(2,25,2));ax.grid(alpha=.3)
savefig('figE31_P12_resistencia')

# P13(c): p_j=2 E_j/N_j. Las fracciones de energía necesitan el factor N_j.
text=source(MED/'P13c_energias.txt').decode('utf-8-sig')
pattern=r'ENERGIA dB a5 ([\d.-]+) d5 ([\d.-]+) d4 ([\d.-]+) d3 ([\d.-]+) d2 ([\d.-]+) d1 ([\d.-]+)'
db=np.array([list(map(float,g)) for g in re.findall(pattern,text)]);assert db.shape==(20,6)
counts=np.array([32,32,64,128,256,512]);avg=(10**(db/10)).mean(0);energy=avg*counts/2
parts=energy/energy.sum()*100
rows=[{'banda':b,'coeficientes':int(counts[i]),'media_telemetria_dB':float(10*np.log10(avg[i])),
       'participacion_energia_pct':float(parts[i])} for i,b in enumerate(['a5','d5','d4','d3','d2','d1'])]
report['P13c']={'bandas':rows,'bajo_1k_pct':float(parts[:3].sum()),'muestras_telemetria':20,
               'alcance':'promedio de 20 tramas observadas cada 0.5 s; no integra todas las tramas de la canción'}
table('P13c_energias_corregidas.csv',rows)
fig,axs=plt.subplots(1,2,figsize=(9,3.7),layout='constrained')
for i,b in enumerate(['a5','d5','d4','d3','d2','d1']):axs[0].plot(np.arange(20)*.5,db[:,i],label=b,lw=1)
axs[0].set(xlabel='Tiempo desde primera línea (s)',ylabel='Potencia por coeficiente (dB)',title='Telemetría del ESP32')
axs[0].legend(ncol=3,fontsize=8);axs[0].grid(alpha=.3)
axs[1].bar([r['banda'] for r in rows],parts,color='#346e87')
axs[1].set(ylabel='Fracción de energía (%)',title='Corrección por número de coeficientes',ylim=(0,55));axs[1].grid(axis='y',alpha=.3)
savefig('figE31_P13_energias')

# P10(b,d): predicción y códec sobre UNA misma grabación PCM, nunca restar dos lecturas diferentes.
fs,voice,vi=wav(ROOT/'datos/grabaciones/voz.wav')
fa,va,ai=wav(ROOT/'datos/grabaciones/adpcm_voz.wav')
voiceinfo=[]
for x,info in [(voice,vi),(va,ai)]:
    z=x-x.mean();rho=float(np.dot(z[1:],z[:-1])/np.dot(z,z))
    voiceinfo.append({**info,'rho1':rho,'Gp_optimo_dB':float(10*np.log10(1/(1-rho*rho))),
                      'Gp_a1_dB':float(10*np.log10(1/(2*(1-rho))))})
blocks=encode_ima(voice);dec=decode_ima(blocks,len(voice)).astype(float)/32768
write_ima(OUT/'voz_referencia_ima.wav',blocks,fs,len(voice))
vm=metrics(voice,dec,fs);vm.update({'archivo_PCM_bytes':vi['bytes'],'archivo_IMA_bytes':60+len(blocks),
                                 'razon_archivos':vi['bytes']/(60+len(blocks)),'tasa_IMA_kbit_s':8*(60+len(blocks))/(len(voice)/fs)/1000})
report['P10']={'grabaciones':voiceinfo,'codificacion_misma_voz':vm};table('P10b_voz.csv',voiceinfo)

# P13(d): experimento adicional con ruido conocido; la grabación contiene su ambiente original.
source(ROOT/'parte2_firmware/matlab/dwt_lifting.m');source(ROOT/'parte2_firmware/matlab/idwt_lifting.m')
ref=signal.resample_poly(voice,1,2);ref-=ref.mean();ref=.5*ref/np.max(np.abs(ref));fsv=16000
rng=np.random.default_rng(7);noise=rng.standard_normal(len(ref));noise*=np.sqrt(np.dot(ref,ref)/np.dot(noise,noise))/np.sqrt(10)
xn=ref+noise
test=np.random.default_rng(13).standard_normal(1024)
err=float(np.max(np.abs(idwt(dwt(test))-test)));energyerr=float(abs(np.dot(dwt(test),dwt(test))/np.dot(test,test)-1))
assert err<1e-12 and energyerr<1e-12
assert np.max(np.abs(denoise(ref[:4096],bypass=True)-ref[:4096]))<1e-12
soft=denoise(xn);hard=denoise(xn,kind='hard');blocksoft=denoise(xn,mode='blocks')
b,a=signal.butter(2,4000,fs=fsv);linear=signal.lfilter(b,a,xn)
corr=signal.correlate(linear,ref,mode='full',method='fft');lags=signal.correlation_lags(len(linear),len(ref))
sel=np.abs(lags)<=4000;lag=int(lags[sel][np.argmax(corr[sel])])
if lag>=0:rr=ref[:len(ref)-lag or None];yy=linear[lag:]
else:rr=ref[-lag:];yy=linear[:len(linear)+lag]
variants=[('Entrada con ruido',ref,xn),('Suave por bloques',ref,blocksoft),('Suave solapado',ref,soft),('Duro solapado',ref,hard),('Butterworth 4 kHz alineado',rr,yy)]
vm=[{'metodo':name,**metrics(x,y,fsv)} for name,x,y in variants]
report['P13d']={'metodos':vm,'referencia':'voz.wav con ruido ambiental original, remuestreada a 16 kHz y normalizada a pico 0.5',
                'ruido':'blanco añadido, NumPy default_rng PCG64 semilla 7, SNR=10 dB; no es la secuencia MATLAB rng(7)',
                'retardo_lineal_muestras':lag,'error_PR_db2':err,'error_relativo_energia_db2':energyerr}
table('P13d_voz.csv',vm)
esc=OUT/'escucha_voz';esc.mkdir(exist_ok=True);gain=.9/np.max(np.abs(xn))
for name,y in [('referencia',ref),('con_ruido',xn),('suave_solapado',soft),('pasa_bajo_4k',linear)]:
    wavfile.write(esc/(name+'.wav'),fsv,np.rint(np.clip(gain*y,-1,32767/32768)*32768).astype(np.int16))
fig,axs=plt.subplots(2,1,figsize=(7.4,6),layout='constrained')
t=np.arange(len(ref))/fsv;sel=(t>=4)&(t<4.12)
axs[0].plot(t[sel],xn[sel],label='Con ruido',alpha=.5,lw=.6);axs[0].plot(t[sel],ref[sel],label='Referencia',lw=.8);axs[0].plot(t[sel],soft[sel],label='Suave solapado',lw=.8)
axs[0].set(xlabel='Tiempo (s)',ylabel='Amplitud normalizada',title='P13(d): voz propia con ruido blanco añadido');axs[0].legend(fontsize=8);axs[0].grid(alpha=.3)
axs[1].bar(range(5),[m['SNR_dB'] for m in vm],color='#346e87');axs[1].axhline(10,color='k',ls='--',lw=.8)
axs[1].set(xticks=range(5),xticklabels=['Entrada','Suave\nbloques','Suave\nsolapado','Duro\nsolapado','Lineal\nalineado'],ylabel='SNR respecto de referencia (dB)');axs[1].grid(axis='y',alpha=.3)
savefig('figE31_P13_voz')

# Gabinete: dimensiones de las mallas. STL no almacena unidades; se interpretan mm conforme al diseño.
meshes=[];stlrows=[]
for name in ['base','tapa','camara_parlante','cubiculo_microfono','prueba_agujeros']:
    data=source(ROOT/f'hardware/gabinete_erick/{name}.stl');n=struct.unpack_from('<I',data,80)[0];assert len(data)==84+50*n
    dtype=np.dtype([('normal','<f4',3),('vertices','<f4',(3,3)),('atributo','<u2')]);v=np.frombuffer(data[84:],dtype=dtype)['vertices'].astype(float)
    bounds=np.array([v.min((0,1)),v.max((0,1))]);extent=bounds[1]-bounds[0]
    # Unir vértices hasta 1e-4 mm para evaluar incidencias de aristas, sin reparar ni editar la malla.
    verts,inv=np.unique(np.round(v.reshape(-1,3),4),axis=0,return_inverse=True);faces=inv.reshape(-1,3)
    edges=np.sort(np.concatenate([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1)
    _,counts=np.unique(edges,axis=0,return_counts=True)
    stlrows.append({'pieza':name,'triangulos':n,'X_mm':float(extent[0]),'Y_mm':float(extent[1]),'Z_mm':float(extent[2]),
                    'aristas_1_cara':int(np.sum(counts==1)),'aristas_mas_2_caras':int(np.sum(counts>2))})
    meshes.append((name,v,bounds))
report['gabinete']=stlrows;table('gabinete_dimensiones.csv',stlrows)
fig=plt.figure(figsize=(9,7.2),layout='constrained')
for k,(name,v,bounds) in enumerate(meshes[:4]):
    ax=fig.add_subplot(2,2,k+1,projection='3d')
    normals=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]);normals/=np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-15)
    light=np.array([.3,-.5,1.0]);light/=np.linalg.norm(light)
    brightness=.45+.55*np.maximum(normals@light,0)
    colors=brightness[:,None]*np.array([.58,.74,.84])[None,:]
    coll=Poly3DCollection(v,facecolors=colors,edgecolor='none',alpha=1)
    coll.set_rasterized(True);ax.add_collection3d(coll);ex=bounds[1]-bounds[0]
    ax.set(xlim=bounds[:,0],ylim=bounds[:,1],zlim=bounds[:,2],xlabel='X (mm)',ylabel='Y (mm)',zlabel='Z (mm)',title=name.replace('_',' ').capitalize())
    ax.set_box_aspect(ex.copy());ax.view_init(50,-65);ax.set_axis_off()
    ax.set_title(name.replace('_',' ').capitalize()+f'\n{ex[0]:.1f} x {ex[1]:.1f} x {ex[2]:.1f} mm',fontsize=11)
savefig('figE31_gabinete')

# Lista de compras: suma componentes y gasto adicional; aportes no valorizados no son costo nulo.
bom=list(csv.DictReader(source(ROOT/'hardware/lista_materiales.csv').decode('utf-8-sig').splitlines(),delimiter=';'))
number=lambda s:float(s.replace(',','.')) if s else 0.0
components=sum(number(r['subtotal_S/']) for r in bom if r['seccion']=='1. Compra grupal')
extra=sum(number(r['subtotal_S/']) for r in bom if r['seccion']=='2. Gastos adicionales')
report['costos']={'componentes_S':components,'gasto_adicional_S':extra,'desembolso_S':components+extra,
                  'alcance':'Desembolso registrado de la compra; no costo económico total de materiales aportados.'}
report['fuentes_sha256']=used
(OUT/'resultados.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(json.dumps({k:v for k,v in report.items() if k not in ['fuentes_sha256','P7c','P11e','P12c']},ensure_ascii=False,indent=2))
