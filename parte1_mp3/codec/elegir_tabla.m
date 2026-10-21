function [t, bits] = elegir_tabla(v, H)
% Elige la tabla de Huffman que codifica los pares de v (valores absolutos) con menos bits.
t = 0; bits = 0;
if isempty(v), return; end
mx = max(v);
if mx == 0, return; end
xv = v(1:2:end); yv = v(2:2:end);
if mx < 15
    cand = [1 2 3 5 6 7 8 9 10 11 12 13 15];
    cand = cand([H(cand+1).xlen] > mx);
else
    % una tabla de cada familia con escape: la de menos linbits que alcance el maximo
    cand = [];
    familias = {16:23, 24:31};
    for f = 1:2
        for tt = familias{f}
            if 15 + 2^H(tt+1).linbits - 1 >= mx
                cand(end+1) = tt; %#ok<AGROW>
                break;
            end
        end
    end
end
bits = inf;
for tt = cand
    b = bits_tabla(xv, yv, H(tt+1));
    if b < bits
        bits = b; t = tt;
    end
end
end

function b = bits_tabla(xv, yv, h)
% Bits de los pares (x, y): codigo + linbits de los escapes + un bit de signo por valor no nulo
if h.linbits > 0
    xs = min(xv, 15); ys = min(yv, 15);
    b = sum(h.len(sub2ind([16 16], xs+1, ys+1))) + sum(xv > 0) + sum(yv > 0) ...
        + h.linbits*(sum(xv >= 15) + sum(yv >= 15));
else
    b = sum(h.len(sub2ind([16 16], xv+1, yv+1))) + sum(xv > 0) + sum(yv > 0);
end
end
