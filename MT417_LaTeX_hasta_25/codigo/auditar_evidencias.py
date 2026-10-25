"""Auditoría documental/binaria; no ejecuta MATLAB ni modifica sus resultados."""
from pathlib import Path
import csv, hashlib, json, subprocess, wave
import numpy as np
from scipy.io import loadmat

BASE = Path(__file__).resolve().parents[1]
REPO = BASE / 'proyecto'
OUT = BASE / 'control/verificacion_actualizacion'
OUT.mkdir(exist_ok=True)
checks = []
def check(name, ok, detail=''):
    checks.append(dict(prueba=name, cumple=bool(ok), detalle=detail))
    if not ok:
        raise AssertionError(name + ': ' + str(detail))

signals = []
for p in sorted((REPO/'datos/senales').glob('*.wav')):
    with wave.open(str(p)) as w:
        meta = dict(archivo=p.name, fs=w.getframerate(), canales=w.getnchannels(),
                    bits=8*w.getsampwidth(), muestras=w.getnframes())
    check('Formato '+p.name, (meta['fs'],meta['canales'],meta['bits'],meta['muestras'])==(44100,1,16,220500), meta)
    signals.append(meta)

def frames(path):
    data = path.read_bytes(); pos=0; out=[]
    rates = [0,32,40,48,56,64,80,96,112,128,160,192,224,256,320]
    while pos<len(data):
        h=int.from_bytes(data[pos:pos+4],'big')
        assert (h>>21)==0x7ff and (h>>19)&3==3 and (h>>17)&3==1
        r=rates[(h>>12)&15]; fs=[44100,48000,32000][(h>>10)&3]
        pad=(h>>9)&1; length=144000*r//fs+pad
        assert ((h>>16)&1)==1 and ((h>>6)&3)==3
        mdb=int.from_bytes(data[pos+4:pos+6],'big')>>7
        out.append(dict(inicio=pos,bytes=length,padding=pad,main_data_begin=mdb))
        pos+=length
    assert pos==len(data)
    return out

rows=list(csv.DictReader((REPO/'datos/resultados/P6_tasa_distorsion.csv').open()))
mp3=[]
for row in rows:
    p=REPO/'datos/resultados'/f"{row['senal']}_{row['tasa_kbps']}.mp3"
    check('Tamaño '+p.name,p.stat().st_size==int(row['bytes']))
    check('Tasa efectiva '+p.name,abs(p.stat().st_size*8/5/1000-float(row['tasa_efectiva_kbps']))<1e-8)
    check('Compresión '+p.name,abs(441000/p.stat().st_size-float(row['compresion']))<1e-9)
    fr=frames(p)
    check('Tramas completas '+p.name,len(fr)==192)
    cp=subprocess.run(['ffmpeg','-v','error','-nostdin','-i',str(p),'-f','null','-'],capture_output=True,text=True)
    check('Interoperabilidad FFmpeg '+p.name,cp.returncode==0 and cp.stderr.strip()=='',cp.stderr)
    mp3.append(dict(archivo=p.name,bytes=p.stat().st_size,tramas=len(fr),rellenos=sum(f['padding'] for f in fr),
                    max_main_data_begin=max(f['main_data_begin'] for f in fr),ffmpeg_codigo=cp.returncode,ffmpeg_mensajes=cp.stderr))

fr=frames(REPO/'datos/resultados/musica_128.mp3')
eligible=sum(f['bytes']-21 for f in fr)*8
check('P5 relleno recibido',sum(f['padding'] for f in fr)==185)
check('P5 cabecera',(REPO/'datos/resultados/musica_128.mp3').read_bytes()[:4].hex().upper()=='FFFB92C4')
mat=loadmat(REPO/'datos/resultados/P6.mat',simplify_cells=True)
for i,name in enumerate(['tono','musica','transitorio']):
    for j,rate in enumerate([64,96,128,192]):
        r=next(x for x in rows if x['senal']==name and int(x['tasa_kbps'])==rate)
        for key,col in [('snrG','SNR_dB'),('snrS','SNRseg_dB'),('nmr','NMR_dB')]:
            check(f'MAT/CSV {name}/{rate}/{key}',np.isclose(mat[key][i,j],float(r[col]),atol=1e-10))

manifest=[]
for p in sorted(REPO.rglob('*')):
    if p.is_file():
        manifest.append(dict(ruta=p.relative_to(REPO).as_posix(),bytes=p.stat().st_size,sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
report=dict(alcance='Auditoria de los archivos recibidos. No es una nueva ejecucion MATLAB.',
            ffmpeg_version=subprocess.check_output(['ffmpeg','-version'],text=True).splitlines()[0],
            senales=signals,mp3=mp3,p5_bits_elegibles=eligible,p5_bits_invertidos_segun_script=[round(eligible*1e-5),round(eligible*1e-4)],
            lame_128=mat['lame'][:,2,:].tolist(),controles=checks)
(OUT/'auditoria.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
(OUT/'manifest_proyecto_sha256.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
(OUT/'AUDITORIA.txt').write_text(f"{len(checks)} controles satisfactorios.\n12 MP3 propios decodificados por FFmpeg sin mensajes de error.\nP5: {eligible} bits elegibles; 185 de 192 tramas con relleno.\nMATLAB/Octave no ejecutados.\n")
print((OUT/'AUDITORIA.txt').read_text())
