function [S, st] = polyphase_analysis(x, st, cfg)
% Banco polifasico de analisis de la norma (ec. 1).
% x: 576 muestras nuevas (un granulo). S: 18 x 32 muestras de subbanda.
% st.fifo: memoria FIFO X de 512 posiciones (X(1) es la muestra mas reciente).
S = zeros(18, 32);
for t = 1:18
    nuevas = x((t-1)*32 + (1:32));
    st.fifo = [flipud(nuevas(:)); st.fifo(1:480)];
    Z = cfg.C .* st.fifo;
    Y = sum(reshape(Z, 64, 8), 2);
    S(t,:) = (cfg.M * Y).';
end
end
