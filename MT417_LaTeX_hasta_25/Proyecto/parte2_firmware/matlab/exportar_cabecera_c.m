function exportar_cabecera_c(archivo, h, bq)
% Escribe los coeficientes del P8(d) en precision simple como cabecera de C (main/coef_p8.h).
% h: FIR (65 coeficientes), bq: [b0 b1 b2 a1 a2] del biquad (convencion de esp-dsp).
h = single(h(:)); bq = single(bq(:));
fid = fopen(archivo, 'w');
fprintf(fid, '#pragma once\n');
fprintf(fid, '// Coeficientes del Problema 8(d) en precision simple, generados por parte2_firmware/matlab/p8_filtros.m\n');
fprintf(fid, '// fs = 16 kHz, fc = 4 kHz. No editar a mano.\n\n');
fprintf(fid, '// FIR pasa-bajo de orden 64, ventana de Hamming (fir1). h[0] ... h[64]\n');
fprintf(fid, 'static const float FIR_PB4K_16K[%d] = {\n', numel(h));
escribir(fid, h);
fprintf(fid, '};\n\n');
fprintf(fid, '// Biquad pasa-bajo Butterworth de 2.o orden (butter). Convencion de esp-dsp: {b0, b1, b2, a1, a2}\n');
fprintf(fid, 'static const float BIQUAD_PB4K_16K[5] = {\n');
escribir(fid, bq);
fprintf(fid, '};\n');
fclose(fid);
end

function escribir(fid, v)
for k = 1:5:numel(v)
    trozo = v(k:min(k+4, numel(v)));
    txt = strjoin(arrayfun(@(x) sprintf('%.9gf', x), trozo, 'UniformOutput', false), ', ');
    if k + 4 < numel(v), txt = [txt ',']; end %#ok<AGROW>
    fprintf(fid, '    %s\n', txt);
end
end
