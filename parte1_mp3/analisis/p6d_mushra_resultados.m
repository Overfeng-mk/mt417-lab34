% Problema 6(d): resultados de la prueba MUSHRA (media e intervalo de confianza del 95 %)
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'util'));
r = rutas();
archivos = dir(fullfile(fileparts(r.resultados), 'mediciones', 'P6d_mushra_*.csv'));
if isempty(archivos), disp('Todavia no hay resultados de oyentes'); return; end
T = table();
for k = 1:numel(archivos)
    T = [T; readtable(fullfile(archivos(k).folder, archivos(k).name), 'TextType', 'string')]; %#ok<AGROW>
end
% Filtro posterior simplificado de MUSHRA: se descarta al oyente que puntua la referencia oculta
% por debajo de 90 en mas del 15 % de las senales
oyentes = unique(T.oyente);
validos = strings(0);
for o = oyentes'
    ref = T.puntaje(T.oyente == o & T.condicion == "referencia_oculta");
    if isempty(ref) || mean(ref < 90) <= 0.15, validos(end+1) = o; end %#ok<SAGROW>
end
fprintf('Oyentes: %d, validos tras el filtro: %d\n', numel(oyentes), numel(validos));
T = T(ismember(T.oyente, validos), :);
senales = unique(T.senal); conds = unique(T.condicion);
fig = figure('Name', 'P6d MUSHRA', 'Position', [100 100 900 350]);
for i = 1:numel(senales)
    subplot(1, numel(senales), i);
    m = zeros(size(conds)); ic = m;
    for c = 1:numel(conds)
        v = T.puntaje(T.senal == senales(i) & T.condicion == conds(c));
        m(c) = mean(v); ic(c) = t975(numel(v) - 1) * std(v) / sqrt(numel(v));
    end
    bar(categorical(conds, conds), m); hold on;
    errorbar(1:numel(conds), m, ic, 'k.', 'LineWidth', 1); hold off; grid on; ylim([0 100]);
    title(senales(i)); ylabel('Puntaje MUSHRA');
end
guardar_fig(fig, 'figP6_mushra');

function t = t975(gl)
% Cuantil 0.975 de la t de Student (para no depender de la Statistics Toolbox)
tabla = [12.706 4.303 3.182 2.776 2.571 2.447 2.365 2.306 2.262 2.228];
if gl < 1, t = NaN; elseif gl <= 10, t = tabla(gl); else, t = 1.96 + 2.4/gl; end
end
