% Problema 4: cuantificacion no uniforme, lazos de control y codificacion de Huffman
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
r = rutas();
fs = 44100;
cfg = mp3_config(fs, 128);

%% (a) Potencia 3/4 y desplazamiento -0.0946 con una distribucion laplaciana
% 0.4054 = 1 - 0.5^0.75: la decision entre 0 y 1 cae en |xr| = 0.5, el punto medio lineal.
% Se barre el umbral para |xr| laplaciana de varias escalas (en pasos de cuantificacion).
rng(4);
N = 4e5;
escalas = [0.5 1 2 5 20];
desplaz = 0.20:0.01:0.60;
mse = zeros(numel(escalas), numel(desplaz));
for e = 1:numel(escalas)
    xa = -log(rand(N,1)) * escalas(e);
    for k = 1:numel(desplaz)
        is = floor(xa.^0.75 + desplaz(k));
        mse(e,k) = mean((xa - is.^(4/3)).^2);
    end
end
[mseMin, kOpt] = min(mse, [], 2);
umbralOpt = desplaz(kOpt);
pRed = mse(:, abs(desplaz - 0.5) < 1e-9) ./ mseMin;      % redondeo comun
pNorma = interp1(desplaz, mse.', 0.4054).' ./ mseMin;    % desplazamiento de la norma
fprintf('Escala | umbral optimo | MSE redondeo / MSE min | MSE norma / MSE min\n');
for e = 1:numel(escalas)
    fprintf('%6.1f | %.2f | %.3f | %.3f\n', escalas(e), umbralOpt(e), pRed(e), pNorma(e));
end
mseNint = pRed(1); mseNorma = pNorma(1);

% Error relativo en funcion de la amplitud: potencia 3/4 contra cuantificador uniforme con
% el mismo numero de niveles en el rango
a = linspace(0.5, 300, 4000)';
qNo = floor(a.^0.75 + 0.4054).^(4/3);
pasoUni = max(a)/max(floor(max(a)^0.75 + 0.4054));
qUni = round(a/pasoUni)*pasoUni;
fig = figure('Name', 'P4a');
subplot(2,1,1);
plot(desplaz, (mse ./ mseMin).', 'LineWidth', 1); grid on; ylim([1 1.3]);
xline(0.4054, '--', '0.5 - 0.0946'); xline(0.5, ':', 'redondeo');
legend(compose('escala %.1f', escalas), 'Location', 'north');
title('MSE reconstruido (normalizado al minimo), |xr| laplaciana');
xlabel('Constante sumada antes del floor'); ylabel('MSE / MSE_{min}');
subplot(2,1,2);
plot(a, abs(a - qNo)./a*100, a, abs(a - qUni)./a*100); grid on; ylim([0 60]);
legend('No uniforme |x|^{3/4}', 'Uniforme, mismos niveles');
title('Error relativo de cuantificacion segun la amplitud');
xlabel('Amplitud |xr| (en pasos)'); ylabel('Error relativo (%)');
guardar_fig(fig, 'figP4_cuantificador');

%% Codificacion de las tres senales a 128 kbit/s (base para los incisos siguientes)
nombres = {'tono', 'musica', 'transitorio'};
infos = struct();
for k = 1:3
    infos.(nombres{k}) = mp3_encode(fullfile(r.senales, [nombres{k} '.wav']), ...
        fullfile(r.resultados, [nombres{k} '_128.mp3']), 128);
end
info = infos.musica;

%% (b) Busqueda binaria contra lineal de global_gain
[x, ~] = leer_wav('musica.wav');
st = mp3_state_init(cfg);
itB = []; itL = []; igual = [];
for g = 1:60
    seg = x((g-1)*576 + (1:576));
    [S, st] = polyphase_analysis(seg, st, cfg);
    [psy, st] = psymodel2(seg, st, cfg);
    [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
    xr = alias_reduction(xr, psy.blockType, cfg);
    if g < 20 || mod(g, 4) ~= 0 || psy.blockType == 2, continue; end
    amp = zeros(576, 1);
    qB = inner_loop(abs(xr), amp, 0, 1600, cfg, 'binaria');
    qL = inner_loop(abs(xr), amp, 0, 1600, cfg, 'lineal');
    % los bits casi siempre bajan al subir gg; si no, la binaria puede quedar 1 paso arriba
    igual(end+1) = qB.gg - qL.gg; %#ok<SAGROW>
    itB(end+1) = qB.iter; itL(end+1) = qL.iter; %#ok<SAGROW>
end
fprintf('Iteraciones del lazo interno: binaria %.1f, lineal %.1f (promedio de %d granulos)\n', ...
    mean(itB), mean(itL), numel(itB));
fprintf('Mismo global_gain en %d de %d granulos (diferencia maxima %d)\n', ...
    sum(igual == 0), numel(igual), max(abs(igual)));
writetable(table((1:numel(itB))', itB', itL', igual', 'VariableNames', ...
    {'caso', 'iteraciones_binaria', 'iteraciones_lineal', 'gg_binaria_menos_lineal'}), ...
    fullfile(r.resultados, 'P4b_busquedas.csv'));

%% (c) Lazo externo: NMR por banda antes y despues, y motivos de parada
G = info.granulo;
% granulo largo con bandas que superaban xmin antes del lazo
st = mp3_state_init(cfg); elegido = [];
for g = 1:200
    seg = x((g-1)*576 + (1:576));
    [S, st] = polyphase_analysis(seg, st, cfg);
    [psy, st] = psymodel2(seg, st, cfg);
    [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
    xr = alias_reduction(xr, psy.blockType, cfg);
    if g > 100 && psy.blockType == 0
        gi = outer_loop(xr, calc_xmin(xr, psy, cfg), 0, 1584, cfg);
        if isempty(elegido) || gi.nover0 > elegido.nover0, elegido = gi; end
        if gi.nover0 >= 6, break; end
    end
end
nmr0 = 10*log10(elegido.d0 ./ max(elegido.xmin, 1e-30));
nmr1 = 10*log10(elegido.d ./ max(elegido.xmin, 1e-30));
fig = figure('Name', 'P4c NMR');
stem(0:20, nmr0, 'filled', 'MarkerSize', 3, 'BaseValue', min([nmr0; nmr1]) - 5); hold on;
stem(0:20, nmr1, 'MarkerSize', 4, 'BaseValue', min([nmr0; nmr1]) - 5); hold off; grid on;
yline(0, '--', 'NMR = 0 dB');
legend('Antes del lazo externo (sin factores de escala)', 'Despues del lazo externo', 'Location', 'best');
title(sprintf('Relacion ruido a mascara por banda (bandas sobre la mascara: %d antes, %d despues)', ...
    elegido.nover0, elegido.nover));
xlabel('Banda de factores de escala'); ylabel('NMR (dB)');
guardar_fig(fig, 'figP4_nmr');
motivos = categorical({G.motivo});
[catM, ~, iM] = unique(motivos); cuentaM = accumarray(iM(:), 1)';
fprintf('Motivos de parada del lazo externo (musica, 128 kbit/s, %d granulos):\n', numel(motivos));
for k = 1:numel(catM), fprintf('  %-40s %d\n', char(catM(k)), cuentaM(k)); end
textoM = strjoin(arrayfun(@(k) sprintf('%s: %d', char(catM(k)), cuentaM(k)), 1:numel(catM), 'UniformOutput', false), '; ');

%% (d) Regiones de Huffman de un granulo y redundancia de las tablas
g = find([G.bt] == 0 & [G.big] > 100, 1);
v = abs(G(g).ix);
rg = regiones_huffman(v, 0, cfg);
fig = figure('Name', 'P4d regiones');
stem(0:575, v, 'filled', 'MarkerSize', 2); grid on; hold on;
lim = [rg.a1 rg.a2 2*rg.big rg.count1_fin];
nom = {'fin region 0', 'fin region 1', 'fin big\_values', 'fin count1'};
for k = 1:4, xline(lim(k) - 0.5, '--', nom{k}); end
hold off; xlim([0 min(576, rg.count1_fin + 40)]);
title(sprintf('Espectro cuantificado de un granulo: tablas %d / %d / %d, count1 tabla %s', ...
    G(g).tablas, char('A' + G(g).count1table)));
xlabel('Linea espectral'); ylabel('|is|');
guardar_fig(fig, 'figP4_regiones');

% Longitud media contra entropia empirica de los simbolos codificados con cada tabla
cuenta = containers.Map('KeyType', 'double', 'ValueType', 'any');
for g = 1:numel(G)
    v = abs(G(g).ix); bt = G(g).bt;
    rg = regiones_huffman(v, bt, cfg);
    if bt == 0, lims = [0 rg.a1; rg.a1 rg.a2; rg.a2 2*rg.big]; else, lims = [0 rg.a1; rg.a1 2*rg.big]; end
    for k = 1:size(lims, 1)
        t = G(g).tablas(k);
        if t == 0 || lims(k,1) >= lims(k,2), continue; end
        seg = v(lims(k,1)+1 : lims(k,2));
        simb = min(seg(1:2:end), 15)*16 + min(seg(2:2:end), 15);
        if isKey(cuenta, t), cuenta(t) = [cuenta(t); simb]; else, cuenta(t) = simb; end
    end
    if rg.count1_fin > 2*rg.big
        q = reshape(v(2*rg.big+1 : rg.count1_fin), 4, []).';
        simb = q*[8; 4; 2; 1]; t = 32 + G(g).count1table;
        if isKey(cuenta, t), cuenta(t) = [cuenta(t); simb]; else, cuenta(t) = simb; end
    end
end
tablasUsadas = cell2mat(keys(cuenta));
fila = zeros(numel(tablasUsadas), 5);
for k = 1:numel(tablasUsadas)
    t = tablasUsadas(k); simb = cuenta(t); h = cfg.H(t+1);
    p = accumarray(simb + 1, 1) / numel(simb); p = p(p > 0);
    Hemp = -sum(p .* log2(p));
    if t >= 32, Lmed = mean(h.len(simb + 1)); else, Lmed = mean(h.len(sub2ind([16 16], floor(simb/16)+1, mod(simb,16)+1))); end
    fila(k,:) = [t numel(simb) Lmed Hemp Lmed - Hemp];
end
redundancia = array2table(fila, 'VariableNames', {'tabla', 'simbolos', 'L_media_bits', 'H_empirica_bits', 'redundancia_bits'});
disp(redundancia);
writetable(redundancia, fullfile(r.resultados, 'P4_redundancia_huffman.csv'));

%% (e) Ahorro de scfsi
bitsTotales = sum([G.part23]);
ahorroScfsi = sum([info.trama.ahorro_scfsi]);
usoScfsi = mean(any(reshape([info.trama.scfsi], 4, []).', 2));
fprintf('scfsi: ahorra %d bits de %d (%.2f %%); se usa en el %.0f %% de las tramas\n', ...
    ahorroScfsi, bitsTotales, 100*ahorroScfsi/bitsTotales, 100*usoScfsi);

%% (f) Ocupacion de la reserva de bits junto con la PE (transitorios)
it = infos.transitorio;
pe = reshape([it.granulo.pe], 2, []);
bt = reshape([it.granulo.bt], 2, []);
tr = (1:numel(it.trama)) * 1152/fs;
fig = figure('Name', 'P4f reserva');
subplot(2,1,1);
plot(tr, [it.trama.resv_fin], 'LineWidth', 1); grid on;
yline(4088, ':', 'maximo (511 bytes)');
title('Ocupacion de la reserva de bits al final de cada trama (transitorios, 128 kbit/s)');
xlabel('Tiempo (s)'); ylabel('Reserva (bits)');
subplot(2,1,2);
plot(tr, max(pe), 'LineWidth', 1); hold on;
plot(tr(any(bt == 2)), max(pe(:, any(bt == 2))), 'v', 'MarkerSize', 5); hold off; grid on;
yline(1800, ':', 'PE = 1800');
legend('PE maxima de la trama', 'Trama con bloques cortos', 'Location', 'best');
title('Entropia perceptual por trama y tramas con bloques cortos (mismos transitorios)');
xlabel('Tiempo (s)'); ylabel('PE');
guardar_fig(fig, 'figP4_reserva');
bitsTr = reshape([it.granulo.part23], 2, []);
fprintf('Bits por granulo (transitorios): %.0f en granulos cortos, %.0f en largos; media disponible %.0f\n', ...
    mean(bitsTr(bt == 2)), mean(bitsTr(bt == 0)), mean([it.granulo.max_bits]));

guardar_resultados('P4', { ...
    'Escalas laplacianas (pasos)', escalas; ...
    'Constante optima por escala', umbralOpt; ...
    'MSE redondeo / minimo, escala 0.5', mseNint; ...
    'MSE norma (0.4054) / minimo, escala 0.5', mseNorma; ...
    'Iteraciones lazo interno, binaria', mean(itB); ...
    'Iteraciones lazo interno, lineal', mean(itL); ...
    'Granulos con el mismo global_gain (binaria = lineal) y diferencia maxima', [sum(igual == 0) numel(igual) max(abs(igual))]; ...
    'Motivos de parada del lazo externo (musica, 128 kbit/s)', textoM; ...
    'Bandas sobre xmin antes/despues (granulo de ejemplo)', [elegido.nover0 elegido.nover]; ...
    'Ahorro de scfsi (bits)', ahorroScfsi; ...
    'Ahorro de scfsi (% de los bits)', 100*ahorroScfsi/bitsTotales; ...
    'Bits medios en granulos cortos (transitorios)', mean(bitsTr(bt == 2)); ...
    'Bits medios en granulos largos (transitorios)', mean(bitsTr(bt == 0))});
