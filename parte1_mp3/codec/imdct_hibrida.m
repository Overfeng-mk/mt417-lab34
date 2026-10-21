function [S, st] = imdct_hibrida(xr, blockType, st, cfg)
% IMDCT con solapamiento y suma, e inversion de frecuencia (lado del decodificador).
% xr: 576 coeficientes. S: 18 x 32 muestras de subbanda listas para la sintesis.
S = zeros(18, 32);
for b = 1:32
    X = xr(18*(b-1) + (1:18));
    if blockType == 2
        y = zeros(36, 1);
        for l = 0:2
            idx = 6*l + 6 + (1:12);
            y(idx) = y(idx) + cfg.win(1:12,3) .* (cfg.cos_s.' * X(l+1:3:18));
        end
    else
        y = cfg.win(:, blockType+1) .* (cfg.cos_l.' * X);
    end
    S(:,b) = y(1:18) + st.imdct.solape(:,b);
    st.imdct.solape(:,b) = y(19:36);
end
S(2:2:18, 2:2:32) = -S(2:2:18, 2:2:32);
end
