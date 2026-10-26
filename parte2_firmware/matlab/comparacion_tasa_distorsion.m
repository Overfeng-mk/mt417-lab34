% Discusion integradora (seccion 7 del informe): MP3, ADPCM y compresion wavelet en una misma figura
% tasa-distorsion. Usa los resultados de p6_evaluacion, p10_adpcm y p13_wavelet (correrlos antes).
% Protocolo (DECISIONES.md, punto 11): misma fuente (musica.wav), cada codec a su fs, SNR contra la
% fuente a esa fs y en la banda comun de 20 Hz a 7 kHz; tasa = archivo completo con cabeceras / duracion
% (MP3 propio y LAME: tamano del .mp3; ADPCM: WAV IMA con su cabecera de 60 B; wavelet: flujo completo con
% su cabecera de 32 bits, sin contenedor).
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();
P6 = load(fullfile(r.resultados, 'P6.mat'));
P10 = load(fullfile(r.resultados, 'P10.mat'));
P13 = load(fullfile(r.resultados, 'P13.mat'));
fig = figure('Name', 'Tasa-distorsion');
plot(P6.tasaEf(2,:), P6.snrB(2,:), 'o-', 'LineWidth', 1.2); hold on;
leyenda = {'MP3 propio (44.1 kHz)'};
if any(~isnan(P6.lame(2,:,5)))
    tasaLame = P6.tasas;
    if isfield(P6, 'lameTasa') && any(~isnan(P6.lameTasa(2,:))), tasaLame = P6.lameTasa(2,:); end
    plot(tasaLame, P6.lame(2,:,5), 's--', 'LineWidth', 1.2); leyenda{end+1} = 'MP3 LAME (44.1 kHz)';
end
plot(P10.rdA(1:2,2), P10.rdA(1:2,4), 'd-', 'LineWidth', 1.2); leyenda{end+1} = 'IMA ADPCM (32 y 16 kHz)';
plot(P13.rd(:,2), P13.rd(:,4), '^-', 'LineWidth', 1.2); leyenda{end+1} = 'Wavelet db2 + Golomb (16 kHz)';
hold off; grid on;
legend(leyenda, 'Location', 'southeast');
title('Musica de prueba: SNR en la banda de 20 Hz a 7 kHz contra la tasa');
xlabel('Tasa (kbit/s)'); ylabel('SNR 20 Hz - 7 kHz (dB)');
guardar_fig(fig, 'figComparacion_tasa_distorsion');
fprintf('Nota: la SNR no mide la calidad percibida del MP3 (su ruido esta conformado bajo la mascara);\n');
fprintf('para el MP3 la metrica que corresponde es la NMR (P6) y la prueba de escucha.\n');
