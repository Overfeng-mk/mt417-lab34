function cfg = mp3_config(fs, bitrate)
% Carga las tablas normativas y precalcula las matrices del codec MP3.
if nargin < 2, bitrate = 128; end
cfg.fs = fs;
cfg.bitrate = bitrate;
raiz = fileparts(fileparts(mfilename('fullpath')));
dt = fullfile(raiz, 'tablas');
sfs = num2str(fs);

% Banco polifasico (P1)
cfg.C = load(fullfile(dt, 'ventana_C.txt'));
cfg.D = load(fullfile(dt, 'ventana_D.txt'));
[k, m] = meshgrid(0:63, 0:31);
cfg.M = cos((2*m+1).*(k-16)*pi/64);              % 32 x 64
[k, i] = meshgrid(0:31, 0:63);
cfg.N = cos((16+i).*(2*k+1)*pi/64);              % 64 x 32

% Bandas de factores de escala
cfg.sfb_l = load(fullfile(dt, ['sfb_largos_' sfs '.txt']));   % 23 bordes
cfg.sfb_s = load(fullfile(dt, ['sfb_cortos_' sfs '.txt']));   % 14 bordes
cfg.pretab = load(fullfile(dt, 'pretab.txt'));

% MDCT y ventanas (P3): columnas = tipo 0 (larga), 1 (inicio), 2 (corta), 3 (parada)
n = (0:35)';
w = zeros(36, 4);
w(:,1) = sin(pi/36*(n+0.5));
w(1:18,2) = sin(pi/36*(n(1:18)+0.5));
w(19:24,2) = 1;
w(25:30,2) = sin(pi/12*(n(25:30)+0.5-18));
w(1:12,3) = sin(pi/12*(n(1:12)+0.5));
w(7:12,4) = sin(pi/12*(n(7:12)+0.5-6));
w(13:18,4) = 1;
w(19:36,4) = sin(pi/36*(n(19:36)+0.5));
cfg.win = w;
[nn, kk] = meshgrid(0:35, 0:17);
cfg.cos_l = cos(pi/72*(2*nn+1+18).*(2*kk+1));    % 18 x 36, ec. (6) con N = 18
[nn, kk] = meshgrid(0:11, 0:5);
cfg.cos_s = cos(pi/24*(2*nn+1+6).*(2*kk+1));     % 6 x 12, ec. (6) con N = 6

% Reduccion de alias (P3)
ci = load(fullfile(dt, 'alias_ci.txt'));
cfg.cs = 1 ./ sqrt(1 + ci.^2);
cfg.ca = ci ./ sqrt(1 + ci.^2);

% Modelo psicoacustico II (P2)
L = load(fullfile(dt, ['psico_largos_' sfs '.txt']));
S = load(fullfile(dt, ['psico_cortos_' sfs '.txt']));
p.lineas_l = L(:,2); p.minval = L(:,3); p.qthr_l = L(:,4); p.norm_l = L(:,5); p.bval_l = L(:,6);
p.lineas_s = S(:,2); p.qthr_s = S(:,3); p.norm_s = S(:,4); p.SNR_s = S(:,5); p.bval_s = S(:,6);
p.part_l = particion(p.lineas_l, 513);
p.part_s = particion(p.lineas_s, 129);
p.s3_l = dispersion(p.bval_l);
p.s3_s = dispersion(p.bval_s);
A = load(fullfile(dt, ['psico_a_sfb_largos_' sfs '.txt']));
B = load(fullfile(dt, ['psico_a_sfb_cortos_' sfs '.txt']));
p.bu_l = A(:,3)+1; p.bo_l = A(:,4)+1; p.w1_l = A(:,5); p.w2_l = A(:,6);
p.bu_s = B(:,3)+1; p.bo_s = B(:,4)+1; p.w1_s = B(:,5); p.w2_s = B(:,6);
p.hann_l = 0.5*(1 - cos(2*pi*((0:1023)'-0.5)/1024));
p.hann_s = 0.5*(1 - cos(2*pi*((0:255)'-0.5)/256));
p.pe_umbral = 1800;
cfg.psy = p;

% Cuantificacion, Huffman y flujo de bits (P4 y P5)
cfg.H = cargar_huffman();
cfg.tasas = [0 32 40 48 56 64 80 96 112 128 160 192 224 256 320];   % kbit/s, indice = bitrate_index
cfg.fsIndice = containers.Map({44100, 48000, 32000}, {0, 1, 2});
cfg.slen1 = [0 0 0 0 3 1 1 1 2 2 2 3 3 3 4 4];
cfg.slen2 = [0 1 2 3 0 1 2 3 1 2 3 1 2 3 2 3];
cfg.subdv = [0 0;0 0;0 0;0 0;0 0;0 1;1 1;1 1;1 2;2 2;2 3;2 3;3 4;3 4;3 4;4 5;4 5;4 6;5 6;5 6;5 7;6 7;6 7];
cfg.scfsiBandas = [0 6; 6 11; 11 16; 16 21];       % bandas [inicio, fin) de cada grupo de scfsi
% Banda de factores de escala de cada coeficiente (bloques largos, 1..22)
cfg.banda_l = zeros(576, 1);
for b = 1:22
    cfg.banda_l(cfg.sfb_l(b)+1 : cfg.sfb_l(b+1)) = b;
end
% Orden de transmision de los bloques cortos: banda, ventana y frecuencia dentro de la banda.
% orden_corto(k) es la posicion en xr del k-esimo valor del flujo (xr guarda 3f + ventana).
cfg.orden_corto = zeros(576, 1); cfg.banda_s = zeros(576, 1); cfg.vent_s = zeros(576, 1);
k = 0;
for b = 1:13
    f = (cfg.sfb_s(b) : cfg.sfb_s(b+1)-1)';
    for w = 0:2
        cfg.orden_corto(k + (1:numel(f))) = 3*f + w + 1;
        cfg.banda_s(k + (1:numel(f))) = b;
        cfg.vent_s(k + (1:numel(f))) = w + 1;
        k = k + numel(f);
    end
end
end

function part = particion(lineas, nLineas)
% Numero de particion de cada linea espectral (0 = linea sin particion)
part = zeros(nLineas, 1);
k = 1;
for b = 1:numel(lineas)
    part(k:k+lineas(b)-1) = b;
    k = k + lineas(b);
end
end

function s3 = dispersion(bval)
% Funcion de dispersion s3(b,k): efecto del enmascarador k sobre la particion b
nb = numel(bval);
s3 = zeros(nb);
for i = 1:nb
    for j = 1:nb
        if j >= i
            tx = (bval(i) - bval(j)) * 3.0;
        else
            tx = (bval(i) - bval(j)) * 1.5;
        end
        if tx >= 0.5 && tx <= 2.5
            x = 8*((tx-0.5)^2 - 2*(tx-0.5));
        else
            x = 0;
        end
        tx = tx + 0.474;
        ty = 15.811389 + 7.5*tx - 17.5*sqrt(1 + tx^2);
        if ty > -60
            s3(i,j) = 10^((x + ty)/10);
        end
    end
end
end
