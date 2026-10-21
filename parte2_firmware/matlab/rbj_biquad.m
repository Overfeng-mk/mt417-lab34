function [b, a] = rbj_biquad(tipo, f0, Q, dBgain, fs)
% Biquad de Bristow-Johnson ("Audio EQ Cookbook"), normalizado con a0 = 1.
% tipo: 'pb', 'pa', 'pasabanda', 'notch', 'peaking', 'lowshelf', 'highshelf'
% Es la transformacion bilineal del prototipo analogico con predistorsion en f0.
% Mismas formulas que rbj_coef() de parte2_firmware/main/dsp_cadena.c.
A = 10^(dBgain/40);
w0 = 2*pi*f0/fs;
cw = cos(w0); sw = sin(w0);
al = sw/(2*Q);
sA = 2*sqrt(A)*al;
switch tipo
    case 'pb'
        b = [(1-cw)/2, 1-cw, (1-cw)/2];          a = [1+al, -2*cw, 1-al];
    case 'pa'
        b = [(1+cw)/2, -(1+cw), (1+cw)/2];       a = [1+al, -2*cw, 1-al];
    case 'pasabanda'
        b = [al, 0, -al];                        a = [1+al, -2*cw, 1-al];
    case 'notch'
        b = [1, -2*cw, 1];                       a = [1+al, -2*cw, 1-al];
    case 'peaking'
        b = [1+al*A, -2*cw, 1-al*A];             a = [1+al/A, -2*cw, 1-al/A];
    case 'lowshelf'
        b = A*[(A+1)-(A-1)*cw+sA, 2*((A-1)-(A+1)*cw), (A+1)-(A-1)*cw-sA];
        a = [(A+1)+(A-1)*cw+sA, -2*((A-1)+(A+1)*cw), (A+1)+(A-1)*cw-sA];
    case 'highshelf'
        b = A*[(A+1)+(A-1)*cw+sA, -2*((A-1)+(A+1)*cw), (A+1)+(A-1)*cw-sA];
        a = [(A+1)-(A-1)*cw+sA, 2*((A-1)-(A+1)*cw), (A+1)-(A-1)*cw-sA];
    otherwise
        error('Tipo de biquad desconocido: %s', tipo);
end
b = b/a(1); a = a/a(1);
end
