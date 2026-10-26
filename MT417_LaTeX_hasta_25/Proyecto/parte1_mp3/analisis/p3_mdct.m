% Problema 3: MDCT, conmutacion de ventanas y reduccion de alias
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
fs = 44100;
cfg = mp3_config(fs);
w = cfg.win;
nombresV = {'larga (0)', 'inicio (1)', 'corta (2)', 'parada (3)'};

%% (a) TDAC: alias temporal de un bloque y su cancelacion con el bloque vecino
N = 18;
rng(3);
x = randn(3*N, 1);                               % tres mitades de bloque
z1 = x(1:2*N); z2 = x(N+1:3*N);                  % dos bloques largos solapados
X1 = cfg.cos_l * (w(:,1) .* z1) / 9;
X2 = cfg.cos_l * (w(:,1) .* z2) / 9;
y1 = w(:,1) .* (cfg.cos_l.' * X1);
y2 = w(:,1) .* (cfg.cos_l.' * X2);
alias1 = y1(N+1:2*N) - w(N+1:2*N,1).^2 .* z1(N+1:2*N);   % termino de alias del bloque 1
alias2 = y2(1:N) - w(1:N,1).^2 .* z2(1:N);               % termino de alias del bloque 2
suma = y1(N+1:2*N) + y2(1:N);
errTDAC = max(abs(suma - x(N+1:2*N)));
fprintf('TDAC: error maximo tras solapamiento y suma = %.2e\n', errTDAC);
fig = figure('Name', 'P3a TDAC');
n = (0:N-1)';
subplot(2,1,1);
stem(n, alias1, 'filled', 'MarkerSize', 3); hold on; stem(n, alias2, 'MarkerSize', 3); hold off; grid on;
legend('Alias del bloque 1 (segunda mitad)', 'Alias del bloque 2 (primera mitad)');
title('Terminos de alias temporal en la zona de solapamiento'); xlabel('n'); ylabel('Amplitud');
subplot(2,1,2);
stem(n, x(N+1:2*N), 'filled', 'MarkerSize', 3); hold on; stem(n, suma, 'MarkerSize', 5); hold off; grid on;
legend('Entrada', 'Solapamiento y suma');
title(sprintf('Reconstruccion tras el solapamiento y suma (error maximo %.1e)', errTDAC));
xlabel('n'); ylabel('Amplitud');
guardar_fig(fig, 'figP3_tdac');

%% (b) Las cuatro ventanas y la condicion (8) en cada frontera legal
fig = figure('Name', 'P3b ventanas');
for k = 1:4
    subplot(2,2,k);
    stem(0:35, w(:,k), 'filled', 'MarkerSize', 3); grid on; ylim([0 1.1]);
    title(['Ventana ' nombresV{k}]); xlabel('n'); ylabel('w[n]');
end
guardar_fig(fig, 'figP3_ventanas');

% Ventana equivalente del bloque corto vista desde sus fronteras con bloques largos
cortaEq = [zeros(6,1); w(1:6,3); ones(6,1); ones(6,1); w(7:12,3); zeros(6,1)];
equivalentes = {w(:,1), w(:,2), cortaEq, w(:,4)};
pares = [0 0; 0 1; 1 2; 2 2; 2 3; 3 0; 3 1];     % fronteras legalmente consecutivas
nn = (0:N-1)';
fprintf('Verificacion de la condicion (8):\n');
condiciones = zeros(size(pares,1), 2);
for k = 1:size(pares, 1)
    wa = equivalentes{pares(k,1)+1}; wb = equivalentes{pares(k,2)+1};
    e1 = max(abs(wa(N+nn+1).^2 + wb(nn+1).^2 - 1));
    e2 = max(abs(wa(N+nn+1).*wa(2*N-nn) - wb(nn+1).*wb(N-nn)));
    condiciones(k,:) = [e1 e2];
    fprintf('  %-11s -> %-11s : error1 = %.1e, error2 = %.1e\n', nombresV{pares(k,1)+1}, nombresV{pares(k,2)+1}, e1, e2);
end
e1 = max(abs(w(N+nn+1,1).^2 + cortaEq(nn+1).^2 - 1));
fprintf('  Sin ventana de inicio (larga -> corta): error1 = %.2f, por eso se necesita la de inicio\n', e1);

%% (c) Inversion de signo en las subbandas impares
f0 = 1.25*fs/64;                                 % tono dentro de la subbanda 1 (impar)
t = (0:10*576-1)'/fs;
x = 0.5*sin(2*pi*f0*t);
res = zeros(18, 2);
for caso = 1:2
    st = mp3_state_init(cfg);
    for g = 1:10
        [S, st] = polyphase_analysis(x((g-1)*576 + (1:576)), st, cfg);
        if caso == 2, S(2:2:18, 2:2:32) = -S(2:2:18, 2:2:32); end   % anula la inversion interna
        [xr, st] = hybrid_mdct(S, 0, st, cfg);
    end
    res(:,caso) = xr(19:36);
end
[~, kc] = max(abs(res(:,1))); [~, ks] = max(abs(res(:,2)));
fprintf('Tono de %.0f Hz en la subbanda 1: pico en la linea %d con inversion y %d sin inversion (esperada %d)\n', ...
    f0, kc-1, ks-1, round((f0 - fs/64)/(fs/1152) - 0.5));
fig = figure('Name', 'P3c inversion');
stem(0:17, 20*log10(abs(res) + 1e-9), 'filled', 'MarkerSize', 3, 'BaseValue', -100); grid on;
legend('Con inversion de signo', 'Sin inversion de signo');
title(sprintf('Coeficientes MDCT de la subbanda 1 para un tono de %.0f Hz', f0));
xlabel('Linea dentro de la subbanda'); ylabel('|X| (dB)');
guardar_fig(fig, 'figP3_inversion');

%% (d) Respuesta de la cascada para un tono que barre la frontera entre las subbandas 3 y 4
fb = 4*fs/64;                                    % frontera entre las subbandas 3 y 4
fgrid = fb + (-150:2:150);
lineas = [71 72];                                % ultima linea de la subbanda 3 y primera de la 4 (base 0)
resp = zeros(numel(fgrid), 2, 2);
for i = 1:numel(fgrid)
    x = 0.5*sin(2*pi*fgrid(i)*(0:8*576-1)'/fs);
    st = mp3_state_init(cfg);
    for g = 1:8
        [S, st] = polyphase_analysis(x((g-1)*576 + (1:576)), st, cfg);
        [xr, st] = hybrid_mdct(S, 0, st, cfg);
        if g >= 4                                % energia promedio de varios granulos (quita la dependencia de fase)
            xa = alias_reduction(xr, 0, cfg);
            resp(i,:,1) = resp(i,:,1) + (xr(lineas+1).^2).';
            resp(i,:,2) = resp(i,:,2) + (xa(lineas+1).^2).';
        end
    end
end
respdB = 10*log10(resp ./ max(resp(:)) + 1e-12);
fig = figure('Name', 'P3d mariposas');
for k = 1:2
    subplot(2,1,k);
    plot(fgrid - fb, respdB(:,k,1), fgrid - fb, respdB(:,k,2)); grid on; ylim([-60 3]);
    xline(0, '--', 'frontera');
    legend('Sin mariposas', 'Con mariposas', 'Location', 'southwest');
    title(sprintf('Respuesta de la linea MDCT %d (banco + MDCT + reduccion de alias)', lineas(k)));
    xlabel(sprintf('Frecuencia del tono respecto de la frontera de %.0f Hz (Hz)', fb)); ylabel('Energia (dB)');
end
guardar_fig(fig, 'figP3_mariposas');
% alias: respuesta de la linea 71 (subbanda 3) con el tono 40 Hz dentro de la subbanda 4
[~, i40] = min(abs(fgrid - (fb + 40)));
aliasSin = respdB(i40,1,1); aliasCon = respdB(i40,1,2);
fprintf('Linea 71 con el tono 40 Hz dentro de la subbanda 4: %.1f dB sin mariposas, %.1f dB con mariposas\n', aliasSin, aliasCon);

% Las mariposas son rotaciones ortogonales y la reconstruccion es su transpuesta
errOrt = max(abs(cfg.cs.^2 + cfg.ca.^2 - 1));
xr0 = randn(576,1);
errInv = max(abs(alias_reconstruction(alias_reduction(xr0, 0, cfg), 0, cfg) - xr0));
fprintf('cs^2 + ca^2 - 1 = %.1e; reconstruccion de alias(reduccion(x)) - x = %.1e\n', errOrt, errInv);

%% (e) Resolucion en tiempo y frecuencia
df_l = fs/2/576;  dt_l = 576/fs*1000;
df_s = fs/2/192;  dt_s = 192/fs*1000;
fprintf('Bloque largo: %.1f Hz por linea, avance %.2f ms (ventana %.1f ms)\n', df_l, dt_l, 1152/fs*1000);
fprintf('Bloque corto: %.1f Hz por linea, avance %.2f ms (ventana %.1f ms)\n', df_s, dt_s, 384/fs*1000);
anchoPart = cfg.psy.lineas_l * fs/1024;
fprintf('Particiones largas del modelo: de %.0f Hz a %.0f Hz de ancho\n', min(anchoPart), max(anchoPart));

%% Verificacion: cadena completa sin cuantificar (con conmutacion de ventanas)
[x, fs] = leer_wav('transitorio.wav');
st = mp3_state_init(cfg);
nG = floor(numel(x)/576);
y = zeros(nG*576, 1); tipos = zeros(nG, 1);
for g = 1:nG
    idx = (g-1)*576 + (1:576);
    [S, st] = polyphase_analysis(x(idx), st, cfg);
    [psy, st] = psymodel2(x(idx), st, cfg);
    [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
    xr = alias_reduction(xr, psy.blockType, cfg);
    xr = alias_reconstruction(xr, psy.blockType, cfg);      % lado del decodificador
    [Sr, st] = imdct_hibrida(xr, psy.blockType, st, cfg);
    [y(idx), st] = polyphase_synthesis(Sr, st, cfg);
    tipos(g) = psy.blockType;
end
x = x(1:nG*576);
L = 2^nextpow2(2*numel(x));
r = real(ifft(fft(y, L) .* conj(fft(x, L))));
[~, iMax] = max(r(1:4001));
retCadena = iMax - 1;
e = y(retCadena+1:end) - x(1:end-retCadena);
snrCadena = 10*log10(sum(x(1:end-retCadena).^2) / sum(e.^2));
fprintf('Cadena completa: retardo %d muestras, SNR %.1f dB, %d granulos cortos\n', retCadena, snrCadena, sum(tipos == 2));

%% (f) Pre-eco con bloques largos forzados contra conmutacion adaptativa
% Requiere la cuantificacion del Problema 4: se completa cuando exista mp3_encode.
% p3f_preeco;

guardar_resultados('P3', { ...
    'Error TDAC tras solapamiento y suma', errTDAC; ...
    'Error maximo condicion (8), termino 1', max(condiciones(:,1)); ...
    'Error maximo condicion (8), termino 2', max(condiciones(:,2)); ...
    'Linea del tono con inversion', kc-1; ...
    'Linea del tono sin inversion', ks-1; ...
    'Alias en subbanda vecina sin mariposas (dB)', aliasSin; ...
    'Alias en subbanda vecina con mariposas (dB)', aliasCon; ...
    'Ortogonalidad cs^2+ca^2-1', errOrt; ...
    'Resolucion bloque largo (Hz)', df_l; ...
    'Avance bloque largo (ms)', dt_l; ...
    'Resolucion bloque corto (Hz)', df_s; ...
    'Avance bloque corto (ms)', dt_s; ...
    'Retardo de la cadena completa (muestras)', retCadena; ...
    'SNR de la cadena completa sin cuantificar (dB)', snrCadena});
