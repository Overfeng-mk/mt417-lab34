"""Genera los apéndices A (MATLAB, Parte I) y B (firmware, Parte II) en LaTeX con el código del repositorio.
Uso, desde la raíz del repositorio:  python informe/apendices/generar_apendices.py
Salida: informe/apendices/apendice_A.tex y apendice_B.tex (autocontenidos: el código va dentro del .tex,
así que en Overleaf basta subir estos dos archivos y apendices_preambulo.tex)."""
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
SALIDA = Path(__file__).resolve().parent


def tex(s):
    return s.replace('\\', r'\textbackslash{}').replace('_', r'\_').replace('&', r'\&').replace('#', r'\#') \
            .replace('%', r'\%')


def listado(ruta, lenguaje):
    codigo = (REPO / ruta).read_text(encoding='utf-8').replace('\r\n', '\n').rstrip('\n')
    assert r'\end{lstlisting}' not in codigo
    return (f'\\begin{{lstlisting}}[style=codigo, language={lenguaje}, title={{\\texttt{{{tex(ruta)}}}}}]\n'
            f'{codigo}\n\\end{{lstlisting}}\n\n')


def apendice(titulo, etiqueta, intro, bloques, lenguaje_de):
    partes = [f'% Generado por informe/apendices/generar_apendices.py. No editar a mano.\n',
              f'\\section{{{titulo}}}\\label{{{etiqueta}}}\n\n{intro}\n\n']
    for nombre, texto, archivos in bloques:
        partes.append(f'\\subsection{{{nombre}}}\n{texto}\n\n')
        for a in archivos:
            partes.append(listado(a, lenguaje_de(a)))
    return ''.join(partes)


C = 'parte1_mp3/codec/'
BLOQUES_A = [
    ('Script principal',
     'Regenera todas las figuras y tablas de la Parte I desde cualquier carpeta.',
     ['parte1_mp3/main_parte1.m']),
    ('Banco de filtros polifásico (Problema 1)',
     'Análisis y síntesis de 32 subbandas con las ventanas $C[i]$ y $D[i]$ de la norma.',
     [C + 'polyphase_analysis.m', C + 'polyphase_synthesis.m']),
    ('Modelo psicoacústico 2 (Problema 2)',
     'Umbral de enmascaramiento por partición y energía admisible $x_{\\min}$ por banda de factores de escala.',
     [C + 'psymodel2.m', C + 'calc_xmin.m']),
    ('MDCT híbrida y reducción de aliasing (Problema 3)',
     'MDCT de bloque largo y corto con inversión de signo, mariposas de reducción de aliasing y sus inversas.',
     [C + 'hybrid_mdct.m', C + 'alias_reduction.m', C + 'imdct_hibrida.m', C + 'alias_reconstruction.m']),
    ('Cuantificación y lazos de iteración (Problema 4)',
     'Cuantificador no uniforme con potencia 3/4, lazo interno de tasa y lazo externo de distorsión.',
     [C + 'cuantificar.m', C + 'recuantificar.m', C + 'amplificacion.m', C + 'inner_loop.m', C + 'outer_loop.m']),
    ('Codificación de Huffman (Problema 4)',
     'Carga de las tablas transcritas, regiones big\\_values y count1, elección de tabla y escritura de códigos.',
     [C + 'cargar_huffman.m', C + 'regiones_huffman.m', C + 'elegir_tabla.m', C + 'contar_bits.m',
      C + 'escribir_huffman.m']),
    ('Formato de la trama (Problema 5)',
     'Bits de la parte 2, factores de escala con scfsi y ensamblado de la trama con reserva de bits.',
     [C + 'bits_parte2.m', C + 'escribir_factores.m', C + 'format_frame.m']),
    ('Codificador y decodificador',
     'Configuración, estado entre tramas y los lazos principales de codificación y decodificación.',
     [C + 'mp3_config.m', C + 'mp3_state_init.m', C + 'mp3_encode.m', C + 'mp3_decode.m']),
    ('Utilidades',
     'Rutas del repositorio, lectura de señales, métricas y guardado de figuras y resultados.',
     ['parte1_mp3/util/' + n for n in ['rutas.m', 'leer_wav.m', 'alinear.m', 'snr_banda.m', 'metricas_audio.m',
                                       'nmr_medida.m', 'guardar_fig.m', 'guardar_resultados.m']]),
    ('Scripts de análisis por problema',
     'Cada script produce las figuras y números de su problema; \\texttt{main\\_parte1.m} los llama en orden.',
     ['parte1_mp3/analisis/' + n for n in ['validar_tablas.m', 'generar_senales.m', 'p1_banco_polifasico.m',
                                           'p2_psicoacustico.m', 'p3_mdct.m', 'p3f_preeco.m',
                                           'p4_cuantificacion.m', 'p5_flujo_bits.m', 'p6_evaluacion.m',
                                           'p6d_mushra_preparar.m', 'p6d_mushra.m', 'p6d_mushra_resultados.m']]),
]
INTRO_A = ('Código del codificador y decodificador MP3 (capa III, MPEG-1) escrito en MATLAB, organizado por bloque. '
           'Las tablas normativas de ISO/IEC 11172-3 están transcritas en \\texttt{parte1\\_mp3/tablas} y se '
           'validan con \\texttt{validar\\_tablas.m}. El repositorio completo contiene además los scripts de la '
           'Parte II en MATLAB (\\texttt{parte2\\_firmware/matlab}).')

F = 'parte2_firmware/'
M = F + 'main/'
BLOQUES_B = [
    ('Configuración del proyecto',
     'ESP-IDF 5.5, esp-dsp por el gestor de componentes y Helix MP3 en \\texttt{components/libhelix-mp3}. '
     'Pines según la tabla 1 de la guía.',
     [F + 'CMakeLists.txt', M + 'CMakeLists.txt', M + 'idf_component.yml', F + 'sdkconfig.defaults',
      M + 'config.h']),
    ('Arranque, tareas y estado compartido',
     'Creación de las tareas en los dos núcleos y estado global entre tareas.',
     [M + 'main.c', M + 'estado.h']),
    ('Entrada y salida de audio por I$^2$S (Problema 7)',
     'INMP441 en I$^2$S0 (24 bits en 32, paso-alto de 20 Hz) y MAX98357A en I$^2$S1 con reloj APLL.',
     [M + 'audio_io.c']),
    ('Tarea DSP (Problemas 9 a 13)',
     'Lazo de bloques de 256 muestras en el núcleo 1 para cada modo.',
     [M + 'tarea_dsp.c']),
    ('Cadena de procesamiento: filtros, ecualizador y limitador (Problemas 8 y 9)',
     'Biquads y FIR de esp-dsp, ecualizador de tres bandas con doble banco y limitador.',
     [M + 'dsp_cadena.h', M + 'dsp_cadena.c', M + 'potenciometros.c']),
    ('microSD, grabación y reproducción (Problemas 10 y 11)',
     'Tarea de E/S con memorias circulares, escritura de WAV y ADPCM y lectura de MP3, WAV y ADPCM.',
     [M + 'sd_io.c', M + 'grabador.c', M + 'lector_audio.c']),
    ('IMA ADPCM (Problema 10)',
     'Codificador y decodificador IMA ADPCM en C, sin bibliotecas.',
     [M + 'ima_adpcm.c']),
    ('Wavelets en tiempo real (Problema 13)',
     'DWT de Haar y db2 por lifting y convolución, y umbralado de Donoho-Johnstone por bloques.',
     [M + 'dwt.c', M + 'wavelet_rt.c']),
    ('DAC interno (Problema 11e)',
     'Generador coseno del DAC de 8 bits en GPIO25.',
     [M + 'dac_tono.c']),
    ('Interfaz de usuario (Problema 12)',
     'Máquina de estados, pulsadores, medición de carga y prueba de resistencia.',
     [M + 'interfaz.c']),
    ('Comandos por el puerto serie y mediciones',
     'Comandos de configuración y de medición (captura, bench, prueba, eco, carga).',
     [M + 'comandos.c']),
]
INTRO_B = ('Módulos principales del firmware del ESP32 (ESP-IDF 5.5). No se listan los encabezados que solo '
           'declaran funciones, el controlador de la pantalla OLED (\\texttt{pantalla.c}, \\texttt{fuente5x7.h}), '
           'los coeficientes generados por \\texttt{exportar\\_cabecera\\_c.m} (\\texttt{coef\\_p8.h}) ni la '
           'biblioteca Helix; todos están en \\texttt{parte2\\_firmware} del repositorio.')


def lenguaje(ruta):
    if ruta.endswith('.m'):
        return 'MatlabG'
    if ruta.endswith(('.c', '.h')):
        return 'C'
    return 'Otro'


(SALIDA / 'apendice_A.tex').write_text(
    apendice('Código MATLAB de la Parte I', 'ap:matlab', INTRO_A, BLOQUES_A, lenguaje), encoding='utf-8')
(SALIDA / 'apendice_B.tex').write_text(
    apendice('Firmware de la Parte II', 'ap:firmware', INTRO_B, BLOQUES_B, lenguaje), encoding='utf-8')
print('Listo:', SALIDA / 'apendice_A.tex', SALIDA / 'apendice_B.tex')
