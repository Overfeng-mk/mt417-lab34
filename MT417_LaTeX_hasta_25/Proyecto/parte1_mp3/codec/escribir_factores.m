function s = escribir_factores(gi, cfg, scfsi, granulo)
% Factores de escala de un granulo (parte 2) como texto de '0' y '1'.
% En el granulo 2 de bloques largos se omiten los grupos marcados en scfsi.
s1 = cfg.slen1(gi.sc+1); s2 = cfg.slen2(gi.sc+1);
partes = {};
if gi.bt == 2
    for b = 1:12
        if b <= 6, n = s1; else, n = s2; end
        for w = 1:3
            if n > 0, partes{end+1} = dec2bin(gi.sf(b,w), n); end %#ok<AGROW>
        end
    end
else
    for k = 1:4
        if granulo == 2 && scfsi(k), continue; end
        for b = cfg.scfsiBandas(k,1)+1 : cfg.scfsiBandas(k,2)
            if b <= 11, n = s1; else, n = s2; end
            if n > 0, partes{end+1} = dec2bin(gi.sf(b), n); end %#ok<AGROW>
        end
    end
end
s = [partes{:}];
if isempty(s), s = ''; end
end
