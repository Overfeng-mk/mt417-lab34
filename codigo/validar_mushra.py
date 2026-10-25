#!/usr/bin/env python3
"""Valida archivos reales MUSHRA, sin crear puntuaciones ni modificar el proyecto."""
import argparse
import csv
import json
import math
from pathlib import Path

SIGNALS = {'tono', 'musica', 'transitorio'}
CONDITIONS = {'referencia_oculta', 'ancla_3k5', 'propio_64', 'propio_96',
              'propio_128', 'propio_192', 'lame_128'}
EXPECTED = {(s, c) for s in SIGNALS for c in CONDITIONS}

def validate(folder):
    results = []
    ids = set()
    valid_count = 0
    for file in sorted(Path(folder).glob('P6d_mushra_*.csv')):
        item = {'archivo': file.name, 'errores': [], 'integro': False,
                'supera_filtro_referencia': False}
        try:
            with file.open(encoding='utf-8-sig', newline='') as f:
                reader = csv.DictReader(f)
                if not {'oyente', 'senal', 'condicion', 'puntaje'}.issubset(reader.fieldnames or []):
                    raise ValueError('Faltan columnas obligatorias')
                rows = list(reader)
            listeners = {r['oyente'].strip() for r in rows}
            if len(listeners) != 1 or '' in listeners:
                item['errores'].append('Debe haber un solo ID de oyente no vacío')
            else:
                listener = next(iter(listeners))
                if listener in ids:
                    item['errores'].append('ID de oyente duplicado en otro archivo')
                ids.add(listener)
                item['oyente'] = listener
            pairs = [(r['senal'], r['condicion']) for r in rows]
            if len(rows) != 21 or len(set(pairs)) != 21 or set(pairs) != EXPECTED:
                item['errores'].append('Se requieren exactamente 21 combinaciones únicas esperadas')
            values = [float(r['puntaje']) for r in rows]
            if not all(math.isfinite(v) and 0 <= v <= 100 for v in values):
                item['errores'].append('Puntaje ausente, no finito o fuera de 0–100')
            refs = [float(r['puntaje']) for r in rows if r['condicion'] == 'referencia_oculta']
            if len(refs) != 3:
                item['errores'].append('Se requieren tres referencias ocultas')
            item['integro'] = not item['errores']
            if item['integro']:
                item['fraccion_referencias_menores_90'] = sum(v < 90 for v in refs) / 3
                item['supera_filtro_referencia'] = item['fraccion_referencias_menores_90'] <= .15
                if not item['supera_filtro_referencia']:
                    item['motivo_exclusion'] = 'Más de 15 % de referencias ocultas por debajo de 90'
                else:
                    valid_count += 1
        except (OSError, ValueError, KeyError, TypeError) as exc:
            item['errores'].append(str(exc))
        results.append(item)
    # Un ID repetido invalida todas sus sesiones hasta aclarar su identidad;
    # nunca contar una duplicación como participantes independientes.
    duplicates = {x.get('oyente') for x in results
                  if x.get('oyente') and sum(y.get('oyente') == x['oyente'] for y in results) > 1}
    for item in results:
        if item.get('oyente') in duplicates:
            item['integro'] = False
            item['supera_filtro_referencia'] = False
            if 'ID repetido: resolver antes del análisis' not in item['errores']:
                item['errores'].append('ID repetido: resolver antes del análisis')
    valid_count = sum(x['integro'] and x['supera_filtro_referencia'] for x in results)
    return {'archivos_encontrados': len(results), 'sesiones_validas': valid_count,
            'listo_para_analisis_previsto': valid_count >= 5,
            'nota': 'La integridad de un CSV no demuestra que la persona haya escuchado. No se generan puntuaciones.',
            'archivos': results}

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('carpeta', nargs='?', type=Path,
                        default=Path(__file__).resolve().parents[1] / 'proyecto/datos/mediciones')
    args = parser.parse_args()
    print(json.dumps(validate(args.carpeta), ensure_ascii=False, indent=2))
