% Problema 8: filtros de audio, formas de realizacion en punto flotante, sensibilidad y FIR contra IIR
% Requiere Signal Processing Toolbox (buttap, cheb1ap, bilinear, freqz, grpdelay, fir1).
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();

%% (a) Seis filtros por transformacion bilineal con predistorsion, a la fs de grabacion
fs = 32000;
F = struct('nombre', {}, 'b', {}, 'a', {});
% Pasa-bajo Butterworth de orden 4, fc = 4 kHz: prototipo analogico, predistorsion, bilineal
[z, p, k] = buttap(4);
Wc = 2*fs*tan(pi*4000/fs);
[A, B, C, D] = zp2ss(z, p*Wc, k*Wc^4);           % en espacio de estados: bien condicionado
[b, a] = bilineal_ss(A, B, C, D, fs);
[bRef, aRef] = butter(4, 4000/(fs/2));
fprintf('Butterworth propio contra butter(): diferencia maxima de coeficientes %.1e\n', max(abs([b - bRef, a - aRef])));
F(end+1) = struct('nombre', 'Pasa-bajo Butterworth N=4, 4 kHz', 'b', b, 'a', a);
% Pasa-alto Chebyshev I de orden 4, rizado 0.5 dB, fc = 300 Hz
[z, p, k] = cheb1ap(4, 0.5);
[A, B, C, D] = zp2ss(z, p, k);
[A, B, C, D] = lp2hp(A, B, C, D, 2*fs*tan(pi*300/fs));
[b, a] = bilineal_ss(A, B, C, D, fs);
F(end+1) = struct('nombre', 'Pasa-alto Chebyshev I N=4, 0.5 dB, 300 Hz', 'b', b, 'a', a);
% Pasa-banda Butterworth 300-3400 Hz (banda telefonica): se predistorsionan ambos bordes
W1 = 2*fs*tan(pi*300/fs); W2 = 2*fs*tan(pi*3400/fs);
[z, p, k] = buttap(2);
[A, B, C, D] = zp2ss(z, p, k);
[A, B, C, D] = lp2bp(A, B, C, D, sqrt(W1*W2), W2 - W1);
[b, a] = bilineal_ss(A, B, C, D, fs);
F(end+1) = struct('nombre', 'Pasa-banda Butterworth 300-3400 Hz', 'b', b, 'a', a);
% Notch, peaking y low-shelf: formulas de Bristow-Johnson (bilineal con predistorsion en f0)
[b, a] = rbj_biquad('notch', 60, 10, 0, fs);
F(end+1) = struct('nombre', 'Notch 60 Hz, Q = 10', 'b', b, 'a', a);
[b, a] = rbj_biquad('peaking', 1000, 1, 6, fs);
F(end+1) = struct('nombre', 'Peaking 1 kHz, +6 dB, Q = 1', 'b', b, 'a', a);
[b, a] = rbj_biquad('lowshelf', 200, 0.7071, 6, fs);
F(end+1) = struct('nombre', 'Low-shelf 200 Hz, +6 dB, Q = 0.707', 'b', b, 'a', a);

f = logspace(log10(10), log10(fs/2*0.999), 2000);
fig = figure('Name', 'P8a filtros', 'Position', [100 100 900 700]);
fid = fopen(fullfile(r.resultados, 'P8a_filtros.txt'), 'w');
for k = 1:numel(F)
    h = freqz(F(k).b, F(k).a, f, fs);
    subplot(3, 2, k);
    semilogx(f, 20*log10(abs(h)), 'LineWidth', 1); grid on; xlim([10 fs/2]);
    yl = ylim; ylim([max(yl(1), -60) max(yl(2), 3)]);
    title(F(k).nombre); xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
    % H(z) y ecuacion en diferencias
    fprintf(fid, '%s (fs = %d Hz)\n  b = [%s]\n  a = [%s]\n', F(k).nombre, fs, ...
        sprintf('%.8g ', F(k).b), sprintf('%.8g ', F(k).a));
    ec = sprintf('%+.6g x[n-%d] ', [F(k).b; 0:numel(F(k).b)-1]);
    ec = [ec sprintf('%+.6g y[n-%d] ', [-F(k).a(2:end); 1:numel(F(k).a)-1])]; %#ok<AGROW>
    fprintf(fid, '  y[n] = %s\n  polos |p| max = %.6f\n\n', ec, max(abs(roots(F(k).a))));
end
fclose(fid);
guardar_fig(fig, 'figP8_filtros');

% Predistorsion: el mismo Butterworth disenado con y sin tan() a fs = 16 kHz
fs16 = 16000;
[z, p, k] = buttap(4);
[A, B, C, D] = zp2ss(z, p*2*pi*4000, k*(2*pi*4000)^4);
[bSin, aSin] = bilineal_ss(A, B, C, D, fs16);
[bCon, aCon] = butter(4, 4000/(fs16/2));
f2 = linspace(10, fs16/2*0.999, 4000);
hSin = freqz(bSin, aSin, f2, fs16); hCon = freqz(bCon, aCon, f2, fs16);
f3dB = @(h) f2(find(20*log10(abs(h)) < -3.0103, 1));
fSin = f3dB(hSin); fCon = f3dB(hCon);
fTeo = fs16/pi*atan(pi*4000/fs16);
fprintf('Corte a -3 dB: con predistorsion %.0f Hz, sin predistorsion %.0f Hz (teorico %.0f Hz)\n', fCon, fSin, fTeo);
fig = figure('Name', 'P8a predistorsion');
semilogx(f2, 20*log10(abs(hCon)), f2, 20*log10(abs(hSin)), 'LineWidth', 1); grid on; ylim([-40 3]); xlim([10 fs16/2]);
xline(4000, ':', '4 kHz'); yline(-3, ':');
legend('Con predistorsion \Omega_c = 2 f_s tan(\pi f_c/f_s)', 'Sin predistorsion \Omega_c = 2\pi f_c', 'Location', 'southwest');
title('Butterworth N = 4, f_c = 4 kHz, f_s = 16 kHz: efecto de la predistorsion');
xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
guardar_fig(fig, 'figP8_predistorsion');

%% (b) Formas directas I, II y transpuestas en precision simple
% Caso exigente: low-shelf de +12 dB en 200 Hz a 44.1 kHz (polos muy cerca de z = 1)
[x, fsx] = audioread(fullfile(r.senales, 'musica.wav')); x = 0.25*x(:,1);
[b, a] = rbj_biquad('lowshelf', 200, 0.7071, 12, fsx);
yRef = filter(b, a, x);                                   % doble precision
formas = {'DF-I', 'DF-II', 'DF-I transpuesta', 'DF-II transpuesta'};
snrForma = zeros(1, 4); picoInterno = zeros(1, 4);
for k = 1:4
    [y, pico] = biquad_simple(single(b), single(a), single(x), k);
    snrForma(k) = 10*log10(sum(yRef.^2) / sum((double(y) - yRef).^2));
    picoInterno(k) = pico / max(abs(x));
end
operaciones = table(formas', [5;5;5;5], [4;4;4;4], [4;2;4;2], snrForma', picoInterno', ...
    'VariableNames', {'forma', 'multiplicaciones', 'sumas', 'memorias', 'SNR_simple_dB', 'pico_interno_rel'});
disp('Biquad low-shelf 200 Hz +12 dB a 44.1 kHz, aritmetica float32 contra doble precision:');
disp(operaciones);
writetable(operaciones, fullfile(r.resultados, 'P8b_formas.csv'));

% Por que secciones de segundo orden: Butterworth de orden 8 a 200 Hz con fs = 44.1 kHz
[z, p, k] = butter(8, 200/(fsx/2));
[bT, aT] = zp2tf(z, p, k);
sos = zp2sos(z, p, k);
polosTF = roots(double(single(aT)));                      % coeficientes del polinomio en float32
polosSOS = [];
for s = 1:size(sos, 1)
    polosSOS = [polosSOS; roots(double(single(sos(s, 4:6))))]; %#ok<AGROW>
end
fprintf('Orden 8 en forma directa: |p| max con coeficientes float32 = %.6f (inestable si > 1)\n', max(abs(polosTF)));
fprintf('Orden 8 en 4 secciones:   |p| max con coeficientes float32 = %.6f\n', max(abs(polosSOS)));

%% (c) Low-shelf de 200 Hz: radio de los polos y error por redondear los coeficientes a float32
fsLista = [8000 16000 22050 32000 44100 48000 96000 192000];
radio = zeros(size(fsLista)); desv = zeros(size(fsLista)); desvQ = zeros(size(fsLista));
q14 = @(v) round(v*2^14)/2^14;                            % comparacion: coeficientes de 16 bits (Q2.14)
for k = 1:numel(fsLista)
    fk = fsLista(k);
    [b, a] = rbj_biquad('lowshelf', 200, 0.7071, 12, fk);
    radio(k) = max(abs(roots(a)));
    ff = logspace(log10(20), log10(fk/2*0.99), 3000);
    h = freqz(b, a, ff, fk);
    hs = freqz(double(single(b)), double(single(a)), ff, fk);
    desv(k) = max(abs(20*log10(abs(hs)) - 20*log10(abs(h))));
    hq = freqz(q14(b), q14(a), ff, fk);
    desvQ(k) = max(abs(20*log10(abs(hq)) - 20*log10(abs(h))));
end
tabla = table(fsLista', radio', 1 - radio', desv', desvQ', 'VariableNames', ...
    {'fs_Hz', 'radio_polos', 'uno_menos_r', 'desviacion_float32_dB', 'desviacion_Q14_dB'});
disp('Low-shelf 200 Hz, +12 dB, Q = 0.707: polos y desviacion por coeficientes float32');
disp(tabla);
writetable(tabla, fullfile(r.resultados, 'P8c_lowshelf.csv'));
fig = figure('Name', 'P8c');
subplot(2,1,1); semilogx(fsLista, 1 - radio, 'o-'); grid on;
title('Low-shelf de 200 Hz: distancia de los polos al circulo unidad'); xlabel('f_s (Hz)'); ylabel('1 - |p|');
subplot(2,1,2); loglog(fsLista, desv, 'o-', fsLista, desvQ, 's-'); grid on;
legend('float32', 'punto fijo Q2.14 (comparacion)', 'Location', 'northwest');
title('Desviacion maxima de |H| al redondear los coeficientes');
xlabel('f_s (Hz)'); ylabel('Desviacion (dB)');
guardar_fig(fig, 'figP8_lowshelf_precision');

%% (d) FIR de orden 64 (Hamming) contra biquad Butterworth, fc = 4 kHz, fs = 16 kHz
hFir = fir1(64, 4000/(fs16/2), hamming(65));
[bB, aB] = butter(2, 4000/(fs16/2));
f4 = logspace(log10(20), log10(fs16/2*0.999), 2048);      % eje logaritmico (la guia lo pide si abarca mas de una decada)
HF = freqz(hFir, 1, f4, fs16); HB = freqz(bB, aB, f4, fs16);
gF = grpdelay(hFir, 1, f4, fs16); gB = grpdelay(bB, aB, f4, fs16);
fig = figure('Name', 'P8d FIR contra IIR', 'Position', [100 100 800 750]);
leyFI = {'FIR N = 64, Hamming', 'Biquad Butterworth'};
subplot(3,1,1); semilogx(f4, 20*log10(abs(HF)), f4, 20*log10(abs(HB)), 'LineWidth', 1); grid on; ylim([-100 5]);
xlim([20 fs16/2]); legend(leyFI, 'Location', 'southwest');
title('Magnitud, f_c = 4 kHz, f_s = 16 kHz'); xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
subplot(3,1,2); semilogx(f4, unwrap(angle(HF)), f4, unwrap(angle(HB)), 'LineWidth', 1); grid on;
xlim([20 fs16/2]); legend(leyFI, 'Location', 'southwest');
title('Fase'); xlabel('Frecuencia (Hz)'); ylabel('Fase (rad)');
subplot(3,1,3); semilogx(f4, gF, f4, gB, 'LineWidth', 1); grid on; ylim([0 40]);
xlim([20 fs16/2]); legend(leyFI, 'Location', 'northwest');
title('Retardo de grupo'); xlabel('Frecuencia (Hz)'); ylabel('Retardo (muestras)');
guardar_fig(fig, 'figP8_fir_iir');
fprintf('Retardo de grupo: FIR %.1f muestras (%.2f ms) constante; biquad %.2f muestras a 20 Hz\n', ...
    gF(1), gF(1)/fs16*1000, gB(1));
h6F = freqz(hFir, 1, [6000 7000], fs16); h6B = freqz(bB, aB, [6000 7000], fs16);
fprintf('Atenuacion a 6 kHz: FIR %.1f dB, biquad %.1f dB; costo: FIR 65 mult/muestra, biquad 5\n', ...
    20*log10(abs(h6F(1))), 20*log10(abs(h6B(1))));
exportar_cabecera_c(fullfile(fileparts(aqui), 'main', 'coef_p8.h'), hFir, [bB aB(2:3)]);
fprintf('Coeficientes exportados a main/coef_p8.h\n');

guardar_resultados('P8', { ...
    'Corte -3 dB con predistorsion (Hz)', fCon; ...
    'Corte -3 dB sin predistorsion (Hz)', fSin; ...
    'SNR float32 DF-I, DF-II, DF-IT, DF-IIT (dB)', snrForma; ...
    'Pico del estado interno / pico de entrada', picoInterno; ...
    'Orden 8 directa: |p| max float32', max(abs(polosTF)); ...
    'Orden 8 en SOS: |p| max float32', max(abs(polosSOS)); ...
    'Radio polos low-shelf a 16 kHz y 44.1 kHz', radio([2 5]); ...
    'Desviacion float32 a 16 kHz y 44.1 kHz (dB)', desv([2 5]); ...
    'Desviacion Q2.14 a 16 kHz y 44.1 kHz (dB)', desvQ([2 5]); ...
    'Retardo de grupo FIR (muestras)', gF(2)});

function [b, a] = bilineal_ss(A, B, C, D, fs)
% Transformacion bilineal en espacio de estados. Con polinomios de s de orden 4 y cortes de kHz los
% coeficientes llegan a 1e18 y bilinear() en forma de funcion de transferencia queda mal condicionada.
[Ad, Bd, Cd, Dd] = bilinear(A, B, C, D, fs);
[b, a] = ss2tf(Ad, Bd, Cd, Dd);
end

function [y, pico] = biquad_simple(b, a, x, forma)
% Biquad en aritmetica de precision simple (todas las variables son single).
% forma: 1 DF-I, 2 DF-II (la de dsps_biquad_f32), 3 DF-I transpuesta, 4 DF-II transpuesta
y = zeros(size(x), 'single');
s = zeros(4, 1, 'single'); pico = 0;
for n = 1:numel(x)
    xn = x(n);
    switch forma
        case 1      % s = [x1 x2 y1 y2]
            yn = b(1)*xn + b(2)*s(1) + b(3)*s(2) - a(2)*s(3) - a(3)*s(4);
            s = [xn; s(1); yn; s(3)];
        case 2      % w[n] = x - a1 w1 - a2 w2; y = b0 w + b1 w1 + b2 w2
            w = xn - a(2)*s(1) - a(3)*s(2);
            yn = b(1)*w + b(2)*s(1) + b(3)*s(2);
            s(2) = s(1); s(1) = w;
        case 3      % DF-I transpuesta: primero los polos, despues los ceros
            v = xn + s(1);
            s(1) = s(2) - a(2)*v;
            s(2) = -a(3)*v;
            yn = b(1)*v + s(3);
            s(3) = s(4) + b(2)*v;
            s(4) = b(3)*v;
        case 4      % DF-II transpuesta
            yn = b(1)*xn + s(1);
            s(1) = b(2)*xn - a(2)*yn + s(2);
            s(2) = b(3)*xn - a(3)*yn;
    end
    y(n) = yn;
    pico = max(pico, double(max(abs(s))));
end
end
