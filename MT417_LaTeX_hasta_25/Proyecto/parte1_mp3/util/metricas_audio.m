function m = metricas_audio(x, y, fs)
% SNR global y SNR segmentada de y (salida alineada) respecto de x.
% SNR segmentada: tramos de 20 ms; se descartan los tramos en silencio (energia de x a menos de
% 50 dB del tramo mas fuerte) y cada SNR se limita a [-10, 35] dB, como es habitual.
e = y - x;
m.snr = 10*log10(sum(x.^2) / sum(e.^2));
N = round(0.020*fs); K = floor(numel(x)/N);
X = reshape(x(1:K*N), N, K); E = reshape(e(1:K*N), N, K);
ex = sum(X.^2); ee = sum(E.^2);
activo = ex > max(ex) * 1e-5;
s = 10*log10(ex(activo) ./ max(ee(activo), eps));
m.snrseg = mean(min(35, max(-10, s)));
end
