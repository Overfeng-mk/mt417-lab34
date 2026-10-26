function c = dwt_lifting(x, J, tipo)
% DWT de J niveles por lifting con extension periodica (trama de largo N, multiplo de 2^J).
% tipo: 'haar' o 'db2' (Daubechies de 4 coeficientes). Ortonormal: conserva la energia.
% c = [aJ; dJ; d(J-1); ...; d1], cada nivel de largo N/2^j (mismo orden que wavedec).
x = x(:); N = numel(x);
c = zeros(N, 1); a = x; fin = N;
for j = 1:J
    [a, d] = paso_directo(a, tipo);
    c(fin - numel(d) + 1 : fin) = d;
    fin = fin - numel(d);
end
c(1:numel(a)) = a;
end

function [s, d] = paso_directo(x, tipo)
e = x(1:2:end); o = x(2:2:end);
switch tipo
    case 'haar'
        d = o - e;                      % prediccion
        s = e + d/2;                    % actualizacion
        s = sqrt(2)*s; d = d/sqrt(2);   % normalizacion
    case 'db2'
        r3 = sqrt(3);
        s1 = e + r3*o;
        d1 = o - r3/4*s1 - (r3-2)/4*circshift(s1, 1);
        s2 = s1 - circshift(d1, -1);
        s = (r3-1)/sqrt(2)*s2; d = (r3+1)/sqrt(2)*d1;
end
end
