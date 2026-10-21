% Validacion de las tablas normativas transcritas (ISO/IEC 11172-3)
cfg = mp3_config(44100);
H = cargar_huffman();

% Ventanas del banco polifasico
h = cfg.C .* (-1).^floor((0:511)'/64);           % prototipo h[n]
ok(numel(cfg.C) == 512, 'C[i] tiene 512 coeficientes');
ok(max(abs(h(2:end) - flipud(h(2:end)))) < 1e-12, 'h[n] es simetrico: h[n] = h[512-n]');
ok(abs(sum(h) - 2) < 1e-3, sprintf('ganancia en continua de h[n] = %.6f (esperado ~2)', sum(h)));
ok(max(abs(cfg.D - 32*cfg.C)) < 1e-7, 'ventana de sintesis D[i] = 32 C[i]');

% Bandas de factores de escala
ok(cfg.sfb_l(end) == 576 && numel(cfg.sfb_l) == 23 && all(diff(cfg.sfb_l) > 0), 'bandas largas: 22 bandas que cubren 576 lineas');
ok(cfg.sfb_s(end) == 192 && numel(cfg.sfb_s) == 14 && all(diff(cfg.sfb_s) > 0), 'bandas cortas: 13 bandas que cubren 192 lineas');
ok(numel(cfg.pretab) == 21, 'pretab tiene 21 valores');

% Modelo psicoacustico
p = cfg.psy;
ok(numel(p.lineas_l) == 63 && sum(p.lineas_l) <= 513, sprintf('63 particiones largas, %d lineas cubiertas', sum(p.lineas_l)));
ok(numel(p.lineas_s) == 39 && sum(p.lineas_s) <= 129, sprintf('39 particiones cortas, %d lineas cubiertas', sum(p.lineas_s)));
ok(all(diff(p.bval_l) > 0) && all(diff(p.bval_s) > 0), 'bval crece con el indice de particion');
ok(all(abs(p.w1_l(2:end) + p.w2_l(1:end-1) - 1) < 0.01), 'pesos w1/w2 consistentes entre bandas largas');

% Huffman
for t = 0:33
    if isempty(H(t+1).hcod), continue; end
    c = H(t+1).hcod;
    largo_ok = all(cellfun(@numel, c) == H(t+1).hlen);
    kraft = sum(2.^(-H(t+1).hlen));
    prefijo = false;
    for a = 1:numel(c)
        prefijo = prefijo || any(strncmp(c(a), c([1:a-1 a+1:end]), numel(c{a})));
    end
    ok(largo_ok && abs(kraft-1) < 1e-12 && ~prefijo, ...
       sprintf('tabla Huffman %2d: %3d codigos, Kraft = %.4f, sin prefijos repetidos', t, numel(c), kraft));
end

function ok(c, txt)
if c, s = ' OK '; else, s = 'FALLA'; end
fprintf('[%s] %s\n', s, txt);
end
