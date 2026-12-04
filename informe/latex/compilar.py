"""Compila informe y anexos con referencias cruzadas; ejecutar con Python 3."""
from pathlib import Path
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
OUT = HERE.parent
if not shutil.which('latexmk'):
    raise SystemExit('Se requiere latexmk, pdfLaTeX y BibTeX (TeX Live o MiKTeX).')

# Dos rondas estabilizan etiquetas y páginas de ambos documentos.
for round_index, name in enumerate(('anexos', 'main', 'anexos', 'main')):
    subprocess.run(['latexmk', '-pdf', '-pdflatex=pdflatex -8bit %O %S',
                    '-interaction=nonstopmode', '-halt-on-error'] +
                   (['-g'] if round_index >= 2 else []) + [name + '.tex'],
                   cwd=HERE, check=True)

for name in ('main', 'anexos'):
    log = (HERE / (name + '.log')).read_text(errors='replace')
    if 'undefined references' in log or 'undefined citations' in log:
        raise SystemExit('Referencias sin resolver en ' + name + '.log')
    # Respaldo de etiquetas para compilar cada documento por separado en Overleaf.
    refs = HERE / 'referencias'
    refs.mkdir(exist_ok=True)
    labels = [line for line in (HERE / (name + '.aux')).read_text().splitlines()
              if line.startswith('\\newlabel{')]
    (refs / (name + '.aux')).write_text('\n'.join(labels) + '\n')

shutil.copy2(HERE / 'main.pdf', OUT / 'MT417_L34_CUEVA_RAMOS_HUAROTO.pdf')
shutil.copy2(HERE / 'anexos.pdf', OUT / 'MT417_Anexos.pdf')
print('Listo: informe/MT417_L34_CUEVA_RAMOS_HUAROTO.pdf e informe/MT417_Anexos.pdf')
