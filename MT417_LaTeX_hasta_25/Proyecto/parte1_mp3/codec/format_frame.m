function s = format_frame(fr, cfg)
% Cabecera (32 bits) e informacion lateral (136 bits, mono MPEG-1) de una trama, como texto.
% fr: padding, main_data_begin, scfsi(1x4) y los dos granulos en fr.gi{1}, fr.gi{2}
b = @(v, n) dec2bin(v, n);
bri = find(cfg.tasas == cfg.bitrate) - 1;
cab = [b(4095, 12), '1', '01', '1', ...                % sincronia, MPEG-1, Layer III, sin CRC
       b(bri, 4), b(cfg.fsIndice(cfg.fs), 2), b(fr.padding, 1), '0', ...
       '11', '00', '0', '1', '00'];                     % mono, sin extension, original, sin enfasis
lat = [b(fr.main_data_begin, 9), '00000', sprintf('%d', fr.scfsi)];
for g = 1:2
    gi = fr.gi{g}; r = gi.r;
    lat = [lat, b(gi.part23, 12), b(r.big, 9), b(gi.gg, 8), b(gi.sc, 4)]; %#ok<AGROW>
    if gi.bt ~= 0
        lat = [lat, '1', b(gi.bt, 2), '0', b(r.tablas(1), 5), b(r.tablas(2), 5), '000', '000', '000']; %#ok<AGROW>
    else
        lat = [lat, '0', b(r.tablas(1), 5), b(r.tablas(2), 5), b(r.tablas(3), 5), b(r.r0, 4), b(r.r1, 3)]; %#ok<AGROW>
    end
    lat = [lat, b(gi.preflag, 1), b(gi.sfs, 1), b(r.count1table, 1)]; %#ok<AGROW>
end
s = [cab, lat];
assert(numel(s) == 32 + 136, 'La cabecera e informacion lateral deben ocupar 168 bits');
end
