function r = rutas()
% Carpetas del repositorio, sin importar desde donde se ejecute el codigo.
r.parte1 = fileparts(fileparts(mfilename('fullpath')));
r.repo = fileparts(r.parte1);
r.senales = fullfile(r.repo, 'datos', 'senales');
r.resultados = fullfile(r.repo, 'datos', 'resultados');
r.figuras = fullfile(r.repo, 'informe', 'figuras');
if ~exist(r.resultados, 'dir'), mkdir(r.resultados); end
if ~exist(r.figuras, 'dir'), mkdir(r.figuras); end
end
