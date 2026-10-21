function r = regiones_huffman(ix, bt, cfg)
% Divide el espectro cuantificado (valores absolutos, orden de flujo) en big_values, count1 y ceros,
% y subdivide big_values en regiones de Huffman.
% r.big: pares en big_values; r.count1_fin: fin de la zona count1 (numero de coeficientes)
% r.a1, r.a2: fin de las regiones 0 y 1 (numero de coeficientes); r.r0, r.r1: region0/1_count
i = 576;
while i > 1 && ix(i) == 0 && ix(i-1) == 0
    i = i - 2;
end
r.count1_fin = i;
while i > 3 && all(ix(i-3:i) <= 1)
    i = i - 4;
end
r.big = i/2;
if bt ~= 0
    % ventanas conmutadas: region 0 hasta la linea 36 y una sola region mas
    a1 = 36; a2 = 576; r.r0 = 0; r.r1 = 0;
else
    bigv = 2*r.big;
    n = 0;
    while cfg.sfb_l(n+1) < bigv, n = n + 1; end
    t = cfg.subdv(n+1, 1);
    while t > 0 && cfg.sfb_l(t+2) > bigv, t = t - 1; end
    r.r0 = t; a1 = cfg.sfb_l(r.r0+2);
    t = cfg.subdv(n+1, 2);
    while t > 0 && cfg.sfb_l(r.r0+t+3) > bigv, t = t - 1; end
    r.r1 = t; a2 = cfg.sfb_l(r.r0+r.r1+3);
end
r.a1 = min(a1, 2*r.big);
r.a2 = min(a2, 2*r.big);
end
