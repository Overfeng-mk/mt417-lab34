function [x, fs] = esp32_captura(puerto, segundos, nombre)
% Graba el microfono del ESP32 y guarda el WAV en /datos/mediciones.
% Ejemplo: [x, fs] = esp32_captura("COM5", 10, "P7d_silencio");
if nargin < 3, nombre = "captura"; end
s = serialport(puerto, 921600, "Timeout", 60);
configureTerminator(s, "LF");
pause(2); flush(s);                             % abrir el puerto puede reiniciar el ESP32
writeline(s, sprintf("captura %g", segundos));
linea = "";
while ~startsWith(linea, "DATOS")
    linea = strtrim(readline(s));
end
v = sscanf(char(linea), 'DATOS %d %d');
n = v(1); fs = v(2);
x = double(read(s, n, "int16")).' / 32768;
readline(s);                                     % fin de la linea binaria
fin = strtrim(readline(s));
if fin ~= "FIN", warning('No se recibio FIN; revisar la captura'); end
clear s

dirMed = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'datos', 'mediciones');
if ~exist(dirMed, 'dir'), mkdir(dirMed); end
audiowrite(fullfile(dirMed, nombre + ".wav"), x, fs, 'BitsPerSample', 16);
fprintf('Guardado %s.wav: %d muestras a %d Hz\n', nombre, n, fs);
end
