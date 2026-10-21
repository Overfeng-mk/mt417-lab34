function segs = esp32_capturas(puerto, fs, n, segundos, nombre)
% Varias capturas seguidas a otra fs sin reiniciar el ESP32 (el puerto se abre una sola vez).
% Sirve para el P7(d): sin PSRAM cada captura cabe en ~2 s a 32 kHz (~1.3 s a 48 kHz),
% asi que se graban n tramos y Welch promedia todos.
% Ejemplo: segs = esp32_capturas("COM5", 48000, 8, 1.3, "P7d_silencio_48k");
s = serialport(puerto, 921600, "Timeout", 60);
configureTerminator(s, "LF");
pause(2); flush(s);                             % abrir el puerto puede reiniciar el ESP32
writeline(s, sprintf("fs %d", fs));
disp(esperar(s, "OK fs"));
dirMed = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'datos', 'mediciones');
if ~exist(dirMed, 'dir'), mkdir(dirMed); end
segs = cell(1, n);
for k = 1:n
    writeline(s, sprintf("captura %g", segundos));
    linea = esperar(s, "DATOS");
    v = sscanf(char(linea), 'DATOS %d %d');
    x = double(read(s, v(1), "int16")).' / 32768;
    readline(s);
    if strtrim(readline(s)) ~= "FIN", warning('Captura %d sin FIN', k); end
    segs{k} = x;
    audiowrite(fullfile(dirMed, sprintf('%s_%02d.wav', nombre, k)), x, v(2), 'BitsPerSample', 16);
    fprintf('Tramo %d de %d: %d muestras a %d Hz\n', k, n, v(1), v(2));
end
writeline(s, "fs 32000");                      % vuelve a la fs de operacion del contrato
disp(esperar(s, "OK fs"));
clear s
end

function linea = esperar(s, prefijo)
linea = "";
while ~startsWith(linea, prefijo)
    linea = strtrim(readline(s));
end
end
