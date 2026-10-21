function gi = outer_loop(xr, xmin, bt, max_bits, cfg, maxIter)
% Lazo externo del Layer III (P4c): amplifica con factores de escala las bandas cuyo ruido
% supera la distorsion admisible xmin, llamando cada vez al lazo interno.
% Paradas de la norma: (1) ninguna banda supera xmin, (2) todas las bandas ya fueron
% amplificadas, (3) un factor de escala sale del rango transmisible.
if nargin < 6, maxIter = 40; end
if bt == 2
    xs = xr(cfg.orden_corto);                   % orden de transmision de bloques cortos
    sf0 = zeros(12, 3); lim = repmat([15*ones(6,1); 7*ones(6,1)], 1, 3);
else
    xs = xr;
    sf0 = zeros(21, 1); lim = [15*ones(11,1); 7*ones(10,1)];
end
xa = abs(xs);
gi = struct('bt', bt, 'sfs', 0, 'preflag', 0, 'sf', sf0);
mejor = [];
motivo = 'limite de iteraciones'; iterInner = 0;
for it = 1:maxIter
    [sc, p2] = bits_parte2(gi, cfg);
    amp = amplificacion(gi, cfg);
    q = inner_loop(xa, amp, bt, max_bits - p2, cfg);
    iterInner = iterInner + q.iter;
    [d, over] = distorsion(xa, q.ix, q.gg, amp, xmin, bt, cfg);
    nover = sum(over(:));
    ruido = sum(d(over) ./ max(xmin(over), 1e-30));
    if it == 1, d0 = d; nover0 = nover; end    % ruido sin amplificar (para la figura del P4c)
    if isempty(mejor) || nover < mejor.nover || (nover == mejor.nover && ruido < mejor.ruido)
        mejor = gi;
        mejor.gg = q.gg; mejor.ix = q.ix; mejor.bits3 = q.bits; mejor.r = q.r;
        mejor.sc = sc; mejor.p2 = p2; mejor.nover = nover; mejor.ruido = ruido; mejor.d = d;
    end
    if nover == 0
        motivo = 'ninguna banda supera xmin'; break;
    end
    % preenfasis: si en la primera vuelta todas las bandas altas superan xmin
    if bt ~= 2 && it == 1 && all(over(12:21)) && ~gi.preflag
        gi.preflag = 1;
        continue;
    end
    gi.sf = gi.sf + over;                       % amplifica las bandas con demasiado ruido
    if all(gi.sf(:) > 0)
        motivo = 'todas las bandas amplificadas'; break;
    end
    if any(gi.sf(:) > lim(:)) && ~gi.sfs
        gi.sfs = 1;                             % scalefac_scale = 1: paso de amplificacion doble
        gi.sf = ceil(gi.sf/2);
    end
    if any(gi.sf(:) > lim(:))
        motivo = 'factor de escala fuera de rango'; break;
    end
    [~, p2n] = bits_parte2(gi, cfg);
    if p2n >= max_bits
        motivo = 'sin bits para los factores de escala'; break;
    end
end
gi = mejor;
gi.motivo = motivo;
gi.iter = it;
gi.iterInner = iterInner;
gi.part23 = gi.bits3 + gi.p2;
gi.ixs = sign(xs) .* gi.ix;                    % valores con signo, en orden de flujo
gi.max_bits = max_bits;
gi.d0 = d0; gi.nover0 = nover0; gi.xmin = xmin;
end

function [d, over] = distorsion(xa, ix, gg, amp, xmin, bt, cfg)
% Ruido de cuantificacion medio por banda (energia por coeficiente) y bandas que superan xmin
e = (xa - recuantificar(ix, gg, amp)).^2;
if bt == 2
    D = accumarray([cfg.banda_s cfg.vent_s], e, [13 3], @mean);
    d = D(1:12, :);
else
    D = accumarray(cfg.banda_l, e, [22 1], @mean);
    d = D(1:21);
end
over = d > xmin;
end
