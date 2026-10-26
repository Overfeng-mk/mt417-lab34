function [x, fs] = leer_wav(nombre)
% Lee una senal de prueba de /datos/senales (canal izquierdo).
r = rutas();
[x, fs] = audioread(fullfile(r.senales, nombre));
x = x(:,1);
end
