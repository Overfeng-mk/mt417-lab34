# Apéndices A, B y C del informe (Manuel)

Para Overleaf, subir esta carpeta como `apendices/` y las figuras `apC_*.pdf` a `figuras/`. Luego:

```latex
% en el preámbulo (necesita graphicx)
\input{apendices/apendices_preambulo}
% al final del documento
\appendix
\input{apendices/apendice_A}   % Código MATLAB de la Parte I
\input{apendices/apendice_B}   % Firmware de la Parte II
\input{apendices/apendice_C}   % Planos electrónicos
```

Si en Overleaf se usa `\chapter`, cambiar `\section` y `\subsection` por un nivel más arriba.

- `apendice_A.tex` y `apendice_B.tex` llevan el código adentro (no hace falta subir el repositorio) y se regeneran con
  `python informe/apendices/generar_apendices.py` si el código cambia.
- `apendice_C.tex` usa `figuras/apC_esquematico_1.pdf`, `apC_esquematico_2.pdf`, `apC_perfboard_componentes.pdf`,
  `apC_perfboard_cableado.pdf`, `apC_3d_abierta.pdf` y `apC_3d_cerrada.pdf`.
- Compilado de prueba (pdfLaTeX): A y B ocupan unas 88 páginas; C, 6. Los apéndices no cuentan en las 30 páginas.
