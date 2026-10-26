function x = idwt_lifting(c, J, tipo)
% Inversa de dwt_lifting: deshace los pasos de lifting en orden contrario y con signos opuestos.
c = c(:); N = numel(c);
na = N / 2^J;
a = c(1:na); ini = na;
for j = J:-1:1
    d = c(ini + (1:numel(a)));
    ini = ini + numel(a);
    a = paso_inverso(a, d, tipo);
end
x = a;
end

function x = paso_inverso(s, d, tipo)
switch tipo
    case 'haar'
        s = s/sqrt(2); d = d*sqrt(2);
        e = s - d/2;
        o = d + e;
    case 'db2'
        r3 = sqrt(3);
        s2 = s*sqrt(2)/(r3-1); d1 = d*sqrt(2)/(r3+1);
        s1 = s2 + circshift(d1, -1);
        o = d1 + r3/4*s1 + (r3-2)/4*circshift(s1, 1);
        e = s1 - r3*o;
end
x = zeros(2*numel(s), 1);
x(1:2:end) = e; x(2:2:end) = o;
end
