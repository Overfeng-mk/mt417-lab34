function [xa, ya, d] = alinear(x, y, dmax)
% Alinea la salida de un codec con la entrada: busca el retardo d (-dmax..dmax) que maximiza la
% correlacion cruzada y recorta ambas senales al mismo largo. d > 0: la salida viene atrasada
% (codec propio); d < 0: viene adelantada (por ejemplo, un decodificador que ya quito el retardo
% del codificador y algo mas).
if nargin < 3, dmax = 4000; end
x = x(:); y = y(:);
L = 2^nextpow2(numel(x) + numel(y));
c = real(ifft(fft(y, L) .* conj(fft(x, L))));
lags = [0:dmax, -dmax:-1];
[~, i] = max([c(1:dmax+1); c(end-dmax+1:end)]);
d = lags(i);
if d >= 0
    n = min(numel(x), numel(y) - d);
    xa = x(1:n); ya = y(d+1:d+n);
else
    n = min(numel(x) + d, numel(y));
    xa = x(-d+1:-d+n); ya = y(1:n);
end
end
