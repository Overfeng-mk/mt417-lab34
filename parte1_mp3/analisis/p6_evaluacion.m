% Problema 6: tasa, distorsion, calidad y complejidad del codec propio (y comparacion con LAME)
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
r = rutas();
nombres = {'tono', 'musica', 'transitorio'};
tasas = [64 96 128 192];
nS = numel(nombres); nR = numel(tasas);

%% (a) y (b) Codificacion a cuatro tasas: tamano, compresion, SNR, SNR segmentada y NMR
bytes = zeros(nS, nR); tasaEf = bytes; snrG = bytes; snrS = bytes; nmr = bytes; pctNmr = bytes;
anchoBanda = bytes; birdies = bytes; snrB = bytes; nmrMed = bytes;
infos = cell(nS, nR);
for i = 1:nS
    [x, fs] = leer_wav([nombres{i} '.wav']);
    pcm = numel(x) * 2;                                         % bytes de PCM de 16 bits mono
    for j = 1:nR
        archivo = fullfile(r.resultados, sprintf('%s_%d.mp3', nombres{i}, tasas(j)));
        info = mp3_encode(x, archivo, tasas(j), struct('fs', fs));
        y = mp3_decode(archivo);
        [xa, ya] = alinear(x, y);
        m = metricas_audio(xa, ya, fs);
        [nmr(i,j), ~, pctNmr(i,j), nmrMed(i,j)] = nmr_medida(xa, ya, fs);
        bytes(i,j) = numel(info.bytes); tasaEf(i,j) = info.tasaEfectiva;
        snrG(i,j) = m.snr; snrS(i,j) = m.snrseg; snrB(i,j) = snr_banda(xa, ya, fs, 20, 7000);
        anchoBanda(i,j) = ancho_banda(xa, ya, fs); birdies(i,j) = birdies_por_s(info, fs);
        infos{i,j} = info;
        fprintf('%-11s %3d kbit/s: %6d bytes (%.1f:1), %.1f kbit/s, SNR %.1f dB, SNRseg %.1f dB, NMR %.1f dB (mediana %.1f), ancho %.1f kHz\n', ...
            nombres{i}, tasas(j), bytes(i,j), pcm/bytes(i,j), tasaEf(i,j), snrG(i,j), snrS(i,j), nmr(i,j), nmrMed(i,j), anchoBanda(i,j)/1000);
    end
end
pcm = 5*44100*2;
filas = {};
for i = 1:nS
    for j = 1:nR
        filas(end+1,:) = {nombres{i}, tasas(j), bytes(i,j), pcm/bytes(i,j), tasaEf(i,j), snrG(i,j), snrS(i,j), ...
            nmr(i,j), nmrMed(i,j), pctNmr(i,j), anchoBanda(i,j), birdies(i,j)}; %#ok<SAGROW>
    end
end
T = cell2table(filas, 'VariableNames', {'senal', 'tasa_kbps', 'bytes', 'compresion', 'tasa_efectiva_kbps', ...
    'SNR_dB', 'SNRseg_dB', 'NMR_dB', 'NMR_mediana_dB', 'bandas_NMR_mayor_0_pct', 'ancho_banda_Hz', 'birdies_por_s'});
disp(T);
writetable(T, fullfile(r.resultados, 'P6_tasa_distorsion.csv'));

fig = figure('Name', 'P6b metricas', 'Position', [100 100 900 300]);
titulos = {'SNR global', 'SNR segmentada', 'NMR media'};
datos = {snrG, snrS, nmr};
for k = 1:3
    subplot(1, 3, k);
    plot(tasas, datos{k}.', 'o-', 'LineWidth', 1); grid on; xticks(tasas);
    title(titulos{k}); xlabel('Tasa (kbit/s)'); ylabel('dB');
    if k == 3, yline(0, ':', 'NMR = 0'); end
    if k == 1, legend(nombres, 'Location', 'northwest'); end
end
guardar_fig(fig, 'figP6_metricas');

%% (c) Espectrogramas: original, 64 kbit/s y error (musica), y pre-eco (transitorios)
[x, fs] = leer_wav('musica.wav');
y = mp3_decode(fullfile(r.resultados, 'musica_64.mp3'));
[xa, ya] = alinear(x, y);
fig = figure('Name', 'P6c espectrogramas', 'Position', [100 100 800 800]);
senales = {xa, ya, ya - xa};
tit = {'Original (musica)', 'Codificada a 64 kbit/s', 'Error (codificada - original)'};
for k = 1:3
    subplot(3, 1, k);
    [s, f, t] = spectrogram(senales{k}, hann(1024), 768, 1024, fs);
    imagesc(t, f/1000, 20*log10(abs(s) + 1e-9)); axis xy; clim([-60 40]);
    cb = colorbar; cb.Label.String = '|STFT| (dB, referencia 1, sin normalizar)';
    title(tit{k}); xlabel('Tiempo (s)'); ylabel('Frecuencia (kHz)');
end
colormap(fig, parula);
guardar_fig(fig, 'figP6_espectrogramas');

[x, fs] = leer_wav('transitorio.wav');
y = mp3_decode(fullfile(r.resultados, 'transitorio_64.mp3'));
[xa, ya] = alinear(x, y);
k0 = round(1.3*fs); idx = k0 - round(0.05*fs) : k0 + round(0.05*fs);
fig = figure('Name', 'P6c pre-eco');
[s, f, t] = spectrogram(ya(idx) - xa(idx), hann(128), 112, 256, fs);
imagesc((t - 0.05)*1000, f/1000, 20*log10(abs(s) + 1e-9)); axis xy; clim([-80 0]);
cb = colorbar; cb.Label.String = '|STFT| del error (dB, referencia 1, sin normalizar)';
xline(0, 'w--', 'ataque');
title('Error alrededor de un ataque a 64 kbit/s (pre-eco antes de t = 0)');
xlabel('Tiempo respecto del ataque (ms)'); ylabel('Frecuencia (kHz)');
guardar_fig(fig, 'figP6_preeco');

%% (e) Codificador maduro (LAME por ffmpeg) a las mismas tasas, solo como referencia de comparacion
[estado, txt] = system('ffmpeg -hide_banner -encoders');
hayLame = estado == 0 && contains(txt, 'libmp3lame');
lame = nan(nS, nR, 6); lameTasa = nan(nS, nR);                 % lameTasa: archivo completo / duracion (kbit/s)                                          % SNR, SNRseg, NMR, ancho de banda, SNR 20 Hz-7 kHz, ganancia
if hayLame
    for i = 1:nS
        entrada = fullfile(r.senales, [nombres{i} '.wav']);
        [x, fs] = leer_wav([nombres{i} '.wav']);
        for j = 1:nR
            salida = fullfile(r.resultados, sprintf('%s_%d_lame.mp3', nombres{i}, tasas(j)));
            system(sprintf('ffmpeg -v error -y -i "%s" -ac 1 -c:a libmp3lame -b:a %dk "%s"', entrada, tasas(j), salida));
            lameTasa(i,j) = 8*dir(salida).bytes / (numel(x)/fs) / 1000;
            y = audioread(salida); y = y(:,1);
            [xa, ya] = alinear(x, y);
            g = ganancia_banda(xa, ya, fs); ya = ya / g;   % LAME (por ffmpeg) sale con ganancia 0.95: se compensa
            m = metricas_audio(xa, ya, fs);
            lame(i,j,1) = m.snr; lame(i,j,2) = m.snrseg; lame(i,j,3) = nmr_medida(xa, ya, fs);
            lame(i,j,4) = ancho_banda(xa, ya, fs); lame(i,j,5) = snr_banda(xa, ya, fs, 20, 7000); lame(i,j,6) = g;
        end
    end
    fprintf('\nLAME (ffmpeg, CBR) contra el codec propio, SNR / SNRseg / NMR (dB) / ancho de banda (kHz):\n');
    fprintf('(ganancia de la salida de LAME, compensada antes de medir: %.3f a %.3f)\n', min(lame(:,:,6), [], 'all'), max(lame(:,:,6), [], 'all'));
    for i = 1:nS
        for j = 1:nR
            fprintf('%-11s %3d kbit/s: LAME %5.1f / %5.1f / %5.1f / %4.1f   propio %5.1f / %5.1f / %5.1f / %4.1f\n', ...
                nombres{i}, tasas(j), lame(i,j,1), lame(i,j,2), lame(i,j,3), lame(i,j,4)/1000, ...
                snrG(i,j), snrS(i,j), nmr(i,j), anchoBanda(i,j)/1000);
        end
    end
    fig = figure('Name', 'P6e LAME');
    plot(tasas, nmr(2,:), 'o-', tasas, lame(2,:,3), 's--', 'LineWidth', 1); grid on; xticks(tasas);
    yline(0, ':', 'NMR = 0');
    legend('Codec propio', 'LAME', 'Location', 'northeast');
    title('NMR media de la musica: codec propio contra LAME'); xlabel('Tasa (kbit/s)'); ylabel('NMR (dB)');
    guardar_fig(fig, 'figP6_lame');
else
    disp('ffmpeg con libmp3lame no esta disponible: se omite el inciso (e)');
end

%% (f) Perfilador: tiempo por bloque del codificador y del decodificador
[x, fs] = leer_wav('musica.wav');
archivo = fullfile(r.resultados, 'musica_128_perfil.mp3');
profile clear; profile on;
mp3_encode(x, archivo, 128, struct('fs', fs));
profile off; pc = profile('info');
profile clear; profile on;
mp3_decode(archivo);
profile off; pd = profile('info');
bloquesC = {'polyphase_analysis', 'psymodel2', 'hybrid_mdct', 'alias_reduction', 'calc_xmin', ...
    'outer_loop', 'inner_loop', 'contar_bits', 'escribir_factores', 'escribir_huffman', 'format_frame'};
bloquesD = {'mp3_decode>huffman_decodificar', 'recuantificar', 'alias_reconstruction', 'imdct_hibrida', 'polyphase_synthesis'};
tC = tiempos(pc, bloquesC); tD = tiempos(pd, bloquesD);
totC = tiempo_total(pc, 'mp3_encode'); totD = tiempo_total(pd, 'mp3_decode');
G = 2*numel(infos{2,3}.trama); dur = 5;
fprintf('\nCodificador: %.1f s para %.0f s de audio (factor de tiempo real %.2f)\n', totC, dur, dur/totC);
fprintf('Decodificador: %.1f s (factor de tiempo real %.2f)\n', totD, dur/totD);
fig = figure('Name', 'P6f perfil', 'Position', [100 100 900 600]);
subplot(2,1,1);
barh(categorical(bloquesC, bloquesC), 1000*tC/G); grid on;
title(sprintf('Codificador: ms por granulo (total %.1f s, factor de tiempo real %.2f)', totC, dur/totC));
xlabel('ms por granulo (tiempo total de la funcion, incluye las que llama)');
subplot(2,1,2);
etiquetas = strrep(bloquesD, 'mp3_decode>', '');
barh(categorical(etiquetas, etiquetas), 1000*tD/G); grid on;
title(sprintf('Decodificador: ms por granulo (total %.1f s, factor de tiempo real %.2f)', totD, dur/totD));
xlabel('ms por granulo');
guardar_fig(fig, 'figP6_perfil');

save(fullfile(r.resultados, 'P6.mat'), 'tasas', 'nombres', 'bytes', 'tasaEf', 'snrG', 'snrS', 'snrB', 'nmr', 'lame', 'lameTasa');
guardar_resultados('P6', { ...
    'Tasas (kbit/s)', tasas; ...
    'Musica: compresion respecto de PCM 16 bits', pcm ./ bytes(2,:); ...
    'Musica: SNR (dB)', snrG(2,:); ...
    'Musica: SNR segmentada (dB)', snrS(2,:); ...
    'Musica: NMR media (dB)', nmr(2,:); ...
    'Musica: NMR mediana por granulo (dB)', nmrMed(2,:); ...
    'Tono: SNR (dB)', snrG(1,:); ...
    'Transitorios: SNR (dB)', snrG(3,:); ...
    'Musica: ancho de banda reproducido (Hz)', anchoBanda(2,:); ...
    'Musica LAME: NMR media (dB)', lame(2,:,3); ...
    'Codificador: factor de tiempo real (musica 128 kbit/s)', dur/totC; ...
    'Decodificador: factor de tiempo real', dur/totD});

function g = ganancia_banda(x, y, fs)
% Ganancia de y respecto de x medida entre 200 Hz y 4 kHz: el paso-bajo de LAME no debe confundirse
% con un cambio de nivel (en los transitorios casi toda la energia esta sobre 15 kHz)
X = fft(x); Y = fft(y);
f = (0:numel(X)-1)' * fs / numel(X); f = min(f, fs - f);
b = f > 200 & f < 4000;
g = real(sum(Y(b) .* conj(X(b)))) / sum(abs(X(b)).^2);
end

function b = birdies_por_s(info, fs)
% Birdies: veces por segundo que una banda de factores de escala por encima de 5 kHz pasa de nula a no
% nula o al reves entre granulos largos consecutivos (aparece y desaparece en el espectrograma).
% Solo cuentan los granulos con algun valor no nulo (el silencio no tiene birdies).
cfg = mp3_config(fs, 128);
G = info.granulo([info.granulo.bt] ~= 2);
G = G(arrayfun(@(g) any(g.ix), G));
activa = false(21, numel(G));
for g = 1:numel(G)
    a = accumarray(cfg.banda_l, abs(G(g).ix), [22 1], @max) > 0;
    activa(:, g) = a(1:21);
end
altas = find(cfg.sfb_l(1:21) * fs / 1152 >= 5000);
cambios = sum(sum(abs(diff(activa(altas, :), 1, 2))));
b = cambios / max(1, numel(G) * 576 / fs);
end

function f = ancho_banda(x, y, fs)
% Ancho de banda reproducido: la frecuencia mas alta donde la DEP de la salida esta a menos de 10 dB
% por debajo de la de la entrada (solo donde la entrada tiene contenido, a menos de 90 dB de su maximo)
[Px, fr] = pwelch(x, hann(2048), 1024, 2048, fs);
Py = pwelch(y, hann(2048), 1024, 2048, fs);
ok = Px > max(Px) * 1e-9 & Py >= 0.1 * Px;
f = fr(find(ok, 1, 'last'));
end

function t = tiempos(p, nombres)
t = zeros(size(nombres));
for k = 1:numel(nombres)
    i = find(strcmp({p.FunctionTable.FunctionName}, nombres{k}), 1);
    if ~isempty(i), t(k) = p.FunctionTable(i).TotalTime; end
end
end

function t = tiempo_total(p, nombre)
i = find(strcmp({p.FunctionTable.FunctionName}, nombre), 1);
t = p.FunctionTable(i).TotalTime;
end
