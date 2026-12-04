% MT417 Lab 3-4, Parte I: regenera todas las figuras y tablas a partir de /datos
% Se puede ejecutar desde cualquier carpeta.
raiz = fileparts(mfilename('fullpath'));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'), fullfile(raiz, 'analisis'));
carpetas = rutas();
if ~isfile(fullfile(carpetas.senales, 'tono.wav'))
    correr(fullfile(raiz, 'analisis', 'generar_senales.m'));
end

scripts = {'validar_tablas', 'p1_banco_polifasico', 'p2_psicoacustico', 'p3_mdct', ...
           'p3f_preeco', 'p4_cuantificacion', 'p5_flujo_bits', 'p6_evaluacion', 'p6d_mushra_preparar', 'p6d_mushra_resultados'};
% Para correr solo desde un script: desde = 5; main_parte1   (5 = p3f_preeco, 8 = p6_evaluacion)
if ~exist('desde', 'var'), desde = 1; end
for k = desde:numel(scripts)
    fprintf('\n===== %s =====\n', scripts{k});
    close all; t0 = tic;
    correr(fullfile(raiz, 'analisis', [scripts{k} '.m']));
    fprintf('(%s: %.0f s)\n', scripts{k}, toc(t0));
end
close all;
fprintf('\nFiguras en %s\nResultados en %s\n', carpetas.figuras, carpetas.resultados);

function correr(script)
% Ejecuta cada script en su propio espacio de variables para que no se pisen entre si
run(script);
end
