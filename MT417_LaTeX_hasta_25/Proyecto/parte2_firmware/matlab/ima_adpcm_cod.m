function bloques = ima_adpcm_cod(x)
% Codificador IMA ADPCM mono con bloques de nBlockAlign = 256 bytes (formato de Microsoft, wFormatTag 0x0011).
% x: muestras int16 (o double en [-1, 1)). bloques: matriz 256 x B de uint8, una columna por bloque.
% Cada bloque: muestra inicial (int16), indice del paso al empezar el bloque (uint8), 0, y 252 bytes con
% 504 codigos de 4 bits (primero el nibble bajo). Muestras por bloque: 1 + 504 = 505.
[paso, ajuste] = ima_tablas();
if ~isinteger(x), x = int16(max(-32768, min(32767, round(double(x)*32768)))); end
x = double(x(:));
B = ceil(numel(x)/505);
x(end+1 : B*505) = 0;
bloques = zeros(256, B, 'uint8');
indice = 0;
for b = 1:B
    m = x((b-1)*505 + (1:505));
    pred = m(1);                                    % la muestra inicial va sin codificar en la cabecera
    bloques(1:2, b) = typecast(int16(pred), 'uint8');
    bloques(3, b) = indice;
    codigos = zeros(504, 1);
    for n = 1:504
        dif = m(n+1) - pred;
        c = 0;
        if dif < 0, c = 8; dif = -dif; end
        q = paso(indice+1);
        if dif >= q, c = c + 4; dif = dif - q; end
        q = floor(q/2);
        if dif >= q, c = c + 2; dif = dif - q; end
        q = floor(q/2);
        if dif >= q, c = c + 1; end
        vp = floor((2*mod(c, 8) + 1) * paso(indice+1) / 8);           % ec. (11)
        if c >= 8, pred = pred - vp; else, pred = pred + vp; end      % ec. (11): misma reconstruccion que el decodificador
        pred = max(-32768, min(32767, pred));
        indice = max(0, min(88, indice + ajuste(mod(c, 8) + 1)));
        codigos(n) = c;
    end
    bloques(5:256, b) = uint8(codigos(1:2:end) + 16*codigos(2:2:end));
end
end
