% MT417 Lab 3-4, Parte II: figuras y tablas de MATLAB de los Problemas 7(c,d), 8, 9, 10, 11(e) y 13
% (los incisos con mediciones del ESP32 se completan cuando existen los archivos en datos/mediciones)
aqui = fileparts(mfilename('fullpath'));
scripts = {'p7c_respuesta', 'p7d_ruido', 'p8_filtros', 'p9_ecualizador', 'p8e_esp32', 'p9e_adc', 'p10_adpcm', ...
           'p11e_dac', 'p13_wavelet', ...
           'comparacion_tasa_distorsion'};
% p10_adpcm y la comparacion usan los MP3 de la Parte I: correr antes main_parte1 (hasta p6_evaluacion)
for k = 1:numel(scripts)
    fprintf('\n===== %s =====\n', scripts{k});
    close all;
    correr(fullfile(aqui, [scripts{k} '.m']));
end
close all;

function correr(script)
run(script);
end
