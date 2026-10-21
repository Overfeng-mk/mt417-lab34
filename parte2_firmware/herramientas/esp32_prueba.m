function [x, y, fs] = esp32_prueba(puerto, comando, nombre)
% Ejecuta "prueba ..." en el ESP32 y guarda la entrada y la salida de la cadena en /datos/mediciones.
% Ejemplos:
%   esp32_prueba("COM5", "prueba biquad 16000", "P8e_biquad");
%   esp32_prueba("COM5", "prueba fir 16000", "P8e_fir");
%   esp32_prueba("COM5", "prueba eq 32000 12 0 0", "P9d_graves");
s = serialport(puerto, 921600, "Timeout", 60);
configureTerminator(s, "LF");
pause(2); flush(s);                             % abrir el puerto puede reiniciar el ESP32
writeline(s, comando);
linea = "";
while ~startsWith(linea, "PRUEBA")
    linea = strtrim(readline(s));
end
v = sscanf(char(linea), 'PRUEBA %d %d');
n = v(1); fs = v(2);
datos = read(s, 2*n, "single");                 % bloques de 256 de entrada y 256 de salida
datos = reshape(double(datos), 256, 2, []);
x = reshape(datos(:,1,:), [], 1);
y = reshape(datos(:,2,:), [], 1);
readline(s);
fin = strtrim(readline(s));
if fin ~= "FIN", warning('No se recibio FIN; revisar la prueba'); end
clear s
dirMed = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'datos', 'mediciones');
if ~exist(dirMed, 'dir'), mkdir(dirMed); end
save(fullfile(dirMed, nombre + ".mat"), 'x', 'y', 'fs', 'comando');
fprintf('Guardado %s.mat: %d muestras a %d Hz\n', nombre, n, fs);
end
