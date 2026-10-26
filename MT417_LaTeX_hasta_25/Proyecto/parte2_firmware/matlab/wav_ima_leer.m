function [y, fs] = wav_ima_leer(archivo)
% Lee un WAV IMA ADPCM mono de bloques de 256 bytes (los que escribe el ESP32 o wav_ima_escribir)
fid = fopen(archivo, 'r', 'ieee-le');
assert(strcmp(fread(fid, 4, '*char')', 'RIFF')); fread(fid, 1, 'uint32');
assert(strcmp(fread(fid, 4, '*char')', 'WAVE'));
n = []; bloques = [];
while true
    id = fread(fid, 4, '*char')';
    if numel(id) < 4, break; end
    tam = fread(fid, 1, 'uint32');
    switch id
        case 'fmt '
            f = fread(fid, tam, 'uint8');
            fs = double(typecast(uint8(f(5:8)), 'uint32'));
            assert(typecast(uint8(f(1:2)), 'uint16') == 17 && typecast(uint8(f(13:14)), 'uint16') == 256);
        case 'fact'
            n = fread(fid, 1, 'uint32');
        case 'data'
            bloques = reshape(uint8(fread(fid, tam, 'uint8')), 256, []);
        otherwise
            fseek(fid, tam + mod(tam, 2), 'cof');
    end
end
fclose(fid);
if isempty(n), n = 505*size(bloques, 2); end
y = double(ima_adpcm_dec(bloques, n)) / 32768;
end
