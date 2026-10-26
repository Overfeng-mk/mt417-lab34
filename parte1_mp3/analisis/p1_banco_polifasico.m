% Problema 1: banco de filtros polifasico de analisis y sintesis
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
fs = 44100;
cfg = mp3_config(fs);

%% (a) Prototipo h[n] a partir de C[n] y costo computacional
n = (0:511)';
h = cfg.C .* (-1).^floor(n/64);                 % alternancia de signo cada 64 muestras
multDirecto = 32*512;                           % filtrar con 32 filtros de 512 coef. y luego diezmar
multDirectoDiezmado = 32*512/32;                % calcular solo las salidas que sobreviven al diezmado
multPolifasico = (512 + 32*64)/32;              % ventana + matriz M por cada 32 muestras
fprintf('Multiplicaciones por muestra de entrada: directo %d, directo diezmado %d, polifasico %d\n', ...
    multDirecto, multDirectoDiezmado, multPolifasico);

%% (c) Respuesta en magnitud del prototipo y de las 32 subbandas
Nf = 2^16;
f = (0:Nf/2)'*fs/Nf;
H = abs(fft(h, Nf)); H = H(1:Nf/2+1);
HdB = 20*log10(H/max(H) + 1e-12);

f3 = f(find(HdB < -3, 1));
f60 = f(find(HdB < -60, 1));
f90 = f(find(HdB < -90, 1));
atenRechazo = max(HdB(f >= fs/64));
fprintf('Prototipo: -3 dB en %.1f Hz (fs/128 = %.1f Hz), -60 dB en %.1f Hz, -90 dB en %.1f Hz\n', f3, fs/128, f60, f90);
fprintf('Atenuacion en banda de rechazo (f >= fs/64): %.1f dB\n', atenRechazo);

fig = figure('Name', 'P1c prototipo');
subplot(2,1,1);
semilogx(f(2:end), HdB(2:end), 'LineWidth', 1); grid on;
xline(fs/128, '--', 'f_s/128'); xline(fs/64, '--', 'f_s/64');
xlim([10 fs/2]); ylim([-130 5]);
title('Respuesta en magnitud del prototipo h[n]');
xlabel('Frecuencia (Hz)'); ylabel('|H(f)| (dB)');
subplot(2,1,2);
plot(f, HdB, 'LineWidth', 1); grid on;
xline(fs/128, '--', 'f_s/128'); xline(fs/64, '--', 'f_s/64');
xlim([200 900]); ylim([-130 5]);
title('Detalle de la banda de transicion');
xlabel('Frecuencia (Hz)'); ylabel('|H(f)| (dB)');
guardar_fig(fig, 'figP1_prototipo');

Hm = zeros(Nf/2+1, 32);
for m = 0:31
    hm = h .* cos((2*m+1)*(n-16)*pi/64);
    Hk = abs(fft(hm, Nf));
    Hm(:,m+1) = Hk(1:Nf/2+1);
end
HmdB = 20*log10(Hm/max(Hm(:)) + 1e-12);

% Solapamiento entre las subbandas 0 y 1 (alrededor de fs/64)
cruce = HmdB(:,1) - HmdB(:,2);
[~, iCruce] = min(abs(cruce(f > 0 & f < fs/32)));
nivelCruce = HmdB(iCruce+1, 1);
ambas = HmdB(:,1) > -60 & HmdB(:,2) > -60;
anchoSolape = sum(ambas) * fs/Nf;
fprintf('Subbandas 0 y 1 se cruzan en %.1f Hz con %.1f dB; ancho con ambas sobre -60 dB: %.1f Hz\n', ...
    f(iCruce+1), nivelCruce, anchoSolape);

fig = figure('Name', 'P1c subbandas');
semilogx(f(2:4:end), HmdB(2:4:end,:), 'LineWidth', 0.6); grid on;   % 1 de cada 4 puntos: PDF liviano
xlim([20 fs/2]); ylim([-120 12]);
for m = [0:3, 4:2:30, 31]                                          % indice m de cada subbanda sobre su maximo
    text((2*m + 1)*fs/128, 6, sprintf('%d', m), 'HorizontalAlignment', 'center', 'FontSize', 6);
end
title('Respuesta en magnitud de las 32 subbandas h_m[n] (numero = indice m, centro en (2m+1) f_s/128)');
xlabel('Frecuencia (Hz)'); ylabel('|H_m(f)| (dB)');
guardar_fig(fig, 'figP1_subbandas');

%% (d) Energia por subbanda para tonos de 1 kHz, 5 kHz, 10.5 kHz y su suma
t = (0:fs-1)'/fs;
tonos = {1000, 5000, 10500, [1000 5000 10500]};
fig = figure('Name', 'P1d tonos');
fuga = zeros(3, 2);
for k = 1:4
    x = zeros(size(t));
    for f0 = tonos{k}, x = x + 0.25*sin(2*pi*f0*t); end
    st = mp3_state_init(cfg);
    E = zeros(1, 32);
    for g = 1:floor(numel(x)/576)
        [S, st] = polyphase_analysis(x((g-1)*576 + (1:576)), st, cfg);
        E = E + sum(S.^2, 1);
    end
    EdB = 10*log10(E/max(E));
    subplot(2,2,k);
    stem(0:31, EdB, 'filled', 'MarkerSize', 3, 'BaseValue', -120); grid on;
    ylim([-120 5]);
    title(sprintf('Tono(s): %s Hz', num2str(tonos{k})));
    xlabel('Subbanda m'); ylabel('Energia relativa (dB)');
    if k <= 3
        [~, b] = max(E);
        esperada = floor(tonos{k}/(fs/64));
        fuga(k,:) = [EdB(max(b-1,1)) EdB(min(b+1,32))];
        fprintf('Tono %5d Hz: maximo en subbanda %d (esperada %d); fuga a vecinas: %.1f dB y %.1f dB\n', ...
            tonos{k}, b-1, esperada, fuga(k,1), fuga(k,2));
    end
end
guardar_fig(fig, 'figP1_energia_tonos');

%% (e) Reconstruccion con el banco de sintesis, retardo y SNR
[x, fs] = leer_wav('musica.wav');
st = mp3_state_init(cfg);
nG = floor(numel(x)/576);
y = zeros(nG*576, 1);
for g = 1:nG
    idx = (g-1)*576 + (1:576);
    [S, st] = polyphase_analysis(x(idx), st, cfg);
    [y(idx), st] = polyphase_synthesis(S, st, cfg);
end
x = x(1:nG*576);
L = 2^nextpow2(2*numel(x));
r = real(ifft(fft(y, L) .* conj(fft(x, L))));   % correlacion cruzada por FFT
maxRet = 2000;
[~, iMax] = max(r(1:maxRet+1));
retardo = iMax - 1;
e = y(retardo+1:end) - x(1:end-retardo);
snrRec = 10*log10(sum(x(1:end-retardo).^2) / sum(e.^2));
fprintf('Retardo analisis-sintesis: %d muestras; SNR de reconstruccion: %.1f dB\n', retardo, snrRec);

fig = figure('Name', 'P1e reconstruccion');
subplot(3,1,1);
stem(0:maxRet, r(1:maxRet+1)/max(r), 'Marker', 'none'); grid on;
title('Correlacion cruzada entre la salida y la entrada');
xlabel('Retardo (muestras)'); ylabel('r_{yx} normalizada');
subplot(3,1,2);
tt = (0:999)'/fs*1000; i0 = 44100;
plot(tt, x(i0+(1:1000)), tt, y(i0+retardo+(1:1000)), '--'); grid on;
legend('Entrada', 'Salida desplazada'); title('Senal original y reconstruida (retardo compensado)');
xlabel('Tiempo (ms)'); ylabel('Amplitud');
subplot(3,1,3);
plot((0:numel(e)-1)/fs, e); grid on;
title(sprintf('Error de reconstruccion (SNR = %.1f dB)', snrRec));
xlabel('Tiempo (s)'); ylabel('Amplitud');
guardar_fig(fig, 'figP1_reconstruccion');

guardar_resultados('P1', { ...
    'Multiplicaciones por muestra, filtrado directo', multDirecto; ...
    'Multiplicaciones por muestra, directo diezmado', multDirectoDiezmado; ...
    'Multiplicaciones por muestra, polifasico', multPolifasico; ...
    'Prototipo -3 dB (Hz)', f3; ...
    'Prototipo -60 dB (Hz)', f60; ...
    'Prototipo -90 dB (Hz)', f90; ...
    'Atenuacion en rechazo (dB)', atenRechazo; ...
    'Cruce subbandas 0-1 (Hz)', f(iCruce+1); ...
    'Nivel en el cruce (dB)', nivelCruce; ...
    'Ancho de solapamiento sobre -60 dB (Hz)', anchoSolape; ...
    'Fuga 1 kHz (dB, inferior y superior)', fuga(1,:); ...
    'Fuga 5 kHz (dB, inferior y superior)', fuga(2,:); ...
    'Fuga 10.5 kHz (dB, inferior y superior)', fuga(3,:); ...
    'Retardo analisis-sintesis (muestras)', retardo; ...
    'SNR de reconstruccion (dB)', snrRec});
