% Problema 8(e): respuesta medida en el ESP32 (barrido digital) contra MATLAB, y ciclos por muestra.
% Antes, con el ESP32 conectado (cambiar COM5 por el puerto):
%   esp32_prueba("COM5", "prueba biquad 16000", "P8e_biquad");
%   esp32_prueba("COM5", "prueba fir 16000", "P8e_fir");
% y copiar abajo los ciclos que imprime el comando "bench".
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'), fullfile(fileparts(aqui), 'herramientas'));
r = rutas();
dirMed = fullfile(repo, 'datos', 'mediciones');

% Ciclos por muestra del comando "bench" (reemplazar con los valores medidos)
ciclos = [NaN NaN;      % biquad: ae32, ansi
          NaN NaN];     % FIR 65: ae32, ansi

fs = 16000;
hFir = fir1(64, 4000/(fs/2), hamming(65));
[bB, aB] = butter(2, 4000/(fs/2));
casos = {'P8e_biquad', bB, aB, 'Biquad Butterworth'; 'P8e_fir', hFir, 1, 'FIR N = 64'};
fig = figure('Name', 'P8e medido');
hayDatos = false;
for k = 1:2
    subplot(2, 1, k);
    archivo = fullfile(dirMed, [casos{k,1} '.mat']);
    f = linspace(20, fs/2*0.95, 2000);
    plot(f, 20*log10(abs(freqz(casos{k,2}, casos{k,3}, f, fs))), 'k', 'LineWidth', 1); hold on;
    if isfile(archivo)
        m = load(archivo); hayDatos = true;
        [H, fe] = tfestimate(m.x, m.y, hann(2048), 1024, 2048, m.fs);
        plot(fe, 20*log10(abs(H)), '--', 'LineWidth', 1);
        idx = fe > 50 & fe < 0.4*fs;
        Ht = reshape(freqz(casos{k,2}, casos{k,3}, fe(idx), fs), [], 1);
        fprintf('%s: diferencia maxima medido - MATLAB hasta %.0f Hz: %.3f dB\n', casos{k,4}, 0.4*fs, ...
            max(abs(20*log10(abs(H(idx))) - 20*log10(abs(Ht)))));
        legend('MATLAB', 'ESP32 (barrido)', 'Location', 'southwest');
    else
        legend('MATLAB (falta la medicion del ESP32)', 'Location', 'southwest');
    end
    hold off; grid on; ylim([-80 5]);
    title(sprintf('%s, f_c = 4 kHz, f_s = 16 kHz', casos{k,4})); xlabel('Frecuencia (Hz)'); ylabel('|H| (dB)');
end
if hayDatos, guardar_fig(fig, 'figP8_esp32_respuesta'); end

if all(~isnan(ciclos(:)))
    fig = figure('Name', 'P8e ciclos');
    bar(categorical({'Biquad', 'FIR 65'}), ciclos);
    legend('esp-dsp optimizado (ae32)', 'C generico (ansi)', 'Location', 'northwest'); grid on;
    title('Ciclos por muestra en el ESP32 a 240 MHz'); ylabel('Ciclos por muestra');
    guardar_fig(fig, 'figP8_ciclos');
    guardar_resultados('P8e', {'Ciclos biquad ae32 / ansi', ciclos(1,:); 'Ciclos FIR ae32 / ansi', ciclos(2,:); ...
        'Aceleracion biquad y FIR', ciclos(:,2).' ./ ciclos(:,1).'});
else
    disp('Copiar en "ciclos" los valores del comando bench para la figura de barras.');
end
