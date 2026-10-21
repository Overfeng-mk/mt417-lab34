function xmin = calc_xmin(xr, psy, cfg)
% Distorsion admisible por banda de factores de escala: xmin = ratio * energia / ancho.
% Bloques largos: xmin es 21x1. Bloques cortos: 12x3 (una columna por ventana).
if psy.blockType == 2
    xmin = zeros(12, 3);
    for sfb = 1:12
        a = cfg.sfb_s(sfb); b = cfg.sfb_s(sfb+1);
        f = a:b-1;                              % frecuencia corta 0..191
        for l = 0:2
            k = 18*floor(f/6) + 3*mod(f,6) + l + 1; % posicion en xr (6 lineas por subbanda)
            xmin(sfb, l+1) = psy.ratio_s(sfb, l+1) * sum(xr(k).^2) / (b - a);
        end
    end
else
    xmin = zeros(21, 1);
    for sfb = 1:21
        k = cfg.sfb_l(sfb)+1 : cfg.sfb_l(sfb+1);
        xmin(sfb) = psy.ratio_l(sfb) * sum(xr(k).^2) / numel(k);
    end
end
end
