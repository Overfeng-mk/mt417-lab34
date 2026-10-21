% Problema 7(d): ruido propio del INMP441 con ponderacion A entre 20 Hz y 20 kHz.
% A 32 kHz (fs de operacion) solo se ve hasta 16 kHz y el filtro de diezmado del INMP441 corta en 0.423 fs
% = 13.5 kHz, asi que la caracterizacion se hace a 48 kHz (banda util 0.423*48 = 20.3 kHz).
% Captura (Erick, en silencio y con el microfono quieto):
%   addpath('parte2_firmware/herramientas')
%   esp32_capturas("COM5", 48000, 8, 1.3, "P7d_silencio_48k");    % ~10 s en 8 tramos
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();
archivos = dir(fullfile(repo, 'datos', 'mediciones', 'P7d_silencio_48k_*.wav'));
if isempty(archivos)
    disp('Faltan las capturas P7d_silencio_48k_*.wav (ver instrucciones al inicio del script)'); return
end
% Welch por tramo (sin los primeros 50 ms, transitorio del paso-alto) y promedio de los tramos
nfft = 8192; P = 0; total = 0;
for k = 1:numel(archivos)
    [x, fs] = audioread(fullfile(archivos(k).folder, archivos(k).name));
    x = x(round(0.05*fs):end);
    [Pk, f] = pwelch(x, hann(nfft), nfft/2, nfft, fs);       % potencia por Hz, dBFS de referencia: seno de amplitud 1
    P = P + Pk*numel(x); total = total + numel(x);
end
P = P / total;
% Ponderacion A (IEC 61672)
f2 = f.^2;
RA = 12194^2*f2.^2 ./ ((f2 + 20.6^2) .* sqrt((f2 + 107.7^2).*(f2 + 737.9^2)) .* (f2 + 12194^2));
A = (RA / RA(find(f >= 1000, 1))).^2;                         % ganancia en potencia, 0 dB en 1 kHz
banda = f >= 20 & f <= min(20000, 0.423*fs);
ruidoA = sum(P(banda) .* A(banda)) * (f(2) - f(1));
ruidoZ = sum(P(banda)) * (f(2) - f(1));
% dBFS referido a un seno de plena escala (potencia 1/2), como la sensibilidad de la hoja de datos
dBFS_A = 10*log10(ruidoA / 0.5); dBFS_Z = 10*log10(ruidoZ / 0.5);
sens = -26;                                                   % dBFS a 94 dB SPL (hoja de datos)
snrMedida = sens - dBFS_A; ein = 94 - snrMedida;
fprintf('Ruido 20 Hz-%.1f kHz: %.1f dBFS(A), %.1f dBFS sin ponderar\n', min(20000, 0.423*fs)/1000, dBFS_A, dBFS_Z);
fprintf('SNR = %.1f dB(A) (hoja de datos: 61 dBA); ruido equivalente de entrada %.1f dBA SPL (hoja: 33)\n', snrMedida, ein);
fig = figure('Name', 'P7d ruido');
semilogx(f, 10*log10(P / 0.5), f, 10*log10(P .* A / 0.5), 'LineWidth', 1); grid on; xlim([20 fs/2]);
xline(0.423*fs, ':', '0.423 f_s');
legend('Sin ponderar', 'Ponderacion A', 'Location', 'southwest');
title(sprintf('Ruido del INMP441 en silencio, Welch (%d tramos, f_s = %d Hz)', numel(archivos), fs));
xlabel('Frecuencia (Hz)'); ylabel('DEP (dBFS/Hz)');
guardar_fig(fig, 'figP7_ruido');
guardar_resultados('P7d', { ...
    'Ruido con ponderacion A, 20 Hz a 20 kHz (dBFS)', dBFS_A; ...
    'Ruido sin ponderar, misma banda (dBFS)', dBFS_Z; ...
    'SNR medida con sensibilidad -26 dBFS (dBA)', snrMedida; ...
    'Ruido equivalente de entrada (dBA SPL)', ein; ...
    'fs de la captura (Hz) y tramos', [fs numel(archivos)]});
