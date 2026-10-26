function info = mp3_encode(entrada, mp3Out, bitrate, opciones)
% Codificador MPEG-1 Layer III, mono, tasa constante.
%   info = mp3_encode('musica.wav', 'musica_128.mp3', 128)
%   info = mp3_encode(x, 'salida.mp3', 64, struct('fs', 44100, 'soloLargos', true))
% entrada: ruta de un .wav o vector de muestras (entonces opciones.fs es obligatorio).
% mp3Out: ruta del .mp3 de salida ('' para no escribir archivo).
% opciones.soloLargos: fuerza bloques largos (P3f). info: estadisticas por trama y granulo.
if nargin < 4, opciones = struct(); end
if ~isfield(opciones, 'soloLargos'), opciones.soloLargos = false; end
if ischar(entrada) || isstring(entrada)
    [x, fs] = audioread(entrada); x = x(:,1);
else
    x = entrada(:); fs = opciones.fs;
end
cfg = mp3_config(fs, bitrate);
st = mp3_state_init(cfg);

%% Analisis: banco polifasico, modelo psicoacustico y MDCT hibrida
x = [x; zeros(3*576, 1)];
G = floor(numel(x)/576);
xrs = zeros(576, G-1); psys = cell(1, G-1);
for g = 1:G
    seg = x((g-1)*576 + (1:576));
    [S, st] = polyphase_analysis(seg, st, cfg);
    [psy, st] = psymodel2(seg, st, cfg);
    if opciones.soloLargos, psy.blockType = 0; end
    [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
    xr = alias_reduction(xr, psy.blockType, cfg);
    if g > 1
        xrs(:, g-1) = xr; psys{g-1} = psy;
    end
end
if mod(size(xrs, 2), 2)
    xrs(:, end+1) = 0;
    psys{end+1} = struct('blockType', 0, 'ratio_l', ones(21,1), 'ratio_s', ones(12,3), 'pe', 0);
end

%% Cuantificacion y asignacion de bits con reserva (P4)
nTramas = size(xrs, 2)/2;
promedio = 144*bitrate*1000/fs;           % bytes por trama sin relleno
atraso = 0; resv = 0;
tramas = cell(1, nTramas);
datos = cell(1, nTramas);
info.trama = repmat(struct('padding', 0, 'bytes', 0, 'main_data_begin', 0, 'resv_fin', 0, ...
    'relleno', 0, 'scfsi', [0 0 0 0], 'ahorro_scfsi', 0), 1, nTramas);
info.granulo = repmat(struct('pe', 0, 'bt', 0, 'gg', 0, 'part23', 0, 'max_bits', 0, 'iter', 0, ...
    'iterInner', 0, 'nover', 0, 'motivo', '', 'tablas', [], 'count1table', 0, 'big', 0, ...
    'sfs', 0, 'preflag', 0, 'ix', zeros(576,1), 'xq', zeros(576,1)), 1, 2*nTramas);
for f = 1:nTramas
    if mod(f, 50) == 0, fprintf('  codificando trama %d de %d\n', f, nTramas); end
    % relleno: la trama lleva un byte extra cuando el atraso acumulado lo exige (P5a)
    nb = floor(promedio); atraso = atraso - (promedio - nb); padding = 0;
    if atraso < 0, padding = 1; atraso = atraso + 1; end
    bytes = nb + padding;
    ranura = bytes - 4 - 17;                % bytes de datos principales de esta trama
    media = ranura*8/2;                     % bits medios por granulo
    resvMax = min(7680 - bytes*8, 4088);    % main_data_begin tiene 9 bits: 511 bytes
    mdb = resv/8;
    gis = cell(1, 2);
    for g = 1:2
        k = 2*(f-1) + g;
        psy = psys{k}; xr = xrs(:, k);
        % bits disponibles para el granulo segun la entropia perceptual (como el codigo de referencia)
        masBits = psy.pe*3.1 - media; extra = 0;
        if masBits > 100, extra = min(floor(resv*6/10), floor(masBits)); end
        exceso = resv - floor(resvMax*8/10) - extra;
        if exceso > 0, extra = extra + exceso; end
        max_bits = min(media + extra, 4095);
        xmin = calc_xmin(xr, psy, cfg);
        gi = outer_loop(xr, xmin, psy.blockType, max_bits, cfg);
        gi.pe = psy.pe;
        resv = resv + media - gi.part23;
        gis{g} = gi;
    end
    % scfsi: el granulo 2 reutiliza los grupos de factores iguales al granulo 1 (P4e)
    scfsi = [0 0 0 0]; ahorro = 0;
    if gis{1}.bt == 0 && gis{2}.bt == 0
        for k = 1:4
            bandas = cfg.scfsiBandas(k,1)+1 : cfg.scfsiBandas(k,2);
            scfsi(k) = isequal(gis{1}.sf(bandas), gis{2}.sf(bandas));
        end
        [sc, p2] = bits_parte2(gis{2}, cfg, scfsi);
        ahorro = gis{2}.p2 - p2;
        gis{2}.sc = sc; gis{2}.p2 = p2; gis{2}.part23 = gis{2}.part23 - ahorro;
        resv = resv + ahorro;
    end
    % fin de trama: tope de la reserva y alineacion a bytes con bits de relleno
    relleno = max(0, resv - resvMax); resv = resv - relleno;
    relleno = relleno + mod(resv, 8); resv = resv - mod(resv, 8);
    d = [escribir_factores(gis{1}, cfg, scfsi, 1), escribir_huffman(gis{1}, cfg), ...
         escribir_factores(gis{2}, cfg, scfsi, 2), escribir_huffman(gis{2}, cfg), repmat('0', 1, relleno)];
    assert(numel(d) == gis{1}.part23 + gis{2}.part23 + relleno, 'Bits escritos distintos de part2_3_length');
    datos{f} = d;
    tramas{f} = struct('padding', padding, 'main_data_begin', mdb, 'scfsi', scfsi, 'gi', {gis}, ...
        'ranura', ranura);
    info.trama(f) = struct('padding', padding, 'bytes', bytes, 'main_data_begin', mdb, 'resv_fin', resv, ...
        'relleno', relleno, 'scfsi', scfsi, 'ahorro_scfsi', ahorro);
    for g = 1:2
        gi = gis{g};
        info.granulo(2*(f-1)+g) = struct('pe', gi.pe, 'bt', gi.bt, 'gg', gi.gg, 'part23', gi.part23, ...
            'max_bits', gi.max_bits, 'iter', gi.iter, 'iterInner', gi.iterInner, 'nover', gi.nover, ...
            'motivo', gi.motivo, 'tablas', gi.r.tablas, 'count1table', gi.r.count1table, 'big', gi.r.big, ...
            'sfs', gi.sfs, 'preflag', gi.preflag, 'ix', gi.ixs, 'xq', reconstruccion_local(gi, cfg));
    end
end

%% Formateo del flujo (P5): cada trama lleva sus datos principales en la ranura que le toca
flujo = [datos{:}];
datosBytes = bits_a_bytes(flujo);
salida = cell(1, nTramas); pos = 0;
for f = 1:nTramas
    cab = bits_a_bytes(format_frame(tramas{f}, cfg));
    n = tramas{f}.ranura;
    trozo = zeros(1, n, 'uint8');
    m = max(0, min(n, numel(datosBytes) - pos));
    trozo(1:m) = datosBytes(pos+1 : pos+m);
    pos = pos + n;
    salida{f} = [cab, trozo];
end
bytesMp3 = [salida{:}];
if ~isempty(mp3Out)
    fid = fopen(mp3Out, 'w'); fwrite(fid, bytesMp3, 'uint8'); fclose(fid);
end
info.bytes = bytesMp3;
info.fs = fs; info.bitrate = bitrate;
info.duracion = (numel(x) - 3*576)/fs;
info.tasaEfectiva = numel(bytesMp3)*8/info.duracion/1000;
end

function xq = reconstruccion_local(gi, cfg)
% Coeficientes recuantificados tal como los vera el decodificador, en el orden natural de xr
xs = recuantificar(gi.ixs, gi.gg, amplificacion(gi, cfg));
if gi.bt == 2
    xq = zeros(576, 1); xq(cfg.orden_corto) = xs;
else
    xq = xs;
end
end

function b = bits_a_bytes(s)
% Texto de '0'/'1' (longitud multiplo de 8) a bytes, el bit mas significativo primero
if isempty(s), b = zeros(1, 0, 'uint8'); return; end
b = uint8((reshape(s - '0', 8, []).' * 2.^(7:-1:0).').');
end
