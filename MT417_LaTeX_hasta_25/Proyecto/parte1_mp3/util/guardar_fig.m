function guardar_fig(fig, nombre)
% Guarda la figura como PDF vectorial en /informe/figuras, siempre con fondo blanco.
r = rutas();
try
    theme(fig, 'light');            % MATLAB R2025a o superior con tema oscuro activado
catch
end
for ax = findall(fig, 'Type', 'axes')'
    try, ax.Toolbar.Visible = 'off'; catch, end   % evita el aviso de la barra de ejes
end
exportgraphics(fig, fullfile(r.figuras, [nombre '.pdf']), ...
    'ContentType', 'vector', 'BackgroundColor', 'white');
end
