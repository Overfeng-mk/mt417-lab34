function p6d_mushra(oyente)
% Problema 6(d): interfaz de la prueba MUSHRA simplificada. Un oyente por vez, con audifonos.
%   p6d_mushra('Erick')
% Por cada senal: escuchar la referencia y puntuar de 0 a 100 cada estimulo (letras en orden aleatorio;
% uno de ellos es la propia referencia oculta y otro el ancla de 3.5 kHz). Al final se guarda
% datos/mediciones/P6d_mushra_<oyente>.csv
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'util'));
r = rutas();
dirM = fullfile(fileparts(r.resultados), 'mediciones', 'mushra');
archivos = dir(fullfile(dirM, '*__*.wav'));
if isempty(archivos), error('Primero correr p6d_mushra_preparar'); end
partes = split(string({archivos.name}'), '__');
senales = unique(partes(:,1), 'stable');
senales = senales(randperm(numel(senales)));
res = table('Size', [0 4], 'VariableTypes', {'string', 'string', 'string', 'double'}, ...
    'VariableNames', {'oyente', 'senal', 'condicion', 'puntaje'});
jugador = []; conds = strings(0); sl = [];
fig = uifigure('Name', 'MUSHRA', 'Position', [100 100 900 520]);
k = 0;
siguiente();

    function siguiente(~, ~)
        if k > 0
            for c = 1:numel(conds)
                res(end+1, :) = {string(oyente), senales(k), conds(c), sl(c).Value}; %#ok<AGROW>
            end
        end
        parar();
        k = k + 1;
        delete(fig.Children);
        if k > numel(senales)
            archivo = fullfile(fileparts(r.resultados), 'mediciones', sprintf('P6d_mushra_%s.csv', oyente));
            writetable(res, archivo);
            uilabel(fig, 'Position', [50 250 800 40], 'FontSize', 18, ...
                'Text', sprintf('Gracias. Resultados guardados en %s', archivo));
            return
        end
        s = senales(k);
        conds = partes(partes(:,1) == s & partes(:,2) ~= "referencia.wav", 2);
        conds = erase(conds, '.wav');
        conds = conds(randperm(numel(conds)));
        uilabel(fig, 'Position', [20 480 860 30], 'FontSize', 16, ...
            'Text', sprintf('Senal %d de %d. Escuche la referencia y puntue cada letra (100 = igual a la referencia).', k, numel(senales)));
        uibutton(fig, 'Position', [20 420 120 40], 'Text', 'Referencia', ...
            'ButtonPushedFcn', @(~,~) tocar(fullfile(dirM, s + "__referencia.wav")));
        uibutton(fig, 'Position', [160 420 100 40], 'Text', 'Detener', 'ButtonPushedFcn', @(~,~) parar());
        sl = gobjects(1, numel(conds));
        for c = 1:numel(conds)
            x0 = 20 + (c-1)*120;
            uibutton(fig, 'Position', [x0 360 100 40], 'Text', char('A' + c - 1), ...
                'ButtonPushedFcn', @(~,~) tocar(fullfile(dirM, s + "__" + conds(c) + ".wav")));
            sl(c) = uislider(fig, 'Orientation', 'vertical', 'Limits', [0 100], 'Value', 50, ...
                'Position', [x0 + 40 80 3 260], 'MajorTicks', 0:20:100);
        end
        uibutton(fig, 'Position', [760 20 120 40], 'Text', 'Siguiente', 'ButtonPushedFcn', @siguiente);
    end

    function tocar(archivo)
        parar();
        [y, fs] = audioread(archivo);
        jugador = audioplayer(y, fs);
        play(jugador);
    end

    function parar()
        if ~isempty(jugador) && isplaying(jugador), stop(jugador); end
    end
end
