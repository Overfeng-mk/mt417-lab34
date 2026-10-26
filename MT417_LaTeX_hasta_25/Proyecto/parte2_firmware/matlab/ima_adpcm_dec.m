function y = ima_adpcm_dec(bloques, n)
% Decodificador IMA ADPCM: bloques 256 x B (uint8) -> y int16 (n muestras si se indica).
[paso, ajuste] = ima_tablas();
B = size(bloques, 2);
y = zeros(505*B, 1);
for b = 1:B
    blq = bloques(:, b);
    pred = double(typecast(uint8(blq(1:2)), 'int16'));
    indice = double(blq(3));
    datos = double(blq(5:256));
    codigos = zeros(504, 1);
    codigos(1:2:end) = mod(datos, 16); codigos(2:2:end) = floor(datos/16);
    k = (b-1)*505 + 1;
    y(k) = pred;
    for i = 1:504
        c = codigos(i);
        vp = floor((2*mod(c, 8) + 1) * paso(indice+1) / 8);           % ec. (11)
        if c >= 8, pred = pred - vp; else, pred = pred + vp; end
        pred = max(-32768, min(32767, pred));
        indice = max(0, min(88, indice + ajuste(mod(c, 8) + 1)));
        y(k + i) = pred;
    end
end
if nargin > 1, y = y(1:n); end
y = int16(y);
end
