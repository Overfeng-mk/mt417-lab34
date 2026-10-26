% Problema 9(e): no linealidad del ADC1 del ESP32 y calibracion
% Medicion (Erick): poner el potenciometro de graves en ~12 posiciones de un extremo al otro; en cada una,
% medir la tension del cursor con el multimetro y anotar lo que imprime el comando "adc" (crudo y mV).
% Guardar en datos/mediciones/P9e_adc.csv con columnas: v_multimetro_mV, crudo, mv_calibrado
aqui = fileparts(mfilename('fullpath'));
repo = fileparts(fileparts(aqui));
addpath(aqui, fullfile(repo, 'parte1_mp3', 'util'));
r = rutas();
archivo = fullfile(repo, 'datos', 'mediciones', 'P9e_adc.csv');
if ~isfile(archivo)
    fprintf('Falta %s (ver instrucciones al inicio del script)\n', archivo);
    return
end
T = readtable(archivo);
v = T.v_multimetro_mV; cr = T.crudo; mv = T.mv_calibrado;
ideal = cr * 3300 / 4095;                         % conversion lineal ingenua (rango nominal 0-3.3 V)
p = polyfit(cr, v, 3);                            % calibracion propia por polinomio de grado 3
vp = polyval(p, cr);
fig = figure('Name', 'P9e ADC');
subplot(2,1,1); plot(v, cr, 'o-'); grid on;
title('Lectura cruda del ADC1 contra la tension real (atenuacion 12 dB)'); xlabel('Tension medida (mV)'); ylabel('Codigo (0-4095)');
subplot(2,1,2); plot(v, ideal - v, 'o-', v, mv - v, 's-', v, vp - v, 'd-'); grid on;
legend('Lineal ingenua', 'Calibracion de fabrica (eFuse)', 'Polinomio de grado 3', 'Location', 'best');
title('Error de la tension estimada'); xlabel('Tension medida (mV)'); ylabel('Error (mV)');
guardar_fig(fig, 'figP9_adc');
campos = { ...
    'Error maximo lineal ingenua (mV)', max(abs(ideal - v)); ...
    'Error maximo calibracion de fabrica (mV)', max(abs(mv - v)); ...
    'Error maximo polinomio grado 3 (mV)', max(abs(vp - v)); ...
    'Coeficientes del polinomio (crudo -> mV)', p};

% Validacion fuera del ajuste: puntos nuevos en los tres canales con el firmware que ya aplica el polinomio
% (comando "adc": crudo, fabrica y polinomio). Columnas: canal, v_multimetro_mV, crudo, mv_fabrica, mv_polinomio
% El ajuste de 5 puntos con 4 coeficientes deja un solo grado de libertad: el error del ajuste es optimista.
pFirmware = [5.03813e-09 -5.99031e-05 0.965768 4.22414];       % los de potenciometros.c
fprintf('Diferencia entre el polinomio de este ajuste y el del firmware: %.2f mV como maximo\n', ...
    max(abs(polyval(p, 0:4095) - polyval(pFirmware, 0:4095))));
val = fullfile(repo, 'datos', 'mediciones', 'P9e_validacion.csv');
if isfile(val)
    V = readtable(val, 'TextType', 'string');
    util = V.v_multimetro_mV > 150 & V.v_multimetro_mV < 3100;   % tramo util (MV_MIN..MV_MAX del firmware)
    eF = V.mv_fabrica - V.v_multimetro_mV; eP = V.mv_polinomio - V.v_multimetro_mV;
    fig = figure('Name', 'P9e validacion');
    canales = unique(V.canal, 'stable'); marcas = 'osd^v';
    hold on;
    for k = 1:numel(canales)
        e = V.canal == canales(k);
        plot(V.v_multimetro_mV(e), eP(e), marcas(mod(k-1, 5) + 1), 'LineWidth', 1.2);
    end
    plot(V.v_multimetro_mV, eF, 'kx'); hold off; grid on; yline(0, ':');
    legend([canales' + " (polinomio)", "fabrica (todos)"], 'Location', 'best');
    title(sprintf('Validacion fuera del ajuste: %d puntos en %d canales', height(V), numel(unique(V.canal))));
    xlabel('Tension medida con el multimetro (mV)'); ylabel('Error de la tension estimada (mV)');
    guardar_fig(fig, 'figP9_adc_validacion');
    fprintf('Validacion (%d puntos, tramo util %d): error maximo fabrica %.0f mV, polinomio %.0f mV\n', ...
        height(V), sum(util), max(abs(eF(util))), max(abs(eP(util))));
    campos = [campos; { ...
        'Validacion: puntos y canales', [height(V) numel(unique(V.canal))]; ...
        'Validacion, tramo util 150-3100 mV: error maximo fabrica y polinomio (mV)', [max(abs(eF(util))) max(abs(eP(util)))]; ...
        'Validacion, tramo util: error RMS fabrica y polinomio (mV)', [rms(eF(util)) rms(eP(util))]}];
else
    fprintf('Falta %s para validar fuera del ajuste (ver GUIA_USO.md)\n', val);
end
guardar_resultados('P9e', campos);
