function H = cargar_huffman()
% Carga las 34 tablas de Huffman del Layer III (tabla B.7 de la norma).
% H(t+1) corresponde a la tabla t. Campos:
%   xlen, ylen, linbits
%   x, y (o vwxy), hlen, hcod : filas tal como estan en el archivo
%   len : 16x16 (tablas 0-31) o 16x1 (tablas 32-33), longitud del codigo de cada valor
%   cod : celda del mismo tamano con el codigo como texto de '0' y '1'
dt = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'tablas', 'huffman');
ind = load(fullfile(dt, 'indice.txt'));
H = struct('xlen', {}, 'ylen', {}, 'linbits', {}, 'x', {}, 'y', {}, 'vwxy', {}, ...
           'hlen', {}, 'hcod', {}, 'len', {}, 'cod', {});
for r = 1:size(ind, 1)
    t = ind(r,1); ref = ind(r,5);
    H(t+1).xlen = ind(r,2);
    H(t+1).ylen = ind(r,3);
    H(t+1).linbits = ind(r,4);
    archivo = fullfile(dt, sprintf('tabla_%02d.txt', ref));
    if t >= 32
        H(t+1).len = zeros(16, 1); H(t+1).cod = repmat({''}, 16, 1);
    else
        H(t+1).len = zeros(16, 16); H(t+1).cod = repmat({''}, 16, 16);
    end
    if ~isfile(archivo), continue; end          % tablas 0, 4 y 14 no tienen codigos
    if t >= 32
        T = readtable(archivo, 'Delimiter', ',', 'Format', '%f%f%s');
        H(t+1).vwxy = T.vwxy;
        for k = 1:height(T)
            H(t+1).len(T.vwxy(k)+1) = T.hlen(k);
            H(t+1).cod{T.vwxy(k)+1} = T.hcod{k};
        end
    else
        T = readtable(archivo, 'Delimiter', ',', 'Format', '%f%f%f%s');
        H(t+1).x = T.x;
        H(t+1).y = T.y;
        for k = 1:height(T)
            H(t+1).len(T.x(k)+1, T.y(k)+1) = T.hlen(k);
            H(t+1).cod{T.x(k)+1, T.y(k)+1} = T.hcod{k};
        end
    end
    H(t+1).hlen = T.hlen;
    H(t+1).hcod = T.hcod;
end
end
