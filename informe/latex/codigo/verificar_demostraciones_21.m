function verificar_demostraciones_21
% Verificacion matematica de Braulio, MT417, 21 de octubre de 2026.
% Compatible por construccion con MATLAB R2021b; NO ejecutado en el entorno
% donde se preparo el informe. No requiere Signal Processing Toolbox.
% No implementa el codec ni valida las tablas ISO. C y ci son ARTIFICIALES.
% Escribe controles internos, no datos/resultados/P<n>.txt de Manuel.
root = fileparts(fileparts(mfilename('fullpath')));
out = fullfile(root,'control','verificacion_21');
if ~exist(out,'dir'), mkdir(out); end
fid = fopen(fullfile(out,'VERIFICACION_MATLAB_21.txt'),'w');
assert(fid ~= -1,'No se pudo crear el archivo de control.');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
rng(41721,'twister');
fprintf(fid,'Controles matematicos propios; no mediciones del codec.\n');
fprintf(fid,'Semilla 41721. El generador difiere del usado en Python.\n\n');

% P1(a). i, m, k son indices matematicos desde cero.
i = 0:511; m = (0:31)'; k = 0:63;
C = randn(512,1); X = randn(512,1);
M = cos((2*m+1).*(k-16)*pi/64);
Y = sum(reshape(C.*X,64,8),2);
S = M*Y;
h = (-1).^floor(i/64).*C';
H = cos((2*m+1).*(i-16)*pi/64).*h;
err = max(abs(H*X-S));
assert(err < 1e-11);
fprintf(fid,'P1 equivalencia, C artificial: %.9e\n',err);
fprintf(fid,'P1 productos/entrada: directo diezmado=512; polifasico=80.\n');
fprintf(fid,'Factor=6.4; ahorro=84.375%%.\n');

% P2(a). Las anchuras son aproximaciones locales, no tablas normativas.
f = [100;1000;5000;10000;20000];
z = 13*atan(.00076*f)+3.5*atan((f/7500).^2);
zp = 13*.00076./(1+(.00076*f).^2) ...
    +(7*f/7500^2)./(1+(f/7500).^4);
Tq = 3.64*(f/1000).^(-.8)-6.5*exp(-.6*(f/1000-3.3).^2) ...
    +.001*(f/1000).^4;
fprintf(fid,'\nf(Hz), Bark, tercio Bark local(Hz), ATH(dB SPL)\n');
fprintf(fid,'%.0f %.6f %.6f %.6f\n',[f z 1./(3*zp) Tq]');

% P2(b). Hann PERIODICA y tono en bin 13; hop de ensayo N/2.
for Nfft = [1024 256]
    n = (0:Nfft-1)'; hop = Nfft/2; bin0 = 13;
    w = .5-.5*cos(2*pi*n/Nfft);
    U = zeros(3,1);
    for t = 0:2
        x = cos(2*pi*bin0*(n+t*hop)/Nfft+.37);
        F = fft(w.*x); U(t+1) = F(bin0+1);
    end
    r = abs(U); phi = angle(U);
    rp = 2*r(2)-r(1); pp = 2*phi(2)-phi(1);
    c = abs(U(3)-rp*exp(1j*pp))/(r(3)+abs(rp));
    assert(c < 1e-12);
    fprintf(fid,'P2 c tono, N=%d: %.9e\n',Nfft,c);
end
delta = 2*pi*rand(200000,1)-pi;
cRandom = abs(sin(delta/2));
fprintf(fid,'Fase aleatoria: media=%.6f; teoria=%.6f\n',mean(cRandom),2/pi);
fprintf(fid,'P(c>=0.5) empirica=%.6f; teoria=2/3\n',mean(cRandom>=.5));
p = [1 9]; c = [.8 .1]; F = [.25 1];
gamma = sum(F.*p.*c)/sum(F.*p);
assert(abs(gamma-1.1/9.25) < 1e-15);
fprintf(fid,'P2 promedio energetico: %.9f\n',gamma);
fprintf(fid,'P2 fracciones de ruido, 29 y 6 dB: %.9f %.9f\n',10^(-2.9),10^(-.6));

% P3(a,b). Operadores analisis-sintesis, con normalizacion 2/N.
N = 18; J = fliplr(eye(N));
Q = blkdiag(eye(N)-J,eye(N)+J);
C18 = matriz_mdct(18);
err = max(abs((2/N)*(C18'*C18)-Q),[],'all');
assert(err < 1e-11);
fprintf(fid,'\nP3 identidad de alias MDCT: %.9e\n',err);
L = ventana_seno(18); ws = ventana_seno(6);
I = [L(1:18);ones(6,1);ws(7:12);zeros(6,1)];
P = [zeros(6,1);ws(1:6);ones(6,1);L(19:36)];
E = [zeros(6,1);ws(1:6);ones(12,1);ws(7:12);zeros(6,1)];
W = [L I E P]; names = 'LICP'; K = zeros(36,36,4);
for b = [1 2 4]
    A = C18.*W(:,b)';
    K(:,:,b) = (2/18)*(A'*A);
end
% CORTA REAL: tres MDCT de 6 coeficientes, no una MDCT de 18.
A6 = matriz_mdct(6).*ws';
for start = [6 12 18]
    idx = start+(1:12);
    K(idx,idx,3) = K(idx,idx,3)+(2/6)*(A6'*A6);
end
err = max(abs(K(:,:,3)-diag(E)*Q*diag(E)),[],'all');
assert(err < 1e-11);
fprintf(fid,'P3 operador corto y envolvente efectiva: %.9e\n',err);
fprintf(fid,'Frontera, error ganancia, alias, operador\n');
for a = 1:4
    for b = 1:4
        wa = W(:,a); wb = W(:,b);
        eg = wa(19:36).^2+wb(1:18).^2-1;
        ea = wa(19:36).*flipud(wa(19:36))-wb(1:18).*flipud(wb(1:18));
        actual = K(19:36,19:36,a)+K(1:18,1:18,b)-eye(18);
        assert(max(abs(actual-diag(eg)-diag(ea)*J),[],'all') < 1e-11);
        eK = max(abs(actual),[],'all');
        fprintf(fid,'%c-%c %.9e %.9e %.9e\n',names(a),names(b), ...
            max(abs(eg)),max(abs(ea)),eK);
        % Ocho parejas compatibles algebraicamente. La politica del codec
        % debe respetarse ademas; este ensayo NO autoriza otros estados.
        compatible = (a==1 && any(b==[1 2])) || ...
            (any(a==[2 3]) && any(b==[3 4])) || ...
            (a==4 && any(b==[1 2]));
        if compatible, assert(eK < 1e-11); end
    end
end
assert(max(abs(K(19:36,19:36,1)+K(1:18,1:18,3)-eye(18)),[],'all') > .1);
seq = [1 1 2 3 3 4 1 2 3 4 2 3 4 1 1];
x = randn(18*(numel(seq)+1),1); y = zeros(size(x));
for frame = 1:numel(seq)
    idx = 18*(frame-1)+(1:36);
    y(idx) = y(idx)+K(:,:,seq(frame))*x(idx);
end
err = max(abs(x(19:end-18)-y(19:end-18)));
assert(err < 1e-11);
fprintf(fid,'P3 reconstruccion de secuencia, sin bordes: %.9e\n',err);

% P3(c). MATLAB empieza en 1: los indices matematicos impares son 2,4,6...
S = randn(18,32); corrected = S;
corrected(2:2:end,2:2:end) = -corrected(2:2:end,2:2:end);
corrected(2:2:end,2:2:end) = -corrected(2:2:end,2:2:end);
assert(isequal(S,corrected));

% P3(d). Ocho ci de ensayo; NO son la tabla normativa de antialias.
for ci = linspace(-.7,.4,8)
    cs = 1/sqrt(1+ci^2); ca = ci*cs;
    R = [cs ca;-ca cs]; v = randn(2,1);
    assert(max(abs(R'*R-eye(2)),[],'all') < 1e-14);
    assert(abs(det(R)-1) < 1e-14);
    assert(max(abs(R'*(R*v)-v)) < 1e-14);
end

% P3(e). Soporte, salto y espaciado no son latencia total.
fsb = 44100/32;
fprintf(fid,'\nN, soporte(ms), salto(ms), espaciado(Hz)\n');
for N = [18 6]
    fprintf(fid,'%d %.8f %.8f %.8f\n',N,2000*N/fsb,1000*N/fsb,fsb/(2*N));
end
fprintf(fid,'\nTodos los controles MATLAB ejecutados terminaron sin error.\n');
fprintf('Controles terminados. Archivo: %s\n',fullfile(out,'VERIFICACION_MATLAB_21.txt'));
end

function C = matriz_mdct(N)
n = 0:2*N-1; k = (0:N-1)';
C = cos(pi/(4*N)*(2*k+1).*(2*n+1+N));
end

function w = ventana_seno(N)
w = sin(pi/(2*N)*((0:2*N-1)'+.5));
end

