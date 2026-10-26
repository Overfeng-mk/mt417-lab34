function c = dwt_convolucion(x, J, tipo)
% DWT de referencia por convolucion circular con los filtros h (paso-bajo) y g (paso-alto) y diezmado.
% Da los mismos coeficientes que dwt_lifting (mismo orden, misma alineacion).
x = x(:); N = numel(x);
switch tipo
    case 'haar'
        h = [1 1]/sqrt(2); g = [-1 1]/sqrt(2); desH = 0; desG = 0;
    case 'db2'
        r3 = sqrt(3);
        h = [1+r3, 3+r3, 3-r3, 1-r3]/(4*sqrt(2));
        g = [-h(4), h(3), -h(2), h(1)];                    % alineado con el lifting: d[n] usa x[2n-2..2n+1]
        desH = 0; desG = -2;
end
c = zeros(N, 1); a = x; fin = N;
for j = 1:J
    M = numel(a)/2; s = zeros(M, 1); d = zeros(M, 1);
    for n = 0:M-1
        for k = 0:numel(h)-1
            s(n+1) = s(n+1) + h(k+1) * a(mod(2*n + desH + k, 2*M) + 1);
            d(n+1) = d(n+1) + g(k+1) * a(mod(2*n + desG + k, 2*M) + 1);
        end
    end
    c(fin - M + 1 : fin) = d; fin = fin - M; a = s;
end
c(1:numel(a)) = a;
end
