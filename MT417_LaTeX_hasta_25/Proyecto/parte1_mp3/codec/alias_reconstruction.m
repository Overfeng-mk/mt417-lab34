function xr = alias_reconstruction(xr, blockType, cfg)
% Reconstruccion de alias del decodificador: mariposa transpuesta de la ec. (9).
if blockType == 2, return; end
for s = 1:31
    for i = 0:7
        lo = 18*s - i;
        up = 18*s + i + 1;
        a = xr(lo); b = xr(up);
        xr(lo) = a*cfg.cs(i+1) - b*cfg.ca(i+1);
        xr(up) = b*cfg.cs(i+1) + a*cfg.ca(i+1);
    end
end
end
