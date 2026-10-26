% Problema 10: IMA ADPCM (referencia en MATLAB, igual bit a bit a main/ima_adpcm.c y al decodificador de ffmpeg)
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'), fullfile(repo, 'parte1_mp3', 'codec'));
r = rutas();
fsG = 32000;                                                  % fs de grabacion (contrato)

% Senales: la musica de prueba, y mientras no haya grabaciones propias, la voz 'mtlb' y el coro 'handel'
% que trae MATLAB. Las grabaciones del ESP32 en datos/grabaciones/*.wav se agregan solas.
[xm, fsm] = leer_wav('musica.wav');
S = struct('nombre', 'musica (44.1 kHz -> 32 kHz)', 'x', resample(xm, 320, 441), 'fs', fsG, 'tipo', 'cancion');
load mtlb;   S(end+1) = struct('nombre', 'voz mtlb de MATLAB (7.4 kHz)', 'x', mtlb(:), 'fs', Fs, 'tipo', 'voz');
load handel; S(end+1) = struct('nombre', 'coro handel de MATLAB (8.2 kHz)', 'x', y(:), 'fs', Fs, 'tipo', 'cancion');
grab = dir(fullfile(repo, 'datos', 'grabaciones', '*.wav'));
for k = 1:numel(grab)
    archivo = fullfile(grab(k).folder, grab(k).name);
    try
        [xg, fg] = audioread(archivo);
    catch
        [xg, fg] = wav_ima_leer(archivo);                         % A###.WAV del ESP32 (IMA ADPCM)
    end
    S(end+1) = struct('nombre', grab(k).name, 'x', xg(:,1), 'fs', fg, 'tipo', 'grabacion'); %#ok<SAGROW>
end

%% (b) Ganancia de prediccion: teoria y rho1 de cada senal
rho = linspace(0, 0.999, 500);
fig = figure('Name', 'P10b prediccion');
semilogy(rho, 1./(1 - rho.^2), rho, 1./(2*(1 - rho)), 'LineWidth', 1); hold on; grid on;
yline(1, ':'); xline(0.5, ':', '\rho_1 = 0.5');
fprintf('Senal | fs | rho1 | Gp optimo (dB) | Gp con a = 1 (dB) | Gp medido con a = 1 (dB)\n');
tabla = cell(numel(S), 6);
for k = 1:numel(S)
    x = S(k).x - mean(S(k).x);
    rho1 = sum(x(2:end).*x(1:end-1)) / sum(x.^2);
    gpOpt = 10*log10(1/(1 - rho1^2)); gpUno = 10*log10(1/(2*(1 - rho1)));
    gpMed = 10*log10(var(x) / var(diff(x)));
    semilogy(rho1, 1/(2*(1 - rho1)), 'o', 'MarkerSize', 7, 'LineWidth', 1.2);
    tabla(k,:) = {S(k).nombre, S(k).fs, rho1, gpOpt, gpUno, gpMed};
    fprintf('%s | %d | %.4f | %.1f | %.1f | %.1f\n', S(k).nombre, S(k).fs, rho1, gpOpt, gpUno, gpMed);
end
hold off; ylim([0.5 1e3]);
legend([{'G_p optimo 1/(1-\rho_1^2)', 'G_p con a = 1: 1/(2(1-\rho_1))', '', ''}, {S.nombre}], 'Location', 'northwest');
title('Ganancia de prediccion de primer orden'); xlabel('\rho_1'); ylabel('G_p (veces)');
guardar_fig(fig, 'figP10_prediccion');
writetable(cell2table(tabla, 'VariableNames', {'senal', 'fs', 'rho1', 'Gp_optimo_dB', 'Gp_a1_teorico_dB', 'Gp_a1_medido_dB'}), ...
    fullfile(r.resultados, 'P10b_prediccion.csv'));

%% (c) Muestras por bloque y razon de compresion exacta
mpb = 1 + 2*(256 - 4);
razonDatos = 2*mpb / 256;
N = 5*fsG; B = ceil(N/mpb);
razonArchivo = (44 + 2*N) / (60 + 256*B);
fprintf('Muestras por bloque: %d; razon 16 bits / ADPCM: %.4f:1 (solo datos), %.4f:1 con cabeceras WAV para 5 s\n', ...
    mpb, razonDatos, razonArchivo);
fprintf('Tasa a %d Hz: %.2f kbit/s (PCM: %.0f kbit/s)\n', fsG, fsG*256*8/mpb/1000, fsG*16/1000);

%% (d) WAV contra ADPCM contra MP3 a tasa parecida (protocolo de DECISIONES.md, punto 11)
x = S(1).x; x = max(-1, min(1 - 2^-15, x));
xi = int16(round(x*32768)); xq = double(xi)/32768;          % el PCM de 16 bits es la referencia
bl = ima_adpcm_cod(xi);
ya = double(ima_adpcm_dec(bl, numel(xi)))/32768;
wav_ima_escribir(fullfile(r.resultados, 'musica_32k_ima.wav'), bl, fsG, numel(xi));
audiowrite(fullfile(r.resultados, 'musica_32k_pcm.wav'), xq, fsG, 'BitsPerSample', 16);
[yLeido, ~] = wav_ima_leer(fullfile(r.resultados, 'musica_32k_ima.wav'));
assert(isequal(yLeido, ya), 'El WAV IMA escrito y leido no coincide');
mA = metricas_audio(xq, ya, fsG);
% MP3 propio a 128 kbit/s (44.1 kHz) de P6, comparado contra la musica original
y3 = mp3_decode(fullfile(r.resultados, 'musica_128.mp3'));
[x3, y3] = alinear(xm, y3);
m3 = metricas_audio(x3, y3, fsm);
b3 = dir(fullfile(r.resultados, 'musica_128.mp3')).bytes;
filas = {
    'WAV PCM 16 bits, 32 kHz', 512, 2*N + 44, Inf, Inf, Inf;
    'IMA ADPCM, 32 kHz', fsG*256*8/mpb/1000, 60 + 256*B, mA.snr, mA.snrseg, snr_banda(xq, ya, fsG, 20, 7000);
    'MP3 propio, 128 kbit/s, 44.1 kHz', 128, b3, m3.snr, m3.snrseg, snr_banda(x3, y3, fsm, 20, 7000)};
Tc = cell2table(filas, 'VariableNames', {'formato', 'tasa_kbps', 'bytes_5s', 'SNR_dB', 'SNRseg_dB', 'SNR_20Hz_7kHz_dB'});
disp('Musica, 5 s:'); disp(Tc);
writetable(Tc, fullfile(r.resultados, 'P10d_comparacion.csv'));

% Puntos de tasa-distorsion de ADPCM a 32, 16 y 8 kHz (para la figura comparativa)
rdA = zeros(3, 4);                                          % fs, kbit/s, SNR, SNR 20 Hz-min(7 kHz, Nyquist)
fsL = [32000 16000 8000];
for k = 1:3
    xk = resample(xm, fsL(k), fsm); xk = max(-1, min(1 - 2^-15, xk));
    xik = int16(round(xk*32768)); xqk = double(xik)/32768;
    yk = double(ima_adpcm_dec(ima_adpcm_cod(xik), numel(xik)))/32768;
    mk = metricas_audio(xqk, yk, fsL(k));
    bytesK = 60 + 256*ceil(numel(xik)/mpb);                   % WAV IMA completo: cabecera de 60 B + bloques
    rdA(k,:) = [fsL(k), 8*bytesK/(numel(xik)/fsL(k))/1000, mk.snr, snr_banda(xqk, yk, fsL(k), 20, min(7000, 0.45*fsL(k)))];
end
disp('ADPCM de la musica segun fs: [fs, kbit/s, SNR, SNR en banda]'); disp(rdA);

%% (e) Memoria para 5 s a 32 kHz
memoria = [N*2, N*4, 256*B];
fprintf('5 s a 32 kHz: int16 %d B, float32 %d B, IMA ADPCM %d B (%d bloques)\n', memoria, B);

save(fullfile(r.resultados, 'P10.mat'), 'rdA', 'mA', 'm3', 'memoria', 'razonDatos', 'razonArchivo');
guardar_resultados('P10', { ...
    'Muestras por bloque (nBlockAlign 256)', mpb; ...
    'Razon de compresion, solo datos', razonDatos; ...
    'Razon de compresion con cabeceras, 5 s a 32 kHz', razonArchivo; ...
    'Tasa ADPCM a 32 kHz (kbit/s)', fsG*256*8/mpb/1000; ...
    'rho1 de cada senal', [tabla{:,3}]; ...
    'ADPCM musica 32 kHz: SNR, SNRseg, SNR 20 Hz-7 kHz (dB)', [mA.snr mA.snrseg snr_banda(xq, ya, fsG, 20, 7000)]; ...
    'MP3 128 kbit/s musica: SNR, SNRseg, SNR 20 Hz-7 kHz (dB)', [m3.snr m3.snrseg snr_banda(x3, y3, fsm, 20, 7000)]; ...
    'Memoria 5 s a 32 kHz: int16, float32, ADPCM (bytes)', memoria});
