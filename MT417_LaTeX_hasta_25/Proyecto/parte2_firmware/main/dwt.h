#pragma once
// DWT de J niveles con extension periodica (P13b): Haar y db2 por lifting, y db2 por convolucion
// para comparar. Salida en el mismo orden que MATLAB: [aJ, dJ, d(J-1), ..., d1].
// N debe ser multiplo de 2^J. tmp: arreglo auxiliar de N floats.
void dwt_haar(float *x, int N, int J, float *tmp);
void idwt_haar(float *c, int N, int J, float *tmp);
void dwt_db2(float *x, int N, int J, float *tmp);
void idwt_db2(float *c, int N, int J, float *tmp);
void dwt_db2_convolucion(float *x, int N, int J, float *tmp);
