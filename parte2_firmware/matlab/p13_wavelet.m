% Problema 13: DWT (Haar y db2 por lifting), bandas, umbralado de Donoho-Johnstone y compresor wavelet
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'), fullfile(repo, 'parte1_mp3', 'codec'));
r = rutas();
fs = 16000; N = 1024; J = 5;

%% (a) Particion del plano tiempo-frecuencia (zona de 0 a 2 kHz y 0 a 26 ms)
fig = figure('Name', 'P13a plano t-f', 'Position', [100 100 1000 300]);
T = 26.1; F = 2000;
esquemas = {
    'Banco polifasico (32 bandas)', 44100/64, 32/44100*1000, [];
    'MDCT bloque largo', 44100/1152, 576/44100*1000, [];
    'MDCT bloque corto', 44100/384, 192/44100*1000, [];
    'DWT J = 5 a 16 kHz', [], [], [250 2; 250 2; 500 1; 1000 0.5]};   % (alto Hz, ancho ms) de a5, d5, d4, d3
for k = 1:4
    subplot(1, 4, k); hold on;
    if k < 4
        df = esquemas{k,2}; dt = esquemas{k,3};
        for f0 = 0:df:F-1e-9
            for t0 = 0:dt:T-1e-9
                rectangle('Position', [t0 f0 dt df], 'EdgeColor', [0 0.3 0.7]);
            end
        end
    else
        f0 = 0;
        for b = 1:4
            df = esquemas{k,4}(b,1); dt = esquemas{k,4}(b,2);
            for t0 = 0:dt:T-1e-9
                rectangle('Position', [t0 f0 dt df], 'EdgeColor', [0.8 0.3 0]);
            end
            f0 = f0 + df;
        end
    end
    hold off; xlim([0 T]); ylim([0 F]); box on;
    title(esquemas{k,1}); xlabel('Tiempo (ms)');
    if k == 1, ylabel('Frecuencia (Hz)'); end
end
guardar_fig(fig, 'figP13_plano_tf');

%% (b) Reconstruccion perfecta, lifting contra convolucion y costo
rng(13); x = randn(N, 1);
for tipo = {'haar', 'db2'}
    c = dwt_lifting(x, J, tipo{1});
    errPR = max(abs(idwt_lifting(c, J, tipo{1}) - x));
    errConv = max(abs(c - dwt_convolucion(x, J, tipo{1})));
    errEnergia = abs(sum(c.^2) - sum(x.^2)) / sum(x.^2);
    fprintf('%s: reconstruccion %.1e, lifting - convolucion %.1e, energia relativa %.1e\n', tipo{1}, errPR, errConv, errEnergia);
end
% Multiplicaciones por muestra de entrada (J niveles: el nivel j procesa N/2^(j-1) muestras)
factor = sum(2.^-(0:J-1));                                   % 1 + 1/2 + ... = 1.94 para J = 5
costo = [1.5 2; 2.5 4] * factor;                             % [lifting, convolucion] para haar y db2
fprintf('Multiplicaciones por muestra (J = 5): Haar lifting %.2f, convolucion %.2f; db2 lifting %.2f, convolucion %.2f\n', costo');

%% (c) Bandas de cada nivel y energia por nivel en una cancion
bandas = [fs./2.^((1:J)+1); fs./2.^(1:J)]';                  % d1..d5: [inferior superior]
fprintf('Bandas a 16 kHz: '); fprintf('d%d %.0f-%.0f Hz, ', [(1:J)' bandas]'); fprintf('a5 0-%.0f Hz\n', fs/2^(J+1));
[xm, fsm] = leer_wav('musica.wav');
x16 = resample(xm, fs, fsm);
nT = floor(numel(x16)/N);
E = zeros(J+1, nT);
for t = 1:nT
    c = dwt_lifting(x16((t-1)*N + (1:N)), J, 'db2');
    E(1, t) = sum(c(1:N/2^J).^2);                            % a5
    ini = N/2^J;
    for j = J:-1:1
        L = N/2^j;
        E(J - j + 2, t) = sum(c(ini + (1:L)).^2);            % d5, d4, ..., d1
        ini = ini + L;
    end
end
fig = figure('Name', 'P13c energia por nivel');
plot((1:nT)*N/fs, 10*log10(E + 1e-12).', 'LineWidth', 1); grid on;
legend({'a5 (0-250 Hz)', 'd5 (250-500 Hz)', 'd4 (0.5-1 kHz)', 'd3 (1-2 kHz)', 'd2 (2-4 kHz)', 'd1 (4-8 kHz)'}, ...
    'Location', 'eastoutside');
title('Energia por nivel de la DWT db2 (tramas de 1024 muestras a 16 kHz, musica)');
xlabel('Tiempo (s)'); ylabel('Energia (dB)');
guardar_fig(fig, 'figP13_energia_niveles');

%% (d) Umbralado suave de Donoho-Johnstone contra un filtro lineal
% Voz: la grabacion propia del microfono si existe (datos/grabaciones/voz*.wav, P10), si no la 'mtlb' de MATLAB.
% Se le suma ruido blanco conocido para poder medir la SNR contra la voz grabada (referencia).
grabVoz = dir(fullfile(repo, 'datos', 'grabaciones', 'voz*.wav'));
if ~isempty(grabVoz)
    [v0, fv] = audioread(fullfile(grabVoz(1).folder, grabVoz(1).name));
    voz = resample(v0(:,1), fs, fv); origenVoz = sprintf('grabacion propia %s', grabVoz(1).name);
else
    load mtlb; voz = resample(mtlb(:), fs, Fs); origenVoz = 'mtlb de MATLAB';
end
voz = voz - mean(voz); voz = 0.5*voz/max(abs(voz));
fprintf('P13d con la voz: %s\n', origenVoz);
rng(7);
ruido = randn(size(voz)); ruido = ruido * sqrt(sum(voz.^2)/sum(ruido.^2)) / 10^(10/20);   % SNR de entrada 10 dB
xn = voz + ruido;
snrdB = @(y) 10*log10(sum(voz.^2) / sum((y - voz).^2));
yBloques = denoise(xn, N, J, 'bloques', 'suave');
yWola = denoise(xn, N, J, 'wola', 'suave');
yDura = denoise(xn, N, J, 'wola', 'dura');               % comparacion: umbral duro con el mismo lambda
[b, a] = butter(2, 4000/(fs/2));
yLin = filter(b, a, xn);
[~, yLinA] = alinear(voz, yLin);                              % el biquad casi no tiene retardo, pero se alinea igual
resD = [snrdB(xn), snrdB(yBloques), snrdB(yWola), snrdB(yDura), ...
    10*log10(sum(voz(1:numel(yLinA)).^2)/sum((yLinA - voz(1:numel(yLinA))).^2))];
fprintf(['Voz con ruido blanco: entrada %.1f dB; umbral suave por bloques %.1f dB; suave con solapamiento %.1f dB; ' ...
    'duro con solapamiento %.1f dB; pasa-bajo 4 kHz %.1f dB\n'], resD);
% Audios para la comparacion por escucha (P13d): entrada con ruido, umbral suave y pasa-bajo lineal
dirEsc = fullfile(repo, 'datos', 'resultados', 'P13d_escucha'); if ~exist(dirEsc, 'dir'), mkdir(dirEsc); end
audiowrite(fullfile(dirEsc, 'voz_con_ruido.wav'), 0.9*xn/max(abs(xn)), fs);
audiowrite(fullfile(dirEsc, 'umbral_suave.wav'), 0.9*yWola/max(abs(xn)), fs);
audiowrite(fullfile(dirEsc, 'pasa_bajo_4k.wav'), 0.9*yLin/max(abs(xn)), fs);
fig = figure('Name', 'P13d umbralado');
t = (0:numel(voz)-1)/fs;
plot(t, xn, t, yWola, t, voz, 'LineWidth', 0.8); grid on;
legend('Con ruido (10 dB)', 'Umbralado suave, solapamiento 50 %', 'Original', 'Location', 'southwest');
title('Umbral universal \lambda = \sigma (2 ln N)^{1/2}, \sigma = MAD(d_1)/0.6745'); xlabel('Tiempo (s)');
ylabel('Amplitud normalizada (adimensional)');
guardar_fig(fig, 'figP13_umbralado');

%% (e) Compresor: umbralado, cuantificacion uniforme y codigo de Golomb exponencial con corridas de ceros
x16 = max(-1, min(1, x16)); x16 = x16(1:nT*N);
pasos = [0.002 0.004 0.008 0.016 0.032 0.064 0.128];
rd = zeros(numel(pasos), 4);                                   % paso, kbit/s, SNR, SNR 20 Hz-7 kHz
for k = 1:numel(pasos)
    [bits, y] = compresor(x16, N, J, pasos(k), k == 3);         % el tercero verifica el flujo real
    m = metricas_audio(x16, y, fs);
    rd(k,:) = [pasos(k), bits/(numel(x16)/fs)/1000, m.snr, snr_banda(x16, y, fs, 20, 7000)];
end
disp('Compresor wavelet (musica a 16 kHz): [paso, kbit/s, SNR, SNR 20 Hz-7 kHz]'); disp(rd);

save(fullfile(r.resultados, 'P13.mat'), 'rd', 'resD', 'costo', 'bandas');
guardar_resultados('P13', { ...
    'Bandas d1..d5 a 16 kHz, limite inferior (Hz)', bandas(:,1)'; ...
    'Multiplicaciones por muestra Haar lifting / convolucion', costo(1,:); ...
    'Multiplicaciones por muestra db2 lifting / convolucion', costo(2,:); ...
    'Voz usada en P13d (con ruido blanco sumado a 10 dB de SNR)', origenVoz; ...
    'Voz+ruido SNR: entrada, suave bloques, suave solapado, duro solapado, pasa-bajo (dB)', resD; ...
    'Compresor: kbit/s para cada paso', rd(:,2)'; ...
    'Compresor: SNR para cada paso (dB)', rd(:,3)'});

function y = denoise(x, N, J, modo, umbral)
% Umbralado suave de los detalles con el umbral universal; la aproximacion no se toca
x = x(:); L = numel(x);
switch modo
    case 'bloques'                      % tramas independientes con extension periodica
        K = ceil(L/N); x(end+1:K*N) = 0; y = zeros(size(x));
        for k = 1:K
            idx = (k-1)*N + (1:N);
            y(idx) = umbralar(x(idx), N, J, umbral);
        end
    case 'wola'                         % ventana raiz de Hann en analisis y sintesis, salto N/2
        w = sqrt(0.5*(1 - cos(2*pi*(0:N-1)'/N)));
        H = N/2; K = ceil(L/H) + 1;
        x = [zeros(H, 1); x; zeros(K*H + N - L, 1)]; y = zeros(size(x));
        for k = 0:K-1
            idx = k*H + (1:N);
            y(idx) = y(idx) + w .* umbralar(w .* x(idx), N, J, umbral);
        end
        y = y(H+1:end);
end
y = y(1:L);
end

function y = umbralar(x, N, J, umbral)
c = dwt_lifting(x, J, 'db2');
d1 = c(N/2+1:N);
sigma = median(abs(d1)) / 0.6745;
lambda = sigma * sqrt(2*log(N));
det = N/2^J+1 : N;
if strcmp(umbral, 'suave')
    c(det) = sign(c(det)) .* max(abs(c(det)) - lambda, 0);    % encoge todos los coeficientes en lambda
else
    c(det) = c(det) .* (abs(c(det)) > lambda);              % conserva intactos los que superan lambda
end
y = idwt_lifting(c, J, 'db2');
end

function [bits, y] = compresor(x, N, J, paso, verificar)
% Por trama: DWT db2, cuantificacion uniforme q = round(c/paso) (zona muerta en 0), y por cada
% coeficiente no nulo: corrida de ceros previa y |q|-1 en Golomb exponencial de orden 0, mas el signo.
% Al final de la trama, la corrida de ceros restante. El paso es global (cabecera de 32 bits).
K = numel(x)/N; y = zeros(size(x)); bits = 32;
eg = @(v) 2*floor(log2(v + 1)) + 1;                          % largo del codigo de Golomb exponencial
for k = 1:K
    idx = (k-1)*N + (1:N);
    q = round(dwt_lifting(x(idx), J, 'db2') / paso);
    nz = find(q);
    corridas = diff([0; nz]) - 1;
    bits = bits + sum(eg(corridas)) + sum(eg(abs(q(nz)) - 1)) + numel(nz) + eg(N - max([0; nz]));
    if verificar
        flujo = codificar(q); qd = decodificar(flujo, N);
        assert(isequal(qd, q), 'El flujo del compresor no se decodifica igual');
        assert(numel(flujo) == sum(eg(corridas)) + sum(eg(abs(q(nz)) - 1)) + numel(nz) + eg(N - max([0; nz])));
    end
    y(idx) = idwt_lifting(q * paso, J, 'db2');
end
end

function s = codificar(q)
nz = find(q); s = ''; prev = 0;
for i = nz'
    s = [s, golomb(i - prev - 1), golomb(abs(q(i)) - 1), char('0' + (q(i) < 0))]; %#ok<AGROW>
    prev = i;
end
s = [s, golomb(numel(q) - prev)];
end

function q = decodificar(s, N)
q = zeros(N, 1); p = 1; pos = 0;
while true
    [run, p] = leer_golomb(s, p);
    pos = pos + run;
    if pos >= N, break; end
    [m, p] = leer_golomb(s, p);
    sg = 1 - 2*(s(p) == '1'); p = p + 1;
    pos = pos + 1;
    q(pos) = sg * (m + 1);
end
end

function c = golomb(v)
b = dec2bin(v + 1);
c = [repmat('0', 1, numel(b) - 1), b];
end

function [v, p] = leer_golomb(s, p)
z = 0;
while s(p) == '0', z = z + 1; p = p + 1; end
v = bin2dec(s(p:p+z)) - 1; p = p + z + 1;
end
