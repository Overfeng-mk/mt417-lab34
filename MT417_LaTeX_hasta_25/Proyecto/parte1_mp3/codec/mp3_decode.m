function [y, fs, info] = mp3_decode(mp3In, wavOut)
% Decodificador MPEG-1 Layer III (mono) propio, en el orden del Problema 5(b):
% sincronizacion, informacion lateral, factores de escala, Huffman, recuantificacion,
% reordenamiento de bloques cortos, reconstruccion de alias, IMDCT con solapamiento y suma,
% inversion de frecuencia y banco polifasico de sintesis.
%   [y, fs] = mp3_decode('musica_128.mp3', 'musica_128_dec.wav')
% mp3In puede ser una ruta o un vector de bytes.
if ischar(mp3In) || isstring(mp3In)
    fid = fopen(mp3In, 'r'); datos = fread(fid, inf, 'uint8=>uint8').'; fclose(fid);
else
    datos = uint8(mp3In(:).');
end
if nargin < 2, wavOut = ''; end
tasas = [0 32 40 48 56 64 80 96 112 128 160 192 224 256 320];
fsTabla = [44100 48000 32000];
cfg = []; pos = 1; reserva = zeros(1, 0, 'uint8');
salida = {}; info.tramas = 0; info.descartadas = 0; info.errores = 0;
sfPrev = zeros(21, 1);
while pos + 3 <= numel(datos)
    cab = bytes_a_bits(datos(pos:pos+3));
    if ~all(cab(1:12)) || cab(13) ~= 1 || ~isequal(cab(14:15), [0 1])
        pos = pos + 1; continue;                % buscar la siguiente palabra de sincronia
    end
    sinCRC = cab(16); bri = bin2num(cab(17:20)); fsi = bin2num(cab(21:22)); padding = cab(23);
    if bri == 0 || bri == 15 || fsi == 3, pos = pos + 1; continue; end
    bitrate = tasas(bri+1); fs = fsTabla(fsi+1);
    if isempty(cfg)
        cfg = mp3_config(fs, bitrate); st = mp3_state_init(cfg);
    end
    bytesTrama = floor(144*bitrate*1000/fs) + padding;
    if pos + bytesTrama - 1 > numel(datos), break; end
    ini = pos + 4 + 2*(1 - sinCRC);             % saltar el CRC si lo hay
    lat = bytes_a_bits(datos(ini : ini+16));
    [mdb, p] = leer(lat, 1, 9);
    p = p + 5;                                  % bits privados
    scfsi = double(lat(p:p+3)); p = p + 4;
    gis = cell(1, 2);
    for g = 1:2
        [gi.part23, p] = leer(lat, p, 12); [gi.big, p] = leer(lat, p, 9);
        [gi.gg, p] = leer(lat, p, 8); [gi.sc, p] = leer(lat, p, 4); [wsf, p] = leer(lat, p, 1);
        if wsf
            [gi.bt, p] = leer(lat, p, 2); p = p + 1;           % mixed_block_flag (no usado)
            [t1, p] = leer(lat, p, 5); [t2, p] = leer(lat, p, 5); gi.tablas = [t1 t2 0];
            gi.sbg = zeros(1, 3);
            for w = 1:3, [gi.sbg(w), p] = leer(lat, p, 3); end
            gi.a1 = 36; gi.a2 = 576;
        else
            gi.bt = 0; gi.tablas = zeros(1, 3);
            for k = 1:3, [gi.tablas(k), p] = leer(lat, p, 5); end
            [r0, p] = leer(lat, p, 4); [r1, p] = leer(lat, p, 3);
            gi.a1 = cfg.sfb_l(r0+2); gi.a2 = cfg.sfb_l(r0+r1+3); gi.sbg = zeros(1, 3);
        end
        [gi.preflag, p] = leer(lat, p, 1); [gi.sfs, p] = leer(lat, p, 1); [gi.c1, p] = leer(lat, p, 1);
        gis{g} = gi;
    end
    md = datos(ini+17 : pos+bytesTrama-1);
    pos = pos + bytesTrama;
    info.tramas = info.tramas + 1;
    if mdb > numel(reserva)
        reserva = [reserva, md]; info.descartadas = info.descartadas + 1; %#ok<AGROW>
        continue;                               % falta la reserva (inicio del archivo)
    end
    buf = [reserva(end-mdb+1:end), md];
    reserva = [reserva, md]; reserva = reserva(max(1, end-511):end);
    bits = [bytes_a_bits(buf), zeros(1, 8192)];   % margen por si un error de bit desplaza la lectura
    p = 1;
    for g = 1:2
        gi = gis{g}; inicio = p;
        s1 = cfg.slen1(gi.sc+1); s2 = cfg.slen2(gi.sc+1);
        % factores de escala
        if gi.bt == 2
            sf = zeros(13, 3);
            for b = 1:12
                if b <= 6, n = s1; else, n = s2; end
                for w = 1:3, [sf(b,w), p] = leer(bits, p, n); end
            end
        else
            sf = zeros(22, 1);
            for k = 1:4
                for b = cfg.scfsiBandas(k,1)+1 : cfg.scfsiBandas(k,2)
                    if g == 2 && scfsi(k)
                        sf(b) = sfPrev(b);
                    else
                        if b <= 11, n = s1; else, n = s2; end
                        [sf(b), p] = leer(bits, p, n);
                    end
                end
            end
            sfPrev = sf(1:21);
        end
        % Huffman (si hay errores de bit, el granulo se reemplaza por silencio)
        fin = inicio + gi.part23;
        try
            [ixs, ~] = huffman_decodificar(bits, p, fin, gi, cfg);
        catch
            ixs = zeros(576, 1); info.errores = info.errores + 1;
        end
        p = fin;
        % recuantificacion, ec. (10)
        sfm = 0.5 + 0.5*gi.sfs;
        if gi.bt == 2
            amp = sfm*sf(sub2ind([13 3], cfg.banda_s, cfg.vent_s)) + 2*gi.sbg(cfg.vent_s).';
        else
            pre = [cfg.pretab; 0];
            amp = sfm*(sf(cfg.banda_l) + gi.preflag*pre(cfg.banda_l));
        end
        xs = recuantificar(ixs, gi.gg, amp);
        % reordenamiento de bloques cortos
        if gi.bt == 2
            xr = zeros(576, 1); xr(cfg.orden_corto) = xs;
        else
            xr = xs;
        end
        xr = alias_reconstruction(xr, gi.bt, cfg);
        [Sg, st] = imdct_hibrida(xr, gi.bt, st, cfg);
        [salida{end+1}, st] = polyphase_synthesis(Sg, st, cfg); %#ok<AGROW>
    end
end
y = vertcat(salida{:});
if ~isempty(wavOut)
    audiowrite(wavOut, max(-1, min(1 - 2^-15, y)), fs, 'BitsPerSample', 16);
end
end

function [ixs, p] = huffman_decodificar(bits, p, fin, gi, cfg)
persistent mapas
if isempty(mapas)
    % un diccionario codigo -> valor por tabla
    mapas = cell(1, 34);
    for t = 0:33
        h = cfg.H(t+1);
        if isempty(h.hcod), continue; end
        if t >= 32
            mapas{t+1} = containers.Map(h.hcod, num2cell(h.vwxy));
        else
            mapas{t+1} = containers.Map(h.hcod, num2cell([h.x h.y], 2));
        end
    end
end
ixs = zeros(576, 1);
big = 2*gi.big;
lims = [0 min(gi.a1, big); min(gi.a1, big) min(gi.a2, big); min(gi.a2, big) big];
for k = 1:3
    t = gi.tablas(k);
    if t == 0 || lims(k,1) >= lims(k,2), continue; end
    mapa = mapas{t+1}; lin = cfg.H(t+1).linbits;
    for i = lims(k,1)+1 : 2 : lims(k,2)
        [v, p] = leer_codigo(bits, p, mapa);
        x = v(1); y = v(2);
        if lin > 0 && x == 15, [e, p] = leer(bits, p, lin); x = x + e; end
        if x > 0 && bits(p), x = -x; end
        if x ~= 0, p = p + 1; end
        if lin > 0 && y == 15, [e, p] = leer(bits, p, lin); y = y + e; end
        if y > 0 && bits(p), y = -y; end
        if y ~= 0, p = p + 1; end
        ixs(i) = x; ixs(i+1) = y;
    end
end
mapa = mapas{33 + gi.c1}; i = big + 1;
while p < fin && i + 3 <= 576
    [v, p] = leer_codigo(bits, p, mapa);
    q = bitget(v, [4 3 2 1]);
    for j = 1:4
        if q(j) && p < fin
            if bits(p), q(j) = -1; end
            p = p + 1;
        end
    end
    ixs(i:i+3) = q;
    i = i + 4;
end
if p > fin && i > big + 1
    ixs(i-4:i-1) = 0;                           % el ultimo cuarteto se paso del final
end
end

function [v, p] = leer_codigo(bits, p, mapa)
c = '';
while true
    c = [c, char('0' + bits(p))]; p = p + 1; %#ok<AGROW>
    if isKey(mapa, c), v = mapa(c); return; end
    if numel(c) > 19, error('Codigo de Huffman no valido'); end
end
end

function [v, p] = leer(bits, p, n)
v = 0;
for k = 1:n
    v = 2*v + double(bits(p)); p = p + 1;
end
end

function b = bytes_a_bits(x)
b = reshape(dec2bin(x, 8).' - '0', 1, []);
end

function v = bin2num(b)
v = sum(double(b) .* 2.^(numel(b)-1:-1:0));
end
