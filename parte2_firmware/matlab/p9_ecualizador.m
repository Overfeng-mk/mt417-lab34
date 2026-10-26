% Problema 9: ecualizador parametrico de tres bandas (low-shelf 200 Hz, peaking 1 kHz, high-shelf 8 kHz)
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();
f0 = [200 1000 8000]; Q = 0.7071; tipos = {'lowshelf', 'peaking', 'highshelf'};
nombres = {'graves', 'medios', 'agudos'};

%% (a) La cascada suma en dB, pero la ganancia en cada f0 no es la configurada
fs = 32000;
f = logspace(log10(20), log10(fs/2*0.999), 3000);
g = [12 12 12];
Hdb = zeros(3, numel(f)); Htot = ones(1, numel(f));
for k = 1:3
    [b, a] = rbj_biquad(tipos{k}, f0(k), Q, g(k), fs);
    h = reshape(freqz(b, a, f, fs), 1, []);
    Hdb(k,:) = 20*log10(abs(h)); Htot = Htot .* h;
end
errSuma = max(abs(20*log10(abs(Htot)) - sum(Hdb, 1)));
fprintf('|H| total en dB menos la suma de las tres secciones: %.1e dB (exacto salvo redondeo)\n', errSuma);

% Contribucion de cada seccion (fila, a +12 dB sola) en cada f0 (columna)
aporte = zeros(3);
for k = 1:3
    [b, a] = rbj_biquad(tipos{k}, f0(k), Q, 12, fs);
    aporte(k,:) = reshape(20*log10(abs(freqz(b, a, f0, fs))), 1, []);
end
total = sum(aporte, 1);
T = array2table([aporte; total], 'VariableNames', cellstr(compose('en_%d_Hz', f0)), ...
    'RowNames', {'low-shelf +12', 'peaking +12', 'high-shelf +12', 'total (las tres en +12)'});
disp('Ganancia (dB) de cada seccion en las frecuencias centrales, fs = 32 kHz:'); disp(T);
writetable(T, fullfile(r.resultados, 'P9a_interaccion.csv'), 'WriteRowNames', true);
fig = figure('Name', 'P9a cascada');
semilogx(f, Hdb, '--', f, sum(Hdb, 1), 'k', 'LineWidth', 1); grid on; xlim([20 fs/2]);
for k = 1:3, xline(f0(k), ':'); end
yline(12, ':', '+12 dB');
legend('Low-shelf 200 Hz', 'Peaking 1 kHz', 'High-shelf 8 kHz', 'Cascada', 'Location', 'northwest');
title('Las tres bandas en +12 dB: la respuesta en dB es la suma de las secciones (f_s = 32 kHz)');
xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
guardar_fig(fig, 'figP9_cascada');

% Shelving: Q = 0.707 equivale a la pendiente S = 1 del cookbook
% alfa(S) = sin(w0)/2 sqrt((A + 1/A)(1/S - 1) + 2) = sin(w0)/2 sqrt(2) = sin(w0)/(2 Q) con Q = 1/sqrt(2)
w0 = 2*pi*200/fs; A = 10^(12/40);
alfaS = sin(w0)/2*sqrt((A + 1/A)*(1/1 - 1) + 2);
alfaQ = sin(w0)/(2*Q);
fprintf('Shelf: alfa con S = 1: %.8f; alfa con Q = 0.7071: %.8f\n', alfaS, alfaQ);

%% (b) Coeficientes segun fs y degeneracion del high-shelf en Nyquist
fsLista = [16000 32000 44100];
fig = figure('Name', 'P9b fs');
for k = 1:numel(fsLista)
    fk = fsLista(k);
    [b, a] = rbj_biquad('highshelf', 8000, Q, 12, fk);
    ff = logspace(log10(20), log10(fk/2*0.999), 2000);
    semilogx(ff, 20*log10(abs(freqz(b, a, ff, fk))), 'LineWidth', 1); hold on;
end
% coeficientes de 44.1 kHz usados por error a 32 kHz: la curva se corre por 32/44.1
[b, a] = rbj_biquad('highshelf', 8000, Q, 12, 44100);
ff = logspace(log10(20), log10(16000*0.999), 2000);
semilogx(ff, 20*log10(abs(freqz(b, a, ff, 32000))), ':', 'LineWidth', 1); hold off; grid on;
legend('f_s = 16 kHz (8 kHz = Nyquist)', 'f_s = 32 kHz', 'f_s = 44.1 kHz', ...
    'Coeficientes de 44.1 kHz usados a 32 kHz', 'Location', 'northwest');
title('High-shelf de 8 kHz, +12 dB: hay que recalcular los coeficientes con f_s');
xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
guardar_fig(fig, 'figP9_fs');
[b16, a16] = rbj_biquad('highshelf', 8000, Q, 12, 16000);
fprintf('High-shelf 8 kHz a fs = 16 kHz: alfa = %.1e, b = [%s], a = [%s]\n', sin(pi)/(2*Q), ...
    sprintf('%.4f ', b16), sprintf('%.4f ', a16));
fprintf('  polos en %s: doble polo en z = -1, cancelado con los ceros, y H(z) = %.4f constante\n', ...
    mat2str(roots(a16).', 4), max(abs(freqz(b16, a16, [100 1000 4000 7900], 16000))));

%% (c) Margen: preatenuacion igual al maximo de la respuesta, y limitador de seguridad
[x, fsx] = audioread(fullfile(r.senales, 'musica.wav')); x = x(:,1) / max(abs(x(:,1)));   % a 0 dBFS
casos = [12 0 0; 0 0 12; 12 12 12];
recorte = zeros(size(casos, 1), 2); preDb = zeros(size(casos, 1), 1);
for c = 1:size(casos, 1)
    C = eq_coef(casos(c,:), fsx);
    y = x;
    for k = 1:3, y = filter(C{k}{1}, C{k}{2}, y); end
    ff = logspace(log10(20), log10(0.49*fsx), 64);            % las mismas 64 frecuencias del firmware
    H = ones(size(ff));
    for k = 1:3, H = H .* reshape(freqz(C{k}{1}, C{k}{2}, ff, fsx), 1, []); end
    preDb(c) = -max(0, max(20*log10(abs(H))));
    recorte(c,:) = [mean(abs(y) > 1), mean(abs(y * 10^(preDb(c)/20)) > 1)] * 100;
end
Tc = table(casos, preDb, recorte(:,1), recorte(:,2), 'VariableNames', ...
    {'ganancias_dB', 'preatenuacion_dB', 'recorte_sin_margen_pct', 'recorte_con_margen_pct'});
disp('Musica a 0 dBFS por el ecualizador:'); disp(Tc);

%% (d) Respuesta estimada con ruido blanco, H = Sxy/Sxx, contra la teorica
% Se simula la implementacion del firmware: DF-II (dsps_biquad_f32) en precision simple.
% Si existen las mediciones del ESP32 (herramientas/esp32_prueba.m) se superponen.
config = struct('nombre', {'Refuerzo de graves', 'Recorte de medios', 'Realce de agudos'}, ...
    'g', {[12 0 0], [0 -12 0], [0 0 12]}, 'archivo', {'P9d_graves', 'P9d_medios', 'P9d_agudos'});
fs = 32000;
rng(9); xr = single(0.25*(2*rand(2^16, 1) - 1));
fig = figure('Name', 'P9d respuesta', 'Position', [100 100 800 700]);
difP9d = nan(1, numel(config)); preP9d = zeros(1, numel(config));
for c = 1:numel(config)
    C = eq_coef(config(c).g, fs);
    ff = logspace(log10(20), log10(fs/2*0.999), 1000);
    Ht = ones(size(ff)); y = xr;
    for k = 1:3
        Ht = Ht .* reshape(freqz(C{k}{1}, C{k}{2}, ff, fs), 1, []);
        y = biquad_df2_simple(single(C{k}{1}), single(C{k}{2}), y);
    end
    [Hs, fe] = tfestimate(double(xr), double(y), hann(4096), 2048, 4096, fs);
    subplot(3, 1, c);
    semilogx(ff, 20*log10(abs(Ht)), 'k', fe(2:end), 20*log10(abs(Hs(2:end))), '--', 'LineWidth', 1); hold on;
    leyenda = {'Teorica', 'Simulada float32, S_{xy}/S_{xx}'};
    med = fullfile(repo, 'datos', 'mediciones', [config(c).archivo '.mat']);
    if isfile(med)
        m = load(med);
        [Hm, fm] = tfestimate(m.x, m.y, hann(4096), 2048, 4096, m.fs);
        % El comando "prueba eq" pasa por la cadena completa, que preatenua el maximo de |H| (P9c, igual que
        % calcular_eq en dsp_cadena.c: 64 frecuencias logaritmicas de 20 Hz a 0.49 fs). Se suma de vuelta para
        % comparar la forma de la respuesta con la teorica.
        f64 = 20*(0.49*fs/20).^((0:63)/63);
        H64 = ones(size(f64));
        for k = 1:3, H64 = H64 .* reshape(freqz(C{k}{1}, C{k}{2}, f64, fs), 1, []); end
        preP9d(c) = max(0, max(20*log10(abs(H64))));
        HmdB = 20*log10(abs(Hm)) + preP9d(c);
        semilogx(fm(2:end), HmdB(2:end), ':', 'LineWidth', 1.2);
        leyenda{end+1} = sprintf('Medida en el ESP32 (+%.1f dB de preatenuacion)', preP9d(c)); %#ok<SAGROW>
        Htm = 20*log10(abs(reshape(freqz(C{1}{1}, C{1}{2}, fm, fs) .* freqz(C{2}{1}, C{2}{2}, fm, fs) .* ...
            freqz(C{3}{1}, C{3}{2}, fm, fs), [], 1)));
        idx = fm > 50 & fm < 0.4*fs;
        difP9d(c) = max(abs(HmdB(idx) - Htm(idx)));
        fprintf('%s: preatenuacion %.2f dB; diferencia maxima medida - teorica (50 Hz a %.0f Hz): %.3f dB\n', ...
            config(c).nombre, preP9d(c), 0.4*fs, difP9d(c));
    end
    hold off; grid on; xlim([20 fs/2]); ylim([-16 16]);
    legend(leyenda, 'Location', 'best');
    title(sprintf('%s (%+d / %+d / %+d dB), f_s = %d Hz', config(c).nombre, config(c).g, fs));
    xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
end
guardar_fig(fig, 'figP9_respuesta');

guardar_resultados('P9', { ...
    'Error de la suma en dB de la cascada', errSuma; ...
    'Total en 200, 1000 y 8000 Hz con las tres en +12 (dB)', total; ...
    'Low-shelf +12 solo en 200, 1000, 8000 Hz (dB)', aporte(1,:); ...
    'Peaking +12 solo en 200, 1000, 8000 Hz (dB)', aporte(2,:); ...
    'High-shelf +12 solo en 200, 1000, 8000 Hz (dB)', aporte(3,:); ...
    'Preatenuacion para graves+12, agudos+12, todo+12 (dB)', preDb.'; ...
    'Recorte sin margen, mismos casos (%)', recorte(:,1).'; ...
    'P9d ESP32: preatenuacion aplicada por la cadena en graves, medios, agudos (dB)', preP9d; ...
    'P9d ESP32: diferencia maxima medida - teorica, 50 Hz a 0.4 fs (dB)', difP9d});

function C = eq_coef(g, fs)
% Coeficientes de las tres secciones: C{k} = {b, a}
f0 = [200 1000 8000]; tipos = {'lowshelf', 'peaking', 'highshelf'};
C = cell(1, 3);
for k = 1:3
    [b, a] = rbj_biquad(tipos{k}, f0(k), 0.7071, g(k), fs);
    C{k} = {b, a};
end
end

function y = biquad_df2_simple(b, a, x)
% Igual que dsps_biquad_f32_ansi: forma directa II en float32
y = zeros(size(x), 'single'); w1 = single(0); w2 = single(0);
for n = 1:numel(x)
    w = x(n) - a(2)*w1 - a(3)*w2;
    y(n) = b(1)*w + b(2)*w1 + b(3)*w2;
    w2 = w1; w1 = w;
end
end
