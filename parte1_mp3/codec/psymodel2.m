function [psy, st] = psymodel2(x, st, cfg)
% Modelo psicoacustico II del Layer III (ISO/IEC 11172-3, anexo D).
% x: 576 muestras nuevas. El resultado corresponde al granulo ANTERIOR,
% porque para decidir la ventana de inicio hay que conocer el granulo siguiente.
% psy.blockType: 0 larga, 1 inicio, 2 corta, 3 parada
% psy.ratio_l (21x1) y psy.ratio_s (12x3): umbral/energia por banda de factores de escala
p = cfg.psy;
nl = numel(p.lineas_l);

% Ventana de 1344 muestras: 768 previas + 576 nuevas (escala de 16 bits como la norma)
buf = [st.psy.buf; 32768*x(:)];
st.psy.buf = buf(end-767:end);

% FFT larga de 1024 puntos
X = fft(p.hann_l .* buf(1:1024));
X = X(1:513);
energia = max(abs(X).^2, 0.0005);
fase = angle(X);

% FFT cortas de 256 puntos (tres bloques desplazados 128 muestras)
energia_s = zeros(129, 3); fase_s = zeros(129, 3);
for sb = 1:3
    k0 = 128*(sb+1);
    Xs = fft(p.hann_s .* buf(k0 + (1:256)));
    energia_s(:,sb) = abs(Xs(1:129)).^2;
    fase_s(:,sb) = angle(Xs(1:129));
end

% Impredictibilidad (ec. 4)
c = 0.4*ones(513, 1);
r = sqrt(energia);
rp = 2*st.psy.r(:,1) - st.psy.r(:,2);
fp = 2*st.psy.f(:,1) - st.psy.f(:,2);
cl = imprevisibilidad(r, fase, rp, fp);
c(1:6) = cl(1:6);                                   % lineas 0-5: FFT larga
for j = 6:4:202                                     % lineas 6-205: FFT cortas
    k = floor((j+2)/4) + 1;                         % linea de la FFT corta equivalente
    rp_s = 2*sqrt(energia_s(k,2)) - sqrt(energia_s(k,1));   % prediccion del bloque 3
    fp_s = 2*fase_s(k,2) - fase_s(k,1);                     % a partir de los bloques 1 y 2
    c(j+1:j+4) = imprevisibilidad(sqrt(energia_s(k,3)), fase_s(k,3), rp_s, fp_s);
end
st.psy.r = [r st.psy.r(:,1)];
st.psy.f = [fase st.psy.f(:,1)];

% Energia e impredictibilidad por particion
eb = zeros(nl, 1); cb = zeros(nl, 1);
for j = 1:513
    b = p.part_l(j);
    if b > 0
        eb(b) = eb(b) + energia(j);
        cb(b) = cb(b) + c(j)*energia(j);
    end
end

% Dispersion, tonalidad y SNR exigida
ecb = p.s3_l * eb;
ctb = p.s3_l * cb;
cbb = max(ctb ./ max(ecb, eps), 0.01);
tb = min(1, max(0, -0.299 - 0.43*log(cbb)));
SNR = max(p.minval, 29*tb + 6*(1 - tb));

% Umbral por particion con renormalizacion, control de pre-eco y umbral absoluto
nb = ecb .* p.norm_l .* 10.^(-SNR/10);
thr = max(p.qthr_l, min(nb, min(2*st.psy.nb1, 16*st.psy.nb2)));
st.psy.nb2 = st.psy.nb1;
st.psy.nb1 = nb;

% Entropia perceptual (ec. 5)
pe = -sum(p.lineas_l .* min(0, log((thr + 1) ./ (eb + 1))));

% Paso a bandas de factores de escala (bloques largos)
ratio_l = a_bandas(eb, thr, p.bu_l, p.bo_l, p.w1_l, p.w2_l);

% Bloques cortos: umbral para cada uno de los tres bloques
ratio_s = zeros(numel(p.bu_s), 3);
for sb = 1:3
    ebs = accumarray(p.part_s(p.part_s > 0), energia_s(p.part_s > 0, sb), [numel(p.lineas_s) 1]);
    nbs = (p.s3_s * ebs) .* p.norm_s .* 10.^(p.SNR_s/10);
    thrs = max(p.qthr_s, nbs);
    ratio_s(:,sb) = a_bandas(ebs, thrs, p.bu_s, p.bo_s, p.w1_s, p.w2_s);
end

% Maquina de estados de conmutacion de ventanas
ataque = pe >= p.pe_umbral;
anterior = st.psy.tipoAnt;
if ataque
    tipo = 2;
    if anterior == 0, anterior = 1; end            % larga -> inicio
    if anterior == 3, anterior = 2; end            % parada -> corta
else
    if anterior == 2, tipo = 3; else, tipo = 0; end
end
st.psy.tipoAnt = tipo;

actual = struct('ratio_l', ratio_l, 'ratio_s', ratio_s, 'pe', pe, 'energia', energia, ...
    'c', c, 'eb', eb, 'thr', thr, 'tb', tb, 'SNR', SNR, 'blockType', 0);
if isempty(st.psy.pendiente)
    psy = actual;                                   % primer granulo: no hay anterior
else
    psy = st.psy.pendiente;
end
psy.blockType = anterior;
st.psy.pendiente = actual;
end

function c = imprevisibilidad(r, f, rp, fp)
num = sqrt((r.*cos(f) - rp.*cos(fp)).^2 + (r.*sin(f) - rp.*sin(fp)).^2);
den = r + abs(rp);
c = zeros(size(r));
c(den ~= 0) = num(den ~= 0) ./ den(den ~= 0);
end

function ratio = a_bandas(eb, thr, bu, bo, w1, w2)
ratio = zeros(numel(bu), 1);
for s = 1:numel(bu)
    en = w1(s)*eb(bu(s)) + w2(s)*eb(bo(s)) + sum(eb(bu(s)+1:bo(s)-1));
    th = w1(s)*thr(bu(s)) + w2(s)*thr(bo(s)) + sum(thr(bu(s)+1:bo(s)-1));
    if en > 0, ratio(s) = th/en; end
end
end
