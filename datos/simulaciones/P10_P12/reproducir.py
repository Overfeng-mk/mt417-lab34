"""Reproducir con Python 3, NumPy, SciPy y un compilador C (cc) en Linux."""
from pathlib import Path
import csv
import math
import re
import subprocess
import tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import lfilter
from ctypes import CDLL, POINTER, Structure, byref, c_int16, c_int, c_uint8
out = Path(__file__).resolve().parent
root = out.parents[2]
med = root / 'datos/mediciones'
def guardar(nombre, campos, filas):
    with (out / nombre).open('w', newline='', encoding='utf-8') as f:
        w = csv.writer(f); w.writerow(campos); w.writerows(filas)
class Estado(Structure):
    _fields_ = [('pred', c_int16), ('indice', c_uint8)]
fs, x = wavfile.read(root / 'datos/grabaciones/voz.wav')
assert fs == 32000 and x.dtype == np.int16 and x.ndim == 1
x = x[:5*fs]
assert len(x) == 160000
with tempfile.TemporaryDirectory() as tmp:
    so = Path(tmp) / 'ima.so'
    subprocess.run(['cc','-O2','-fPIC','-shared',str(root/'parte2_firmware/main/ima_adpcm.c'),'-o',str(so)],check=True)
    lib = CDLL(str(so))
    lib.ima_codificar_bloque.argtypes = [POINTER(Estado),POINTER(c_int16),c_int,POINTER(c_uint8)]
    lib.ima_decodificar_bloque.argtypes = [POINTER(c_uint8),POINTER(c_int16)]
    lib.ima_codificar_bloque.restype = lib.ima_decodificar_bloque.restype = None
    st = Estado(); y = np.empty_like(x)
    for inicio in range(0,len(x),505):
        xx = x[inicio:inicio+505]; bloque = (c_uint8*256)(); yy = (c_int16*505)()
        lib.ima_codificar_bloque(byref(st),xx.ctypes.data_as(POINTER(c_int16)),len(xx),bloque)
        lib.ima_decodificar_bloque(bloque,yy)
        y[inicio:inicio+len(xx)] = yy[:len(xx)]
xf = x.astype(float); yf = y.astype(float)
snr = 10*np.log10(np.sum(xf**2)/np.sum((xf-yf)**2))
# Pico RBJ ideal en la banda de medios. Se usa un bloque continuo por posición.
def ecualizar(z,g):
    A = 10**(g/40); w = 2*np.pi*1000/fs; alpha = np.sin(w)/(2*0.707)
    return lfilter([1+alpha*A,-2*np.cos(w),1-alpha*A],[1+alpha/A,-2*np.cos(w),1-alpha/A],z)
rms = lambda z: float(np.sqrt(np.mean(z*z)))
filas=[]
for g in (-6,0,6):
    z=ecualizar(yf,g)
    filas.append(['PC / modelo EQ',g,len(x),math.ceil(len(x)/505)*256,round(snr,4),round(20*np.log10(rms(z)/rms(yf)),4)])
guardar('P10_voz_RAM.csv',['origen','medios_dB','muestras','bytes_IMA','SNR_IMA_antes_EQ_dB','cambio_RMS_voz_dB'],filas)
filas=[]
for tasa,dec,dsp in [(128,6.206,.374),(320,6.064,.349)]:
    plazo=1152/44100*1000
    for pausa in (0,10,20,25):
        servicio=dec+dsp+pausa
        filas.append(['MODELO',tasa,pausa,round(servicio,3),round(plazo-servicio,3)])
guardar('P11_plazos.csv',['origen','tasa_kbps','pausa_supuesta_ms','servicio_modelado_ms','margen_trama_ms'],filas)
filas=[]
for modo,frecuencia,ciclos in [('RAM grabar IMA',32000,127.3),('RAM reproducir IMA + EQ',32000,80.5+82.8),('RAM reproducir IMA + FIR + EQ',32000,80.5+373.1),('FIR + EQ en reproduccion MP3, solo filtro',44100,373.1)]:
    filas.append(['MODELO',modo,frecuencia,round(ciclos,1),round(100*ciclos*frecuencia/240e6,4),round(ciclos*256/240000,5)])
guardar('P12_presupuesto.csv',['origen','ruta','fs_Hz','ciclos_por_muestra','porcentaje_un_nucleo_solo_DSP','ms_por_bloque_256'],filas)
texto=(med/'P12d_resistencia.txt').read_text(encoding='utf-8-sig')
ciclos=re.findall(r'^\[resistencia\] ciclo (\d+): perdidos (\d+)',texto,re.M)
assert len(ciclos)==24 and int(ciclos[-1][1])==291
previo=0;filas=[]
for i,total in ciclos:
    total=int(total);d=total-previo;previo=total
    filas.append([int(i),total,d,d,0,0,d])
guardar('P12_perdidas_por_ciclo.csv',['ciclo','acumulado_medido','incremento_derivado','hipotesis_A_transicion','hipotesis_A_otra_fase','hipotesis_B_transicion','hipotesis_B_otra_fase_no_grabacion'],filas)
print('P10',snr,'dB; P12',min(r[2] for r in filas),max(r[2] for r in filas),'bloques/ciclo')
# Convertidores ideales, misma entrada coherente y ventana rectangular de 1 s.
# SNR incluye todo el error de cuantificacion; THD suma armonicos 2 a 10.
frecuencia = 44100
t = np.arange(frecuencia)/frecuencia
referencia = 10**(-6/20)*np.sin(2*np.pi*1000*t)
filas = []
for bits in (8,16):
    escala = 2**(bits-1)
    salida = np.clip(np.rint(referencia*escala),-escala,escala-1)/escala
    energia = abs(np.fft.rfft(salida))**2
    snr_q = 10*np.log10(np.sum(referencia**2)/np.sum((referencia-salida)**2))
    thd = 100*np.sqrt(np.sum(energia[np.arange(2,11)*1000])/energia[1000])
    filas.append(['MODELO IDEAL',bits,1000,-6,round(snr_q,4),round(thd,6)])
guardar('P11_cuantificacion_ideal.csv',['origen','bits','tono_Hz','entrada_dBFS_pico','SNR_cuantificacion_dB','THD_armonicos_2_a_10_pct'],filas)
