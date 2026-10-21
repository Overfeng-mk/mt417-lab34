% Problema 6(d): prepara los estimulos de la prueba MUSHRA simplificada (correr despues de p6_evaluacion).
% Por cada senal: referencia, referencia oculta, ancla paso-bajo de 3.5 kHz, el codec propio a 64, 96,
% 128 y 192 kbit/s y, si existe, LAME a 128 kbit/s. Todo alineado con la referencia (sin el retardo del codec).
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
r = rutas();
dirM = fullfile(fileparts(r.resultados), 'mediciones', 'mushra');
if ~exist(dirM, 'dir'), mkdir(dirM); end
nombres = {'musica', 'transitorio', 'tono'};
for i = 1:numel(nombres)
    [x, fs] = leer_wav([nombres{i} '.wav']);
    escribir(dirM, nombres{i}, 'referencia', x, fs);
    escribir(dirM, nombres{i}, 'referencia_oculta', x, fs);
    [b, a] = butter(8, 3500/(fs/2));                         % ancla de 3.5 kHz (Signal Processing Toolbox)
    escribir(dirM, nombres{i}, 'ancla_3k5', filtfilt(b, a, x), fs);
    for R = [64 96 128 192]
        y = mp3_decode(fullfile(r.resultados, sprintf('%s_%d.mp3', nombres{i}, R)));
        [~, ya] = alinear(x, y);
        escribir(dirM, nombres{i}, sprintf('propio_%d', R), ya, fs);
    end
    archivoLame = fullfile(r.resultados, sprintf('%s_128_lame.mp3', nombres{i}));
    if isfile(archivoLame)
        y = audioread(archivoLame); [~, ya] = alinear(x, y(:,1));
        escribir(dirM, nombres{i}, 'lame_128', ya, fs);
    end
end
fprintf('Estimulos en %s. Ahora cada oyente corre p6d_mushra.\n', dirM);

function escribir(dirM, senal, cond, y, fs)
y = y(:); n = 5*fs;
y = [y(1:min(end, n)); zeros(max(0, n - numel(y)), 1)];
audiowrite(fullfile(dirM, sprintf('%s__%s.wav', senal, cond)), max(-1, min(1 - 2^-15, y)), fs, 'BitsPerSample', 16);
end
