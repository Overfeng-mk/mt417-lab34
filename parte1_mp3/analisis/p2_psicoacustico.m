% Problema 2: modelo psicoacustico II
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
fs = 44100;
cfg = mp3_config(fs);
p = cfg.psy;
z = @(f) 13*atan(0.00076*f) + 3.5*atan((f/7500).^2);
Tq = @(f) 3.64*(f/1000).^-0.8 - 6.5*exp(-0.6*(f/1000 - 3.3).^2) + 1e-3*(f/1000).^4;

%% (a) Tasa de bandas criticas y umbral absoluto
f = logspace(log10(20), log10(20000), 1000);
fig = figure('Name', 'P2a');
subplot(2,1,1);
semilogx(f, z(f), 'LineWidth', 1); grid on;
title('Tasa de bandas criticas z(f)'); xlabel('Frecuencia (Hz)'); ylabel('z (Bark)');
subplot(2,1,2);
semilogx(f, Tq(f), 'LineWidth', 1); grid on; ylim([-10 100]);
title('Umbral absoluto de audicion T_q(f)'); xlabel('Frecuencia (Hz)'); ylabel('T_q (dB SPL)');
guardar_fig(fig, 'figP2_bark_umbral');
anchoParticion = mean(diff(p.bval_l));
fprintf('Ancho medio de las particiones largas: %.3f Bark; 32 subbandas uniformes de %.0f Hz\n', ...
    anchoParticion, fs/64);

%% (b) Impredictibilidad: tono estacionario contra ruido
rng(2);
t = (0:fs-1)'/fs;
lineaTono = round(1000/(fs/1024));
senales = {0.5*sin(2*pi*1000*t), 0.1*randn(size(t))};
cPrueba = zeros(513, 2);
for k = 1:2
    st = mp3_state_init(cfg);
    for g = 1:40
        [psy, st] = psymodel2(senales{k}((g-1)*576 + (1:576)), st, cfg);
    end
    cPrueba(:,k) = st.psy.pendiente.c;
end
fprintf('c en la linea del tono de 1 kHz: %.4f; c medio del ruido (lineas 0-205): %.3f\n', ...
    cPrueba(lineaTono+1,1), mean(cPrueba(1:206,2)));
fprintf('Lineas 6-205 (FFT cortas): %.0f Hz a %.0f Hz; desde la linea 206 (%.0f Hz) se usa c = 0.4\n', ...
    6*fs/1024, 205*fs/1024, 206*fs/1024);
fig = figure('Name', 'P2b');
lin = 0:512;
plot(lin*fs/1024, cPrueba(:,1), lin*fs/1024, cPrueba(:,2)); grid on;
xline(206*fs/1024, '--', 'c = 0.4 desde aqui');
set(gca, 'XScale', 'log'); xlim([40 fs/2]);
legend('Tono de 1 kHz', 'Ruido blanco', 'Location', 'southeast');
title('Medida de impredictibilidad por linea espectral'); xlabel('Frecuencia (Hz)'); ylabel('c');
guardar_fig(fig, 'figP2_impredictibilidad');

%% (c)-(f) Analisis de las tres senales de prueba
nombres = {'tono.wav', 'musica.wav', 'transitorio.wav'};
titulos = {'Tono', 'Musica densa', 'Transitorios'};
offset = 96 - 20*log10(32768*256);              % 0 dBFS (seno de plena escala) = 96 dB SPL
fl = (0:512)'*fs/1024;
figE = figure('Name', 'P2f espectro y umbral');
figT = figure('Name', 'P2c tonalidad');
figP = figure('Name', 'P2e entropia perceptual');
figS = figure('Name', 'P2d SMR');
resumen = cell(3, 2);
for k = 1:3
    x = leer_wav(nombres{k});
    st = mp3_state_init(cfg);
    nG = floor(numel(x)/576);
    pe = zeros(nG-1, 1); tipo = zeros(nG-1, 1);
    guardado = []; xrG = []; peMax = -1;
    for g = 1:nG
        [S, st] = polyphase_analysis(x((g-1)*576 + (1:576)), st, cfg);
        [psy, st] = psymodel2(x((g-1)*576 + (1:576)), st, cfg);
        [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
        xr = alias_reduction(xr, psy.blockType, cfg);
        if g == 1, continue; end
        pe(g-1) = psy.pe; tipo(g-1) = psy.blockType;
        % granulo elegido: el de mayor PE en transitorios, uno largo a mitad de la senal en los demas
        if (k == 3 && psy.pe > peMax) || (k < 3 && isempty(guardado) && g-1 >= round(nG/2) && psy.blockType == 0)
            guardado = psy; xrG = xr; gElegido = g-1; peMax = psy.pe;
        end
    end

    % (f) espectro, umbral y Tq en el granulo elegido
    umbralLinea = zeros(513, 1);
    for j = 1:513
        if p.part_l(j) > 0
            umbralLinea(j) = guardado.thr(p.part_l(j)) / p.lineas_l(p.part_l(j));
        end
    end
    figure(figE); subplot(3,1,k);
    semilogx(fl(2:end), 10*log10(guardado.energia(2:end)) + offset, ...
             fl(2:end), 10*log10(umbralLinea(2:end) + eps) + offset, ...
             fl(2:end), Tq(fl(2:end)), '--', 'LineWidth', 0.8);
    grid on; xlim([20 fs/2]); ylim([-20 120]);
    legend('Espectro', 'Umbral de enmascaramiento', 'T_q', 'Location', 'southwest');
    title(sprintf('%s, granulo %d', titulos{k}, gElegido));
    xlabel('Frecuencia (Hz)'); ylabel('Nivel (dB SPL)');

    % (c) indice de tonalidad por particion
    figure(figT); subplot(3,1,k);
    stem(0:numel(guardado.tb)-1, guardado.tb, 'filled', 'MarkerSize', 3); grid on; ylim([0 1.05]);
    title(sprintf('Indice de tonalidad t_b, %s', titulos{k}));
    xlabel('Particion b'); ylabel('t_b');

    % (d) SMR y distorsion admisible por banda
    figure(figS); subplot(3,1,k);
    if guardado.blockType == 2
        smr = -10*log10(guardado.ratio_s + eps);
        stem(0:11, smr, 'filled', 'MarkerSize', 3);
        legend('Ventana 1', 'Ventana 2', 'Ventana 3');
        xlabel('Banda de factores de escala (bloques cortos)');
    else
        smr = -10*log10(guardado.ratio_l + eps);
        stem(0:20, smr, 'filled', 'MarkerSize', 3);
        xlabel('Banda de factores de escala');
    end
    grid on; ylabel('SMR (dB)');
    title(sprintf('Relacion senal a mascara, %s (granulo %d)', titulos{k}, gElegido));
    xmin = calc_xmin(xrG, guardado, cfg);
    resumen{k,1} = titulos{k};
    resumen{k,2} = xmin(:,1);

    % (e) entropia perceptual y tipo de bloque
    figure(figP); subplot(3,1,k);
    tg = (1:numel(pe))*576/fs;
    yyaxis left; plot(tg, pe); ylabel('PE');
    yline(p.pe_umbral, ':', 'PE = 1800');
    yyaxis right; stairs(tg, tipo); ylabel('Tipo de bloque'); ylim([-0.5 3.5]);
    yticks(0:3); yticklabels({'larga', 'inicio', 'corta', 'parada'});
    grid on; title(sprintf('Entropia perceptual y tipo de bloque, %s', titulos{k}));
    xlabel('Tiempo (s)');
    fprintf('%s: PE mediana %.0f, maxima %.0f; bloques largos %d, inicio %d, cortos %d, parada %d\n', ...
        titulos{k}, median(pe) + 0, max(pe), sum(tipo==0), sum(tipo==1), sum(tipo==2), sum(tipo==3));
end
guardar_fig(figE, 'figP2_espectro_umbral');
guardar_fig(figT, 'figP2_tonalidad');
guardar_fig(figS, 'figP2_smr');
guardar_fig(figP, 'figP2_entropia');

fig = figure('Name', 'P2d xmin');
hold on;
desp = [-0.2 0 0.2];                                             % desplazamiento para que no se tapen los stem
todos = cell2mat(resumen(:,2)); base = min(todos(todos > 0)) / 10;
for k = 1:3
    stem((0:numel(resumen{k,2})-1) + desp(k), max(resumen{k,2}, base), 'filled', 'MarkerSize', 3, 'BaseValue', base);
end
hold off; grid on; set(gca, 'YScale', 'log'); ylim([base, 10*max(todos)]); xlim([-1 max(cellfun(@numel, resumen(:,2)))]);
legend(resumen{:,1}); title('Distorsion admisible x_{min} por banda (granulo elegido, primera ventana)');
xlabel('Banda de factores de escala'); ylabel('x_{min} (energia por coeficiente)');
guardar_fig(fig, 'figP2_xmin');

guardar_resultados('P2', { ...
    'Ancho medio de particion larga (Bark)', anchoParticion; ...
    'c en el tono de 1 kHz', cPrueba(lineaTono+1,1); ...
    'c medio del ruido blanco, lineas 0-205', mean(cPrueba(1:206,2)); ...
    'Lineas evaluadas con FFT corta', '6-205'; ...
    'Frecuencia desde la que c = 0.4 (Hz)', 206*fs/1024});
