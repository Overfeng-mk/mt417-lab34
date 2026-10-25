#!/usr/bin/env python3
"""Controles de integridad y lectura del informe; no ejecuta MATLAB ni hardware."""
from pathlib import Path
import csv
import hashlib
import json
import wave
import numpy as np
from scipy.io import loadmat
from validar_mushra import validate

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT / 'proyecto'
OUT = ROOT / 'control/verificacion_24'
OUT.mkdir(parents=True, exist_ok=True)
checks = []
def check(name, ok, detail=None):
    checks.append({'prueba': name, 'cumple': bool(ok), 'detalle': detail})
    if not ok:
        raise AssertionError(name)

previous = {item['ruta']: item['sha256'] for item in
            json.loads((ROOT/'control/verificacion_actualizacion/manifest_proyecto_sha256.json').read_text())}
current = {str(p.relative_to(REPO)): hashlib.sha256(p.read_bytes()).hexdigest()
           for p in sorted(REPO.rglob('*')) if p.is_file()}
check('Instantánea recibida idéntica al manifiesto del jueves', current == previous,
      {'archivos': len(current)})
check('Contrato idéntico al recibido', (ROOT/'control/CONTRATO.md').read_bytes() == (REPO/'CONTRATO.md').read_bytes())
for f in sorted((ROOT/'figuras').glob('figP*.pdf')):
    if f.name.startswith(tuple('figP'+str(i)+'_' for i in range(8,14))):
        check('Figura sin cambios: '+f.name, f.read_bytes() == (REPO/'informe/figuras'/f.name).read_bytes())
stimuli=[]
for f in sorted((REPO/'datos/mediciones/mushra').glob('*.wav')):
    with wave.open(str(f)) as w:
        fmt=(w.getnframes(),w.getframerate(),w.getnchannels(),w.getsampwidth())
    check('Estímulo MUSHRA: '+f.name, fmt == (220500,44100,1,2))
    stimuli.append({'archivo':f.name,'muestras':fmt[0],'fs':fmt[1],'canales':fmt[2],'bits':8*fmt[3]})
check('24 estímulos recibidos',len(stimuli)==24)
for sig in ['tono','musica','transitorio']:
    p=REPO/'datos/mediciones/mushra'
    check('Referencia oculta idéntica: '+sig,(p/(sig+'__referencia.wav')).read_bytes()==(p/(sig+'__referencia_oculta.wav')).read_bytes())
for name,fs in [('P8e_biquad',16000),('P8e_fir',16000),('P9d_graves',32000),('P9d_medios',32000),('P9d_agudos',32000)]:
    d=loadmat(REPO/'datos/mediciones'/f'{name}.mat',simplify_cells=True)
    check('MAT legible entrada/salida: '+name,d['fs']==fs and d['x'].shape==d['y'].shape==(32768,) and
          np.isfinite(d['x']).all() and np.isfinite(d['y']).all())
p13=loadmat(REPO/'datos/resultados/P13.mat',simplify_cells=True)
check('Tabla P13 de siete puntos legible',p13['rd'].shape==(7,4) and np.isfinite(p13['rd']).all())
check('Umbral suave solapado no supera SNR de entrada',p13['resD'][2] < p13['resD'][0])
p10=loadmat(REPO/'datos/resultados/P10.mat',simplify_cells=True)
check('Memoria recibida P10 coincide con dimensionamiento',np.array_equal(p10['memoria'],[320000,640000,81152]))
for name,bytes_expected in [('musica_32k_pcm.wav',320044),('musica_32k_ima.wav',81212),('musica_128.mp3',80249)]:
    check('Tamaño P10: '+name,(REPO/'datos/resultados'/name).stat().st_size==bytes_expected)
mushra=validate(REPO/'datos/mediciones')
check('No se inventan resultados de oyentes',mushra['archivos_encontrados']==0)
(OUT/'auditoria_24.json').write_text(json.dumps({'tipo':'Integridad documental; no nuevos ensayos',
    'comprobaciones':checks,'estimulos':stimuli,'mushra':mushra},ensure_ascii=False,indent=2)+'\n')
(OUT/'MUSHRA_ESTADO.json').write_text(json.dumps(mushra,ensure_ascii=False,indent=2)+'\n')
(OUT/'AUDITORIA_24.txt').write_text(f'{len(checks)} controles satisfactorios de la ampliación.\n'
    f'{len(current)} archivos de proyecto idénticos al material recibido.\n'
    '24 estímulos MUSHRA abiertos; tres pares de referencia idénticos.\n'
    'Cinco MAT de barridos y tablas P10/P13 legibles.\n'
    'Cero CSV de oyentes: no se generaron resultados de escucha.\n'
    'No se ejecutaron MATLAB, ESP-IDF ni ensayos físicos.\n')
print((OUT/'AUDITORIA_24.txt').read_text())
