% Problema 3(f): pre-eco con bloques largos forzados contra conmutacion adaptativa, a 64 kbit/s
raiz = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(raiz, 'codec'), fullfile(raiz, 'util'));
r = rutas();
[x, fs] = leer_wav('transitorio.wav');
tasa = 64;
archivos = {fullfile(r.resultados, 'transitorio_64_largos.mp3'), fullfile(r.resultados, 'transitorio_64_adaptativo.mp3')};
infoL = mp3_encode(x, archivos{1}, tasa, struct('fs', fs, 'soloLargos', true));
infoA = mp3_encode(x, archivos{2}, tasa, struct('fs', fs, 'soloLargos', false));
yL = mp3_decode(archivos{1});
yA = mp3_decode(archivos{2});

% Alinear con la entrada (el retardo del codec es el mismo en ambos casos)
ret = retardo(x, yA);
yL = yL(ret+1:end); yA = yA(ret+1:end);
n = min([numel(x) numel(yL) numel(yA)]);
x = x(1:n); yL = yL(1:n); yA = yA(1:n);

% Ataques: inicio de cada golpe (la senal se genero con golpes cada 0.5 s desde 0.3 s)
ataques = round(0.3*fs) : round(0.5*fs) : n - round(0.05*fs);
pre = round(0.010*fs);                          % 10 ms antes del ataque
corta = round(0.003*fs);                        % media ventana corta (128 muestras = 2.9 ms)
eL = 0; eA = 0; eL2 = 0; eA2 = 0;
for k = ataques
    idx = k-pre : k-1;
    eL = eL + sum((yL(idx) - x(idx)).^2);
    eA = eA + sum((yA(idx) - x(idx)).^2);
    idx = k-pre : k-corta-1;                    % lo que queda fuera de la ventana corta del ataque
    eL2 = eL2 + sum((yL(idx) - x(idx)).^2);
    eA2 = eA2 + sum((yA(idx) - x(idx)).^2);
end
difdB = 10*log10(eL/eA); difdB2 = 10*log10(eL2/eA2);
fprintf('Energia del error en los 10 ms previos a los ataques: solo largos %.3e, adaptativo %.3e (%.1f dB menos)\n', ...
    eL, eA, difdB);
fprintf('Entre 10 y 3 ms antes del ataque: solo largos %.3e, adaptativo %.3e (%.1f dB menos)\n', ...
    eL2, eA2, difdB2);
fprintf('Granulos cortos en la version adaptativa: %d de %d\n', sum([infoA.granulo.bt] == 2), numel(infoA.granulo));

% Figura: un ataque en detalle
k = ataques(3);
idx = k - round(0.015*fs) : k + round(0.010*fs);
t = (idx - k)/fs*1000;
fig = figure('Name', 'P3f pre-eco');
subplot(3,1,1); plot(t, x(idx)); grid on; xline(0, '--'); xline(-10, ':');
title('Senal original alrededor de un ataque'); xlabel('Tiempo respecto del ataque (ms)'); ylabel('Amplitud');
subplot(3,1,2); plot(t, yL(idx) - x(idx)); grid on; xline(0, '--'); xline(-10, ':');
title('Error con solo bloques largos (64 kbit/s)'); xlabel('Tiempo respecto del ataque (ms)'); ylabel('Error');
subplot(3,1,3); plot(t, yA(idx) - x(idx)); grid on; xline(0, '--'); xline(-10, ':');
title('Error con conmutacion adaptativa (64 kbit/s)'); xlabel('Tiempo respecto del ataque (ms)'); ylabel('Error');
ejes = findobj(fig, 'Type', 'axes'); linkaxes(ejes(1:2), 'y');
guardar_fig(fig, 'figP3_preeco');

guardar_resultados('P3f', { ...
    'Error previo al ataque, solo largos (energia)', eL; ...
    'Error previo al ataque, adaptativo (energia)', eA; ...
    'Reduccion con conmutacion (dB)', difdB; ...
    'Reduccion entre 10 y 3 ms antes del ataque (dB)', difdB2; ...
    'Granulos cortos (adaptativo)', sum([infoA.granulo.bt] == 2)});

function d = retardo(x, y)
L = 2^nextpow2(numel(x) + numel(y));
c = real(ifft(fft(y, L) .* conj(fft(x, L))));
[~, i] = max(c(1:4001));
d = i - 1;
end
