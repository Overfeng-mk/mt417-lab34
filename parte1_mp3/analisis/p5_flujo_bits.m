% Problema 5: formateo del flujo, decodificador propio, interoperabilidad y errores de bit
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
r = rutas();
fs = 44100;
cfg = mp3_config(fs, 128);

%% (a) Bytes por trama y regla de relleno
tasas = [64 96 128 192];
fprintf('Bytes por trama 144 R / fs a 44.1 kHz:\n');
for R = tasas
    b = 144*R*1000/fs;
    fprintf('  %3d kbit/s: %.3f bytes -> %d sin relleno; %.1f %% de las tramas llevan relleno\n', ...
        R, b, floor(b), 100*(b - floor(b)));
end
mp3 = fullfile(r.resultados, 'musica_128.mp3');
info = mp3_encode(fullfile(r.senales, 'musica.wav'), mp3, 128);
pads = [info.trama.padding];
fprintf('A 128 kbit/s: %.1f %% de tramas con relleno; tramas sin relleno: %s ...\n', ...
    100*mean(pads), sprintf('%d ', find(pads == 0, 5)));
cab = info.bytes(1:4);
fprintf('Cabecera de la primera trama: %s (hex) = %s\n', sprintf('%02X', cab), ...
    strjoin(cellstr(dec2bin(cab, 8)), ' '));
fprintf('Tasa efectiva: %.2f kbit/s\n', info.tasaEfectiva);

%% (c) Decodificador propio contra la reconstruccion local del codificador
[yDec, ~, infoDec] = mp3_decode(mp3, fullfile(r.resultados, 'musica_128_decodificada.wav'));
% reconstruccion local: mismos coeficientes recuantificados que vera el decodificador
st = mp3_state_init(cfg); G = info.granulo;
yLoc = zeros(576*numel(G), 1);
for g = 1:numel(G)
    xr = alias_reconstruction(G(g).xq, G(g).bt, cfg);
    [S, st] = imdct_hibrida(xr, G(g).bt, st, cfg);
    [yLoc((g-1)*576 + (1:576)), st] = polyphase_synthesis(S, st, cfg);
end
n = min(numel(yDec), numel(yLoc));
difLocal = max(abs(yDec(1:n) - yLoc(1:n)));
fprintf('Decodificador propio contra reconstruccion local: diferencia maxima %.2e (%d tramas, %d sin reserva)\n', ...
    difLocal, infoDec.tramas, infoDec.descartadas);

% Interoperabilidad: ffmpeg si esta instalado y el decodificador de MATLAB (audioread)
[estado, salidaFF] = system(sprintf('ffmpeg -v error -i "%s" -f null -', mp3));
if estado == 0
    if isempty(strtrim(salidaFF))
        fprintf('ffmpeg: decodifica sin mensajes de error\n');
    else
        fprintf('ffmpeg reporta:\n%s\n', salidaFF);
    end
else
    fprintf('ffmpeg no esta disponible en esta PC (instalarlo para el inciso c)\n');
end
yRef = audioread(mp3); yRef = yRef(:,1);
[x, ~] = leer_wav('musica.wav');
dRef = retardo(x, yRef); dDec = retardo(x, yDec);
snrRef = snr_alineada(x, yRef, dRef); snrDec = snr_alineada(x, yDec, dDec);
fprintf('audioread (decodificador del sistema): SNR %.1f dB; decodificador propio: SNR %.1f dB\n', snrRef, snrDec);

%% (d) Errores de bit aleatorios en los datos principales
inicios = cumsum([1 info.trama.bytes]);
esDatos = false(1, numel(info.bytes)*8);
for f = 1:numel(info.trama)
    a = inicios(f) + 4 + 17; e = inicios(f+1) - 1;   % sin cabecera ni informacion lateral
    esDatos((a-1)*8 + 1 : e*8) = true;
end
posDatos = find(esDatos);
ber = [1e-5 1e-4];
rng(5);
fig = figure('Name', 'P5d errores');
snrErr = zeros(size(ber)); granErr = zeros(size(ber));
for k = 1:numel(ber)
    bits = reshape(dec2bin(info.bytes, 8).' - '0', 1, []);
    nErr = max(1, round(ber(k)*numel(posDatos)));
    flip = posDatos(randperm(numel(posDatos), nErr));
    bits(flip) = 1 - bits(flip);
    bytesErr = uint8(reshape(bits, 8, []).' * 2.^(7:-1:0).');
    [yE, ~, infoE] = mp3_decode(bytesErr.');
    snrErr(k) = snr_alineada(x, yE, dDec); granErr(k) = infoE.errores;
    audiowrite(fullfile(r.resultados, sprintf('musica_128_ber_%g.wav', ber(k))), ...
        max(-1, min(1 - 2^-15, yE)), fs, 'BitsPerSample', 16);
    fprintf('BER %g: %d bits invertidos, %d granulos con Huffman invalido, SNR %.1f dB\n', ...
        ber(k), nErr, infoE.errores, snrErr(k));
    subplot(numel(ber), 1, k);
    m = min(numel(yE), numel(yDec));
    t = (0:m-1)/fs;
    plot(t, yE(1:m) - yDec(1:m)); grid on;
    title(sprintf('Diferencia por errores de bit, BER = %g (%d bits invertidos)', ber(k), nErr));
    xlabel('Tiempo (s)'); ylabel('Diferencia');
end
guardar_fig(fig, 'figP5_errores');

guardar_resultados('P5', { ...
    'Bytes por trama a 128 kbit/s', 144*128000/fs; ...
    'Tramas con relleno a 128 kbit/s (%)', 100*mean(pads); ...
    'Cabecera primera trama (hex)', sprintf('%02X', cab); ...
    'Diferencia decodificador vs reconstruccion local', difLocal; ...
    'SNR con audioread (dB)', snrRef; ...
    'SNR con decodificador propio (dB)', snrDec; ...
    'SNR con BER 1e-5 y 1e-4 (dB)', snrErr; ...
    'Granulos con Huffman invalido (BER 1e-5 y 1e-4)', granErr});

function d = retardo(x, y)
L = 2^nextpow2(numel(x) + numel(y));
c = real(ifft(fft(y, L) .* conj(fft(x, L))));
[~, i] = max(c(1:4001));
d = i - 1;
end

function s = snr_alineada(x, y, d)
n = min(numel(x), numel(y) - d);
e = y(d+1:d+n) - x(1:n);
s = 10*log10(sum(x(1:n).^2) / sum(e.^2));
end
