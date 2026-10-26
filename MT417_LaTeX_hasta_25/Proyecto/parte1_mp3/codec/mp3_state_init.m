function st = mp3_state_init(cfg)
% Estado inicial del codificador y del decodificador.
st.fifo = zeros(512, 1);            % FIFO del banco de analisis (P1)
st.V = zeros(1024, 1);              % memoria del banco de sintesis (P1)

% Modelo psicoacustico II (P2)
nl = numel(cfg.psy.lineas_l);
st.psy.buf = zeros(768, 1);         % 768 muestras previas (la FFT larga va centrada en el granulo)
st.psy.r = zeros(513, 2);           % magnitudes de los dos granulos previos
st.psy.f = zeros(513, 2);           % fases de los dos granulos previos
st.psy.nb1 = inf(nl, 1);           % umbral del granulo anterior (inf: sin control de pre-eco al inicio)
st.psy.nb2 = inf(nl, 1);           % umbral de hace dos granulos
st.psy.tipoAnt = 0;                 % tipo de bloque pendiente de decidir
st.psy.pendiente = [];              % resultado del granulo anterior (se entrega con un granulo de retardo)

% MDCT hibrida (P3)
st.mdct.S1 = zeros(18, 32);         % subbandas del granulo anterior
st.mdct.S2 = zeros(18, 32);         % subbandas de hace dos granulos
st.imdct.solape = zeros(18, 32);    % mitad final de la IMDCT anterior (solapamiento y suma)
end
