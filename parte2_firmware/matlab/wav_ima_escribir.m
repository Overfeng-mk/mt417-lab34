function wav_ima_escribir(archivo, bloques, fs, n)
% Escribe un WAV IMA ADPCM (wFormatTag = 0x0011) reproducible en cualquier computadora.
% bloques: 256 x B uint8 de ima_adpcm_cod; n: numero real de muestras (va en el bloque 'fact').
B = size(bloques, 2);
datos = numel(bloques);
fid = fopen(archivo, 'w', 'ieee-le');
fwrite(fid, 'RIFF'); fwrite(fid, 4 + (8 + 20) + (8 + 4) + (8 + datos), 'uint32'); fwrite(fid, 'WAVE');
fwrite(fid, 'fmt '); fwrite(fid, 20, 'uint32');
fwrite(fid, hex2dec('0011'), 'uint16');           % wFormatTag: IMA ADPCM
fwrite(fid, 1, 'uint16');                         % nChannels
fwrite(fid, fs, 'uint32');                        % nSamplesPerSec
fwrite(fid, floor(fs*256/505), 'uint32');         % nAvgBytesPerSec
fwrite(fid, 256, 'uint16');                       % nBlockAlign
fwrite(fid, 4, 'uint16');                         % wBitsPerSample
fwrite(fid, 2, 'uint16');                         % cbSize
fwrite(fid, 505, 'uint16');                       % wSamplesPerBlock
fwrite(fid, 'fact'); fwrite(fid, 4, 'uint32'); fwrite(fid, n, 'uint32');
fwrite(fid, 'data'); fwrite(fid, datos, 'uint32'); fwrite(fid, bloques(:), 'uint8');
fclose(fid);
assert(B == ceil(n/505), 'El numero de bloques no corresponde a n');
end
