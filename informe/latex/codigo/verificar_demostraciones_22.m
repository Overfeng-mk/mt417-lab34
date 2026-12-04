function verificar_demostraciones_22
% MT417: apoyo matematico; no implementa un codec ni mide hardware.
% MATLAB R2021b+, funciones basicas. No ejecutado en la preparacion.
% Ejecutar: addpath('codigo'); verificar_demostraciones_22
root = fileparts(fileparts(mfilename('fullpath')));
out = fullfile(root,'control','verificacion_22');
if ~exist(out,'dir'), mkdir(out); end
fid = fopen(fullfile(out,'VERIFICACION_MATLAB_22.txt'),'w');
assert(fid >= 0, 'No se pudo abrir el registro');
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'Control matematico MATLAB; no es ensayo del codec.\n');
rng(41722,'twister');
N = 1000000;
U = rand(N,1)-0.5;
z = -sign(U).*log1p(-2*abs(U)); % Laplace con escala b=1
beta = [0.05 0.1 0.2 0.3 0.5 1 2 4 10];
fprintf(fid,'beta D_sin D_con cambio_porcentaje\n');
for b = beta
    d0 = mse_integral(b,0);
    d1 = mse_integral(b,0.0946);
    fprintf(fid,'%.6g %.12g %.12g %+.6f\n',b,d0,d1,100*(d1/d0-1));
end
for b = [0.2 1 2 10]
    x = b*z;
    [~,xh0] = cuantizar(x,1,0);
    [~,xh1] = cuantizar(x,1,0.0946);
    dif = (x-xh1).^2-(x-xh0).^2;
    exacta = mse_integral(b,0.0946)-mse_integral(b,0);
    se = std(dif)/sqrt(N);
    assert(abs(mean(dif)-exacta) < 6*se);
    fprintf(fid,'MC beta=%g diferencia=%.12g SE=%.12g integral=%.12g\n', ...
        b,mean(dif),se,exacta);
end
assert(mse_integral(0.2,0.0946)<mse_integral(0.2,0));
assert(mse_integral(2,0.0946)>mse_integral(2,0));
p = [0.4 0.3 0.2 0.1]; ell = [1 2 3 3];
H = -sum(p.*log2(p)); L = sum(p.*ell);
assert(abs(L-1.9)<1e-12 && H<=L && L<H+1);
fprintf(fid,'Huffman: H=%.12g L=%.12g redundancia=%.12g bits/simbolo\n',H,L,L-H);
for rate = [64000 96000 128000 192000]
    [sizes,pad] = padding(rate,44100,49);
    errnum = 144*rate*(1:49)-44100*cumsum(sizes);
    assert(all(errnum>=0 & errnum<44100));
    assert(abs(8*sum(sizes)/1.28-rate)<1e-9);
    fprintf(fid,'R=%d: base=%d; rellenas=%d de 49; bytes=%d\n', ...
        rate,min(sizes),sum(pad),sum(sizes));
end
[sizes,~] = padding(128000,44100,5);
C = sizes-4-17; D = [280 320 520 450 300];
Rdespues = cumsum(C-D); Rantes = [0 Rdespues(1:end-1)];
assert(all(Rdespues>=0 & Rdespues<=511));
assert(isequal(Rantes,[0 116 193 70 17]));
assert(sum(D)==sum(C)-Rdespues(end));
fprintf(fid,'Reserva final del ejemplo: %d bytes\n',Rdespues(end));
E = [1 0.01]; T = [0.01 1e-5];
DA = [1e-3 0]; DB = [0 1e-3];
snrA = 10*log10(sum(E)/sum(DA));
snrB = 10*log10(sum(E)/sum(DB));
assert(snrA==snrB && all(DA<=T) && any(DB>T));
fprintf(fid,'Igual SNR: %.12g dB; maxima NMR A/B: %.12g / %.12g dB\n', ...
    snrA,max(10*log10(DA./T)),max(10*log10(DB./T)));
fprintf(fid,'INMP441 a 32 kHz: SCK=%g Hz; banda digital=%g Hz; bloque=%g ms\n', ...
    64*32000,0.423*32000,1000*256/32000);
fprintf(fid,'Controles MATLAB completados en esta ejecucion.\n');
disp(['Registro: ' fullfile(out,'VERIFICACION_MATLAB_22.txt')]);
end

function [is,xhat] = cuantizar(x,delta,alpha)
y = (abs(x)/delta).^(3/4);
q = max(0,floor(y+0.5-alpha));
is = sign(x).*q;
xhat = sign(x).*delta.*q.^(4/3);
end

function D = mse_integral(beta,alpha)
% Delta=1; |xr| tiene densidad exp(-u/beta)/beta.
K = ceil((45*beta)^(3/4))+2;
D = 0;
for k = 0:K
    if k==0, lo=0; else, lo=(k-0.5+alpha)^(4/3); end
    hi=(k+0.5+alpha)^(4/3);
    r=k^(4/3);
    D=D+integral(@(u)(u-r).^2.*exp(-u/beta)/beta,lo,hi, ...
        'AbsTol',1e-13,'RelTol',1e-10);
end
end

function [sizes,pad] = padding(rate,fs,n)
base=floor(144*rate/fs); rem=mod(144*rate,fs);
acc=0; pad=zeros(1,n);
for t=1:n
    acc=acc+rem;
    if acc>=fs
        pad(t)=1; acc=acc-fs;
    end
end
sizes=base+pad;
end
