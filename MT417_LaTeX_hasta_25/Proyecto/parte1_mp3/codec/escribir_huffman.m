function s = escribir_huffman(gi, cfg)
% Codigos de Huffman de un granulo (parte 3) como texto de '0' y '1'.
% Por cada par: codigo, linbits de x, signo de x, linbits de y, signo de y.
H = cfg.H; r = gi.r; ixs = gi.ixs; v = abs(ixs);
if gi.bt == 0
    lims = [0 r.a1; r.a1 r.a2; r.a2 2*r.big];
else
    lims = [0 r.a1; r.a1 2*r.big];
end
partes = cell(1, 1200); n = 0;
for k = 1:size(lims, 1)
    t = r.tablas(k);
    if t == 0, continue; end
    h = H(t+1); lin = h.linbits;
    for i = lims(k,1)+1 : 2 : lims(k,2)
        x = v(i); y = v(i+1);
        if lin > 0
            n = n + 1; partes{n} = h.cod{min(x,15)+1, min(y,15)+1};
            if x >= 15, n = n + 1; partes{n} = dec2bin(x - 15, lin); end
            if x > 0, n = n + 1; partes{n} = signo(ixs(i)); end
            if y >= 15, n = n + 1; partes{n} = dec2bin(y - 15, lin); end
            if y > 0, n = n + 1; partes{n} = signo(ixs(i+1)); end
        else
            n = n + 1; partes{n} = h.cod{x+1, y+1};
            if x > 0, n = n + 1; partes{n} = signo(ixs(i)); end
            if y > 0, n = n + 1; partes{n} = signo(ixs(i+1)); end
        end
    end
end
h = H(33 + r.count1table);
for i = 2*r.big+1 : 4 : r.count1_fin
    q = v(i:i+3);
    n = n + 1; partes{n} = h.cod{q(1)*8 + q(2)*4 + q(3)*2 + q(4) + 1};
    for j = 0:3
        if q(j+1) > 0, n = n + 1; partes{n} = signo(ixs(i+j)); end
    end
end
s = [partes{1:n}];
if isempty(s), s = ''; end
end

function c = signo(v)
if v < 0, c = '1'; else, c = '0'; end
end
