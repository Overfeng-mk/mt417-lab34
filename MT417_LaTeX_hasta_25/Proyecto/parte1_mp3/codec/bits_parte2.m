function [sc, bits] = bits_parte2(gi, cfg, scfsi)
% Bits de los factores de escala (parte 2) y el scalefac_compress mas economico que los admite.
% scfsi (opcional, solo granulo 2 de bloques largos): grupos de bandas que no se transmiten.
if nargin < 3, scfsi = [0 0 0 0]; end
if gi.bt == 2
    m1 = max(max(gi.sf(1:6,:))); m2 = max(max(gi.sf(7:12,:)));
    n1 = 18; n2 = 18;
else
    enviar = true(21, 1);
    for k = 1:4
        if scfsi(k)
            enviar(cfg.scfsiBandas(k,1)+1 : cfg.scfsiBandas(k,2)) = false;
        end
    end
    g1 = find(enviar(1:11)); g2 = 11 + find(enviar(12:21));
    m1 = max([0; gi.sf(g1)]); m2 = max([0; gi.sf(g2)]);
    n1 = numel(g1); n2 = numel(g2);
end
sc = -1; bits = inf;
for k = 1:16
    if m1 < 2^cfg.slen1(k) && m2 < 2^cfg.slen2(k)
        b = n1*cfg.slen1(k) + n2*cfg.slen2(k);
        if b < bits, bits = b; sc = k - 1; end
    end
end
end
