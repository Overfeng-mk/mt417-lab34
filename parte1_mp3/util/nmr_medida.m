function [nmrTotal, nmrGranulo, pctSobre, nmrMediana] = nmr_medida(x, y, fs)
% NMR medida de forma independiente del codificador: x original e y decodificada ya alineadas.
% Ambas pasan por el banco polifasico, la MDCT hibrida y las mariposas, con el tipo de bloque que decide
% el modelo psicoacustico II sobre x (asi la medida no depende del codec: sirve igual para LAME).
% El umbral sale del mismo modelo aplicado a x (xmin por banda de factores de escala), sin bajar del umbral
% absoluto de audicion (Terhardt, con un seno de plena escala = 96 dB SPL) ni del ruido de 16 bits: el
% umbral absoluto de la referencia es casi nulo y sin esto un paso-bajo sobre 16 kHz (LAME) saldria audible.
% Por granulo: NMR = media sobre las bandas de (energia media del error en la banda) / xmin.
% nmrTotal: 10 log10 de la media sobre granulos activos (dB). nmrMediana: mediana de la NMR por granulo (dB).
% pctSobre: % de bandas con NMR > 0 dB.
cfg = mp3_config(fs, 128);
[pisoL, pisoS] = umbral_absoluto(cfg, fs);
stx = mp3_state_init(cfg); ste = stx;
e = y(:) - x(:); x = x(:);
G = floor(numel(x)/576);
r = nan(1, G); sobre = zeros(1, G); total = zeros(1, G); ex = zeros(1, G);
for g = 1:G
    idx = (g-1)*576 + (1:576);
    [S, stx] = polyphase_analysis(x(idx), stx, cfg);
    [psy, stx] = psymodel2(x(idx), stx, cfg);
    bt = psy.blockType;
    [xr, stx] = hybrid_mdct(S, bt, stx, cfg);
    xr = alias_reduction(xr, bt, cfg);
    [Se, ste] = polyphase_analysis(e(idx), ste, cfg);
    [xe, ste] = hybrid_mdct(Se, bt, ste, cfg);
    xe = alias_reduction(xe, bt, cfg);
    if g < 3, continue; end                            % arranque de las memorias
    xmin = calc_xmin(xr, psy, cfg);
    if bt == 2, xmin = max(xmin, pisoS); else, xmin = max(xmin, pisoL); end
    if bt == 2
        d = zeros(12, 3);
        for b = 1:12
            f = cfg.sfb_s(b) : cfg.sfb_s(b+1)-1;
            for l = 0:2
                d(b, l+1) = mean(xe(3*f + l + 1).^2);
            end
        end
    else
        d = accumarray(cfg.banda_l, xe.^2, [22 1], @mean); d = d(1:21);
    end
    q = d(:) ./ xmin(:);
    ex(g) = sum(xr.^2);
    r(g) = mean(q);
    sobre(g) = sum(q > 1); total(g) = numel(q);
end
% granulos activos: energia a menos de 50 dB del granulo mas fuerte
activos = ex > max(ex) * 1e-5 & ~isnan(r);
nmrTotal = 10*log10(mean(r(activos)));
nmrGranulo = nan(1, G);
nmrGranulo(activos) = 10*log10(r(activos));
nmrMediana = median(nmrGranulo(activos));
pctSobre = 100 * sum(sobre(activos)) / sum(total(activos));
end

function [pL, pS] = umbral_absoluto(cfg, fs)
% Umbral absoluto por coeficiente en el dominio de xr, para bandas largas (21x1) y cortas (12x3).
% Calibracion: energia por granulo de un seno de amplitud 1 (plena escala = 96 dB SPL) a 1 kHz.
ath = @(fk) 3.64*max(fk, 0.02).^-0.8 - 6.5*exp(-0.6*(fk - 3.3).^2) + 1e-3*fk.^4;   % Terhardt, dB SPL
st = mp3_state_init(cfg); t = (0:576*12-1)'/fs; s = sin(2*pi*1000*t); E = []; R = [];
r = RandStream('mt19937ar', 'Seed', 0); w = randn(r, 576*12, 1) * 2^-15 / sqrt(12); stw = st;
for g = 1:12
    idx = (g-1)*576 + (1:576);
    [S, st] = polyphase_analysis(s(idx), st, cfg); [xr, st] = hybrid_mdct(S, 0, st, cfg);
    [Sw, stw] = polyphase_analysis(w(idx), stw, cfg); [xw, stw] = hybrid_mdct(Sw, 0, stw, cfg);
    if g > 3, E(end+1) = sum(xr.^2); R(end+1) = mean(xw.^2); end %#ok<AGROW>
end
E = mean(E); ruido16 = mean(R);
pL = zeros(21, 1);
for b = 1:21
    fk = (cfg.sfb_l(b) : cfg.sfb_l(b+1)-1) * fs / 1152 / 1000;
    pL(b) = max(E * 10^((min(ath(fk)) - 96)/10) / numel(fk), ruido16);
end
pS = zeros(12, 1);
for b = 1:12
    fk = (cfg.sfb_s(b) : cfg.sfb_s(b+1)-1) * fs / 384 / 1000;
    pS(b) = max(E * 10^((min(ath(fk)) - 96)/10) / numel(fk) / 3, ruido16);
end
pS = repmat(pS, 1, 3);
end
