% Genera las tres senales de prueba de la Parte I (44.1 kHz, 16 bits, mono)
% tono.wav        : tono de 1 kHz a -6 dBFS con ruido de fondo a -60 dBFS
% musica.wav      : fragmento denso (acordes con armonicos + percusion suave)
% transitorio.wav : golpes secos tipo castanuela separados por silencio
% Nota: musica.wav puede reemplazarse por un fragmento musical real de 5 s.

raiz = fileparts(fileparts(fileparts(mfilename('fullpath'))));
dirSen = fullfile(raiz, 'datos', 'senales');
if ~exist(dirSen, 'dir'), mkdir(dirSen); end

fs = 44100; T = 5; n = (0:T*fs-1)'; t = n/fs;
rng(1);

% Tono
x = 10^(-6/20)*sin(2*pi*1000*t) + 10^(-60/20)*randn(size(t))/sqrt(2);
audiowrite(fullfile(dirSen, 'tono.wav'), x, fs, 'BitsPerSample', 16);

% Musica densa: progresion de acordes, 8 armonicos por nota, vibrato y percusion
acordes = [220 277.2 329.6 440; 196 246.9 293.7 392; 174.6 220 261.6 349.2; 164.8 207.7 246.9 329.6];
x = zeros(size(t));
dur = T/size(acordes,1);
for a = 1:size(acordes,1)
    idx = t >= (a-1)*dur & t < a*dur;
    ta = t(idx) - (a-1)*dur;
    env = min(1, ta/0.05) .* exp(-0.4*ta);
    for f0 = acordes(a,:)
        for k = 1:8
            vib = 1 + 0.003*sin(2*pi*5*ta);
            x(idx) = x(idx) + env .* sin(2*pi*k*f0*ta.*vib) / k^1.2;
        end
    end
end
pulso = round(0.25*fs);
for k0 = 1:pulso:numel(x)-2000
    m = (0:1999)';
    golpe = randn(2000,1) .* exp(-m/(0.004*fs));
    x(k0+m) = x(k0+m) + 0.8*golpe;
end
x = 0.5 * x / max(abs(x));
audiowrite(fullfile(dirSen, 'musica.wav'), x, fs, 'BitsPerSample', 16);

% Transitorios: golpes cada 0.5 s, con silencio digital entre ellos. Con ruido de fondo,
% el modelo II de la referencia (su umbral absoluto es casi nulo) gasta todos los bits en
% el ruido y la reserva de bits nunca se llena (P3f, P4f).
x = zeros(size(t));
for k0 = round(0.3*fs):round(0.5*fs):numel(x)-4000
    m = (0:3999)';
    r = randn(4001,1);
    golpe = (r(2:end) - r(1:end-1)) .* exp(-m/(0.003*fs));   % ruido con enfasis en agudos
    x(k0+m) = x(k0+m) + golpe;
end
x = 0.7 * x / max(abs(x));
audiowrite(fullfile(dirSen, 'transitorio.wav'), x, fs, 'BitsPerSample', 16);

fprintf('Senales escritas en %s\n', dirSen);
