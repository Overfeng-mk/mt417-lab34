function [x, fs] = esp32_captura(puerto, segundos, nombre, antes)
% Graba el microfono del ESP32 (entrada cruda, antes de filtros y ecualizador) y guarda el WAV
% en /datos/mediciones.
% Sin PSRAM la captura maxima es ~1.4 s (el ESP32 recorta si se pide mas).
% Abrir el puerto reinicia el ESP32 y se pierde lo configurado antes; los comandos de "antes" se
% envian en la misma conexion, justo antes de capturar.
% Ejemplos:
%   [x, fs] = esp32_captura("COM4", 1, "P7d_silencio");
%   [x, fs] = esp32_captura("COM4", 1, "P7_fs16k", "fs 16000");
%   [x, fs] = esp32_captura("COM4", 1, "tono_por_aire", "tono 1000 -12");
if nargin < 3, nombre = "captura"; end
if nargin < 4, antes = strings(0); end
s = serialport(puerto, 921600, "Timeout", 60);
configureTerminator(s, "LF");
pause(2); flush(s);                             % abrir el puerto puede reiniciar el ESP32
for k = 1:numel(antes)
    writeline(s, antes(k));
    pause(0.3);
end
if ~isempty(antes), pause(0.5); flush(s); end   % descartar las respuestas y dejar asentar el filtro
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
