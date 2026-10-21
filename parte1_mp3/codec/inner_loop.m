function q = inner_loop(xa, amp, bt, presupuesto, cfg, metodo)
% Lazo interno: menor global_gain (paso mas fino) cuyos bits de Huffman caben en el presupuesto.
% metodo: 'binaria' (por defecto) o 'lineal' (para comparar el numero de iteraciones en P4b).
if nargin < 6, metodo = 'binaria'; end
q = [];
iter = 0;
if strcmp(metodo, 'lineal')
    % desde el paso mas fino hacia arriba hasta que quepa
    for gg = 0:255
        iter = iter + 1;
        ix = cuantificar(xa, gg, amp);
        [bits, r] = contar_bits(ix, bt, cfg);
        if bits <= presupuesto
            q = struct('gg', gg, 'ix', ix, 'bits', bits, 'r', r);
            break;
        end
    end
else
    lo = 0; hi = 255;
    while lo <= hi
        iter = iter + 1;
        gg = floor((lo + hi)/2);
        ix = cuantificar(xa, gg, amp);
        [bits, r] = contar_bits(ix, bt, cfg);
        if bits <= presupuesto
            q = struct('gg', gg, 'ix', ix, 'bits', bits, 'r', r);
            hi = gg - 1;
        else
            lo = gg + 1;
        end
    end
end
if isempty(q)
    gg = 255; ix = cuantificar(xa, gg, amp); [bits, r] = contar_bits(ix, bt, cfg);
    q = struct('gg', gg, 'ix', ix, 'bits', bits, 'r', r);
end
q.iter = iter;
end
