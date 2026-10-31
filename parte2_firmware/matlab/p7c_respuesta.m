% Problema 7(c): respuesta del INMP441 con tonos acusticos de 100 Hz a 8 kHz.
% Compara la amplitud medida (dBFS) con la esperada por la sensibilidad (-26 dBFS a 94 dB SPL) y el nivel
% del sonometro, incluido el paso-alto de 20 Hz del firmware.
% Datos (Erick, hardware/procedimiento_P7.md):
%   datos/mediciones/P7c_tono_<f>.wav       una captura de ~1 s por tono (esp32_captura)
%   datos/mediciones/P7c_niveles.csv        columnas frecuencia_hz,nivel_dBSPL
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();
dirMed = fullfile(repo, 'datos', 'mediciones');
csv = fullfile(dirMed, 'P7c_niveles.csv');
if ~isfile(csv)
    disp('Falta datos/mediciones/P7c_niveles.csv (ver hardware/procedimiento_P7.md)'); return
end
T = readtable(csv);
T = sortrows(T, 'frecuencia_hz');
sens = -26;                                   % dBFS a 94 dB SPL y 1 kHz (hoja de datos)
fcDC = 20;                                    % paso-alto del firmware (config.h, FC_DC_HZ)
n = height(T);
f = T.frecuencia_hz; spl = T.nivel_dBSPL;
% Si el sonometro dio un rango (columnas nivel_min_dB y nivel_max_dB) se usa el punto medio
if ismember('nivel_min_dB', T.Properties.VariableNames) && ismember('nivel_max_dB', T.Properties.VariableNames)
    rango = isnan(spl) & ~isnan(T.nivel_min_dB) & ~isnan(T.nivel_max_dB);
    spl(rango) = (T.nivel_min_dB(rango) + T.nivel_max_dB(rango)) / 2;
end
fMed = nan(n, 1); medido = nan(n, 1); pureza = nan(n, 1);
UMBRAL_PUREZA = 0.9;                          % el tono debe tener al menos el 90 % de la energia de la captura
for k = 1:n
    archivo = fullfile(dirMed, sprintf('P7c_tono_%d.wav', round(f(k))));
    if ~isfile(archivo), warning('Falta %s', archivo); continue; end
    [x, fs] = audioread(archivo);
    x = x(round(0.05*fs):end, 1);             % sin el transitorio del paso-alto
    [fMed(k), A] = amplitud_tono(x, fs, f(k));
    medido(k) = 20*log10(A);                  % 0 dBFS = seno de plena escala (amplitud 1)
    pureza(k) = energia_en_tono(x, fs, f(k));
    if pureza(k) < UMBRAL_PUREZA
        fprintf('%d Hz: el tono es solo el %.1f %% de la energia capturada; se excluye del analisis\n', ...
            round(f(k)), 100*pureza(k));
    end
    if abs(fMed(k) - f(k)) > 0.05*f(k)
        warning('En %s el pico esta en %.0f Hz, no en %d Hz', archivo, fMed(k), round(f(k)));
    end
end
hpf = 20*log10(f ./ sqrt(f.^2 + fcDC^2));     % |H| del paso-alto de primer orden
esperado = sens + (spl - 94) + hpf;
dif = medido - esperado;
hay = ~isnan(medido);
ok = hay & ~isnan(esperado) & pureza >= UMBRAL_PUREZA;    % tonos fiables
malo = hay & ~ok;
if ~any(ok), disp('No hay capturas P7c_tono_<f>.wav fiables'); return; end
% Respuesta relativa a 1 kHz (quita el error absoluto del sonometro); si no hay 1 kHz, al tono mas cercano
[~, iRef] = min(abs(f - 1000) + 1e9*~ok);
rel = dif - dif(iRef);

fig = figure('Name', 'P7c respuesta', 'Position', [100 100 700 600]);
subplot(2, 1, 1);
semilogx(f(ok), medido(ok), 'o-', f(ok), esperado(ok), 's--', 'LineWidth', 1); grid on; hold on;
leyP7 = {'Medido', 'Esperado (sensibilidad + sonometro)'};
if any(malo)
    semilogx(f(malo), medido(malo), 'kx', 'MarkerSize', 8, 'LineWidth', 1.2);
    leyP7{end+1} = sprintf('Excluido (tono < %d %% de la energia)', 100*UMBRAL_PUREZA);
end
hold off; xlim([80 10000]); legend(leyP7, 'Location', 'best');
title('P7(c) Amplitud del tono captado por el INMP441');
xlabel('Frecuencia (Hz)'); ylabel('Amplitud (dBFS)');
subplot(2, 1, 2);
semilogx(f(ok), dif(ok), 'o-', f(ok), rel(ok), 'd-', 'LineWidth', 1); grid on; yline(0, ':');
xlim([80 10000]);
legend('Medido - esperado', sprintf('Medido - esperado, relativo a %d Hz', round(f(iRef))), 'Location', 'best');
title('Discrepancia con lo esperado');
xlabel('Frecuencia (Hz)'); ylabel('Diferencia (dB)');
guardar_fig(fig, 'figP7_respuesta');

writetable(table(f, spl, fMed, pureza, ok, medido, esperado, dif, rel, 'VariableNames', ...
    {'frecuencia_hz', 'nivel_dBSPL', 'frecuencia_medida_hz', 'fraccion_energia_tono', 'fiable', 'medido_dBFS', ...
     'esperado_dBFS', 'diferencia_dB', 'diferencia_rel_1k_dB'}), fullfile(r.resultados, 'P7c_respuesta.csv'));
guardar_resultados('P7c', { ...
    'Tonos fiables y excluidos', [sum(ok) sum(malo)]; ...
    'Tonos excluidos (Hz)', mat2str(f(malo)'); ...
    'fs de las capturas (Hz)', fs; ...
    sprintf('Diferencia medido - esperado en %d Hz (dB)', round(f(iRef))), dif(iRef); ...
    'Diferencia media, todos los tonos (dB)', mean(dif(ok)); ...
    'Rango de la respuesta relativa a 1 kHz, min y max (dB)', [min(rel(ok)) max(rel(ok))]});

function q = energia_en_tono(x, fs, fNom)
% Fraccion de la energia (sin continua, sobre 20 Hz) que cae en +-5 % de la frecuencia nominal
N = numel(x);
P = abs(fft((x - mean(x)) .* hann(N))).^2; P = P(1:floor(N/2)+1);
ff = (0:numel(P)-1)' * fs / N;
q = sum(P(ff > 0.95*fNom & ff < 1.05*fNom)) / sum(P(ff > 20));
end

function [f0, A] = amplitud_tono(x, fs, fNom)
% Frecuencia y amplitud de pico del tono mas fuerte entre 0.9 y 1.1 fNom.
% Ventana flat-top: error de amplitud < 0.02 dB aunque el tono caiga entre dos bins.
N = numel(x);
w = flattopwin(N);
X = fft((x - mean(x)) .* w, 4*N);
fk = (0:4*N-1)' * fs / (4*N);
b = find(fk >= 0.9*fNom & fk <= 1.1*fNom & fk < fs/2);
[m, i] = max(abs(X(b)));
f0 = fk(b(i));
A = 2*m / sum(w);
end
