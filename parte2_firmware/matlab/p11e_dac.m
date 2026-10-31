% Problema 11(e): tono de 1 kHz por el MAX98357A (I2S, 16 bits) y por el DAC interno de 8 bits (GPIO25 ->
% PAM8403), captado con el INMP441 a distancia fija. SNR teorica de cada uno, THD y SNR medidas.
% Datos (Erick, GUIA_USO.md seccion 8):
%   datos/mediciones/P11e_max.wav           esp32_captura(..., "P11e_max", "tono 1000 -6")
%   datos/mediciones/P11e_dac.wav           esp32_captura(..., "P11e_dac", ["tono 0", "dac 1000"]) (sale a ~925 Hz)
%   datos/mediciones/P11e_max_igualado.wav  MAX con "tono 925 -18.269": misma frecuencia y nivel que la del DAC
% La comparacion justa es el par MAX igualado / DAC (mismo nivel captado, -0.34 dB de diferencia).
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();
dirMed = fullfile(repo, 'datos', 'mediciones');
nombres = {'P11e_max', 'P11e_max_igualado', 'P11e_dac'};
etiquetas = {'MAX98357A, 1 kHz a -6 dBFS (referencia)', 'MAX98357A igualado (925 Hz, -18.3 dBFS)', ...
             'DAC interno (8 bits) + PAM8403'};
% SNR teorica de cuantificacion 6.02 N + 1.76 dB para un seno de plena escala, menos el nivel del tono
nivel = [-6 -18.269 0];                       % dBFS pedidos; el generador coseno del DAC usa los 256 codigos
bits = [16 16 8];
nF = numel(nombres);
snrTeo = 6.02*bits + 1.76 + nivel;
fMax = 10000;                                 % armonicos y ruido hasta 10 kHz (banda util a 32 kHz: 13.5 kHz)
res = nan(nF, 6);                             % f0, nivel, THD (%), THD (dB), SNR medida, SINAD
esp = cell(1, nF);
for k = 1:nF
    archivo = fullfile(dirMed, [nombres{k} '.wav']);
    if ~isfile(archivo), warning('Falta %s', archivo); continue; end
    [x, fs] = audioread(archivo);
    x = x(round(0.05*fs):end, 1);             % sin el transitorio del paso-alto
    [res(k,:), esp{k}] = analizar(x, fs, fMax);
end
if all(isnan(res(:,1))), disp('No hay capturas P11e_max.wav ni P11e_dac.wav'); return; end

fig = figure('Name', 'P11e MAX vs DAC', 'Position', [100 100 700 900]);
for k = 1:nF
    subplot(nF, 1, k);
    if isempty(esp{k}), axis off; title([etiquetas{k} ': sin captura']); continue; end
    plot(esp{k}.f/1000, esp{k}.dB, 'LineWidth', 0.8); grid on; hold on;
    plot(esp{k}.fh/1000, esp{k}.dBh, 'v', 'MarkerFaceColor', 'auto');
    xlim([0 fMax/1000]); ylim([max(esp{k}.dB) - 110, max(esp{k}.dB) + 5]);
    title(sprintf('%s: f_0 = %.0f Hz, THD = %.2f %% (%.1f dB), SNR = %.1f dB', etiquetas{k}, ...
        res(k,1), res(k,3), res(k,4), res(k,5)));
    xlabel('Frecuencia (kHz)'); ylabel('Amplitud (dBFS)');
    legend('Espectro (Hann)', 'Fundamental y armonicos', 'Location', 'northeast');
end
guardar_fig(fig, 'figP11_dac');

campos = {};
for k = 1:nF
    if isnan(res(k,1)), continue; end
    campos = [campos; { ...
        sprintf('%s: frecuencia del tono (Hz)', nombres{k}), res(k,1); ...
        sprintf('%s: nivel del tono en el microfono (dBFS)', nombres{k}), res(k,2); ...
        sprintf('%s: THD hasta %g kHz (%%)', nombres{k}, fMax/1000), res(k,3); ...
        sprintf('%s: THD (dB)', nombres{k}), res(k,4); ...
        sprintf('%s: SNR medida sin armonicos (dB)', nombres{k}), res(k,5); ...
        sprintf('%s: SINAD medida (dB)', nombres{k}), res(k,6); ...
        sprintf('%s: SNR teorica de cuantificacion (dB)', nombres{k}), snrTeo(k)}]; %#ok<AGROW>
end
guardar_resultados('P11e', campos);
fprintf(['Nota: es una medicion acustica de la cadena completa (amplificador, parlante, microfono y sala).\n' ...
         'La SNR medida queda limitada por el ruido del INMP441 y del recinto; la THD incluye la del parlante.\n']);

function [v, e] = analizar(x, fs, fMax)
% v = [f0, nivel dBFS, THD %, THD dB, SNR dB, SINAD dB]; e = espectro para la figura
N = numel(x);
w = hann(N, 'periodic');
X = fft((x - mean(x)) .* w);
P = abs(X(1:floor(N/2)+1)).^2;                % potencia por bin (la escala se cancela en los cocientes)
f = (0:numel(P)-1)' * fs / N;
df = fs / N;
m = 4;                                        % +-4 bins: lobulo principal de Hann (+-2) con margen
% Fundamental: pico entre 700 y 1300 Hz (el generador coseno del DAC tiene pasos de ~130 Hz)
b = find(f >= 700 & f <= 1300);
[~, i] = max(P(b)); i1 = b(i);
% Interpolacion parabolica en dB para la frecuencia exacta
if i1 > 1 && i1 < numel(P)
    a = 10*log10(P(i1-1:i1+1));
    d = 0.5*(a(1) - a(3)) / (a(1) - 2*a(2) + a(3));
else
    d = 0;
end
f0 = (i1 - 1 + d) * df;
lobulo = @(c) max(1, c-m):min(numel(P), c+m);
P1 = sum(P(lobulo(i1)));
usado = false(size(P)); usado(lobulo(i1)) = true;
Ph = 0; fh = f0; ih = i1;
for h = 2:floor(fMax / f0)
    c = round(h*f0/df) + 1;
    [~, j] = max(P(max(1, c-m):min(numel(P), c+m))); c = max(1, c-m) + j - 1;   % pico real cerca de h f0
    Ph = Ph + sum(P(lobulo(c)));
    usado(lobulo(c)) = true;
    fh(end+1) = f(c); ih(end+1) = c; %#ok<AGROW>
end
banda = f >= 50 & f <= fMax;
Pn = sum(P(banda & ~usado));                  % ruido: todo lo que no es fundamental ni armonico
thd = sqrt(Ph / P1);
% Nivel en dBFS: se compara con un seno de amplitud 1 (0 dBFS) analizado con la misma ventana
ref = sum(abs(fft(sin(2*pi*f0*(0:N-1)'/fs) .* w)).^2) / 2;     % energia de un solo lado del espectro
nivel = 10*log10(P1 / ref);
v = [f0, nivel, 100*thd, 20*log10(thd), 10*log10(P1 / Pn), 10*log10(P1 / (Pn + Ph))];
Pref = max(abs(fft(sin(2*pi*1000*(0:N-1)'/fs) .* w)).^2);      % pico de un seno de plena escala = 0 dBFS
e.f = f; e.dB = 10*log10(P / Pref + 1e-20);
e.fh = fh; e.dBh = e.dB(ih);
end
