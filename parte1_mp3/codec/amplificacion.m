function amp = amplificacion(gi, cfg)
% Exponente de amplificacion de cada valor del flujo (en potencias de 2 sobre la amplitud):
% amp = sfm*(scalefac + preflag*pretab), con sfm = 0.5 (scalefac_scale = 0) o 1 (scalefac_scale = 1).
% La ultima banda (21 en largos, 12 en cortos) no tiene factor de escala.
sfm = 0.5 + 0.5*gi.sfs;
if gi.bt == 2
    sf = [gi.sf; zeros(1, 3)];                                    % 13 x 3
    amp = sfm * sf(sub2ind([13 3], cfg.banda_s, cfg.vent_s));
else
    sf = [gi.sf + gi.preflag*cfg.pretab; 0];                      % 22 x 1
    amp = sfm * sf(cfg.banda_l);
end
end
