function [y, st] = polyphase_synthesis(S, st, cfg)
% Banco polifasico de sintesis de la norma.
% S: 18 x 32 muestras de subbanda. y: 576 muestras reconstruidas.
% st.V: memoria de 1024 posiciones.
y = zeros(576, 1);
idx = [(0:31)'; (96:127)'];                      % posiciones de V que van a U
for t = 1:18
    st.V = [cfg.N * S(t,:).'; st.V(1:960)];
    U = zeros(512, 1);
    for i = 0:7
        U(64*i + (1:64)) = st.V(128*i + 1 + idx);
    end
    W = U .* cfg.D;
    y((t-1)*32 + (1:32)) = sum(reshape(W, 32, 16), 2);
end
end
