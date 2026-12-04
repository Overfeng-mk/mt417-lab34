% Problema 6(d): medias e intervalos por condicion en sesiones completas.
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'util'));
r = rutas();
archivos = dir(fullfile(fileparts(r.resultados), 'mediciones', 'P6d_mushra_*.csv'));
if isempty(archivos)
    disp('No hay respuestas de oyentes.');
    return
end

senales = ["tono"; "musica"; "transitorio"];
conds = ["referencia_oculta"; "ancla_3k5"; "propio_64"; "propio_96"; ...
         "propio_128"; "propio_192"; "lame_128"];
columnas = ["oyente", "senal", "condicion", "puntaje"];
sesiones = cell(numel(archivos), 1);
ids = strings(numel(archivos), 1);
aceptada = false(numel(archivos), 1);
for k = 1:numel(archivos)
    archivo = fullfile(archivos(k).folder, archivos(k).name);
    opciones = detectImportOptions(archivo, 'TextType', 'string');
    assert(all(ismember(columnas, opciones.VariableNames)), ...
        'Faltan columnas obligatorias en %s.', archivo);
    opciones = setvartype(opciones, columnas(1:3), 'string');
    opciones = setvartype(opciones, 'puntaje', 'double');
    datos = readtable(archivo, opciones);
    datos = datos(:, cellstr(columnas));
    datos.oyente = strtrim(datos.oyente);
    assert(~any(ismissing(datos.oyente)) && all(strlength(datos.oyente) > 0) ...
        && numel(unique(datos.oyente)) == 1, 'ID de oyente invalido en %s.', archivo);
    ids(k) = datos.oyente(1);
    assert(~any(ids(1:k-1) == ids(k)), 'ID de oyente repetido: %s.', ids(k));
    pares = unique(datos(:, {'senal', 'condicion'}));
    assert(height(datos) == 21 && height(pares) == 21 && ...
        all(ismember(datos.senal, senales)) && all(ismember(datos.condicion, conds)), ...
        'Se requieren 21 pares distintos de senal y condicion en %s.', archivo);
    assert(all(isfinite(datos.puntaje) & datos.puntaje >= 0 & datos.puntaje <= 100), ...
        'Hay puntuaciones invalidas en %s.', archivo);
    referencias = datos.puntaje(datos.condicion == "referencia_oculta");
    aceptada(k) = mean(referencias < 90) <= 0.15;
    if ~aceptada(k)
        fprintf('Sesion excluida por la referencia oculta: %s\n', ids(k));
    end
    sesiones{k} = datos;
end

n = nnz(aceptada);
fprintf('Sesiones recibidas: %d. Validas: %d.\n', numel(sesiones), n);
if n < 5
    disp('Se requieren cinco sesiones validas para calcular los resultados.');
    return
end
T = vertcat(sesiones{aceptada});
% Cuantil t bilateral del 95 % obtenido con la beta incompleta inversa.
gl = n - 1;
u = betaincinv(0.05, gl/2, 0.5);
t975 = sqrt(gl*(1-u)/u);
resumen = table();
fig = figure('Name', 'P6d MUSHRA', 'Position', [100 100 1000 400]);
for i = 1:numel(senales)
    subplot(1, numel(senales), i);
    medias = zeros(size(conds));
    margen = zeros(size(conds));
    for c = 1:numel(conds)
        v = T.puntaje(T.senal == senales(i) & T.condicion == conds(c));
        medias(c) = mean(v);
        margen(c) = t975 * std(v) / sqrt(n);
    end
    bloque = table(repmat(senales(i),size(conds)), conds, repmat(n,size(conds)), ...
        medias, medias-margen, medias+margen, 'VariableNames', ...
        {'senal', 'condicion', 'n', 'media', 'ic95_inferior', 'ic95_superior'});
    resumen = [resumen; bloque]; %#ok<AGROW>
    bar(1:numel(conds), medias); hold on;
    errorbar(1:numel(conds), medias, margen, 'k.', 'LineWidth', 1); hold off;
    xticks(1:numel(conds)); xticklabels(strrep(conds, '_', ' ')); xtickangle(50);
    ylim([min([0; medias-margen])-1 max([100; medias+margen])+1]); grid on;
    title(senales(i)); ylabel('Puntaje MUSHRA (media e IC del 95 %)');
end
guardar_fig(fig, 'figP6_mushra');
writetable(resumen, fullfile(r.resultados, 'P6d_mushra_resumen.csv'));
