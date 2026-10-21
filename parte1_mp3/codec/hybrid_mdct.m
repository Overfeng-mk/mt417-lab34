function [xr, st] = hybrid_mdct(S, blockType, st, cfg)
% MDCT hibrida del Layer III (P3).
% S: 18 x 32 subbandas del granulo nuevo. Como el modelo psicoacustico entrega
% su decision con un granulo de retardo, aqui se transforma el par de granulos
% (anterior al anterior, anterior) con el tipo de bloque blockType.
% xr: 576 coeficientes ordenados por subbanda (18 por subbanda). En bloques
% cortos, dentro de cada subbanda el coeficiente m de la ventana l esta en 3m+l.

% Inversion de signo de las muestras impares en las subbandas impares
S(2:2:18, 2:2:32) = -S(2:2:18, 2:2:32);

z = [st.mdct.S2; st.mdct.S1];                   % 36 x 32
xr = zeros(576, 1);
for b = 1:32
    if blockType == 2
        X = zeros(18, 1);
        for l = 0:2
            seg = z(6*l + 6 + (1:12), b);
            X(l+1:3:18) = cfg.cos_s * (cfg.win(1:12,3) .* seg) / 3;
        end
    else
        X = cfg.cos_l * (cfg.win(:, blockType+1) .* z(:,b)) / 9;
    end
    xr(18*(b-1) + (1:18)) = X;
end

st.mdct.S2 = st.mdct.S1;
st.mdct.S1 = S;
end
