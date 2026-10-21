function respuesta = esp32_comando(puerto, comando)
% Envia un comando de texto al ESP32 y devuelve la primera linea de respuesta.
% Ejemplo: esp32_comando("COM5", "tono 1000 -12")
s = serialport(puerto, 921600, "Timeout", 5);
configureTerminator(s, "LF");
pause(2); flush(s);                             % abrir el puerto puede reiniciar el ESP32
writeline(s, comando);
respuesta = strtrim(readline(s));
disp(respuesta);
clear s
end
