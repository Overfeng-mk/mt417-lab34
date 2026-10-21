function [bits, r] = contar_bits(ix, bt, cfg)
% Bits de Huffman (parte 3) de un granulo cuantificado. ix: valores absolutos en orden de flujo.
% Devuelve la division en regiones y las tablas elegidas en r.
if max(ix) > 8206                       % valor mayor que el maximo codificable (15 + 2^13 - 1)
    bits = inf; r = []; return;
end
r = regiones_huffman(ix, bt, cfg);
if bt == 0
    lims = [0 r.a1; r.a1 r.a2; r.a2 2*r.big];
else
    lims = [0 r.a1; r.a1 2*r.big];
end
r.tablas = zeros(1, size(lims, 1));
bits = 0;
for k = 1:size(lims, 1)
    [r.tablas(k), b] = elegir_tabla(ix(lims(k,1)+1 : lims(k,2)), cfg.H);
    bits = bits + b;
end
% Zona count1: cuartetos de valores 0/1, tabla A (32) o B (33)
r.count1table = 0;
if r.count1_fin > 2*r.big
    q = reshape(ix(2*r.big+1 : r.count1_fin), 4, []).';
    idx = q(:,1)*8 + q(:,2)*4 + q(:,3)*2 + q(:,4);
    nz = sum(q(:) > 0);
    bA = sum(cfg.H(33).len(idx+1)) + nz;
    bB = 4*size(q, 1) + nz;
    if bB < bA, r.count1table = 1; end
    bits = bits + min(bA, bB);
end
end
