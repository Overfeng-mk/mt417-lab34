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
guardar_resultados('P9e', { ...
    'Error maximo lineal ingenua (mV)', max(abs(ideal - v)); ...
    'Error maximo calibracion de fabrica (mV)', max(abs(mv - v)); ...
    'Error maximo polinomio grado 3 (mV)', max(abs(vp - v)); ...
    'Coeficientes del polinomio (crudo -> mV)', p});
