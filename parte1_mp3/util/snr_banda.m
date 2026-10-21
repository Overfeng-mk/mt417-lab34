function s = snr_banda(x, y, fs, f1, f2)
% SNR (dB) de y respecto de x contando solo la energia entre f1 y f2 Hz (x e y ya alineadas)
X = fft(x(:)); E = fft(y(:) - x(:));
f = (0:numel(X)-1)' * fs / numel(X);
f = min(f, fs - f);                               % frecuencia fisica de cada bin (ambas mitades)
b = f >= f1 & f <= f2;
s = 10*log10(sum(abs(X(b)).^2) / sum(abs(E(b)).^2));
end
