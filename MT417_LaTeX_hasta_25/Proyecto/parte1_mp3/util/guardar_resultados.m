function guardar_resultados(nombre, campos)
% Escribe los numeros clave de un problema en /datos/resultados/<nombre>.txt
% campos: cell de pares {'descripcion (unidad)', valor; ...}
% Las lineas que empiezan con % son la cabecera: script que genero el archivo, fecha y version de MATLAB.
% Las condiciones de cada prueba (senal, tasa, fs) van en la descripcion de cada campo.
r = rutas();
pila = dbstack(1);
if isempty(pila), origen = 'linea de comandos'; else, origen = pila(1).file; end
fid = fopen(fullfile(r.resultados, [nombre '.txt']), 'w');
fprintf(fid, '%% %s\n%% Generado por %s el %s con MATLAB %s\n', nombre, origen, ...
    char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm')), version);
for k = 1:size(campos, 1)
    v = campos{k,2};
    if ~ischar(v) && ~isstring(v)
        v = num2str(v, 6);
    end
    fprintf(fid, '%s: %s\n', campos{k,1}, v);
    fprintf('%s: %s\n', campos{k,1}, v);
end
fclose(fid);
end
