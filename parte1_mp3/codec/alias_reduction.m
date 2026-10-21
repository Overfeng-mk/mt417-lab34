function xr = alias_reduction(xr, blockType, cfg)
% Reduccion de alias con 8 mariposas en cada una de las 31 fronteras (ec. 9).
% No se aplica a bloques cortos.
if blockType == 2, return; end
for s = 1:31
    for i = 0:7
        lo = 18*s - i;                      % indice 18s-1-i en base 1
        up = 18*s + i + 1;                  % indice 18s+i en base 1
        a = xr(lo); b = xr(up);
        xr(lo) = a*cfg.cs(i+1) + b*cfg.ca(i+1);
        xr(up) = b*cfg.cs(i+1) - a*cfg.ca(i+1);
    end
end
end
