#include "dwt.h"
#include <string.h>

#define R3   1.7320508075688772f
#define R2   1.4142135623730951f

// Un nivel: entrada x[0..M-1] (M par) -> s en x[0..M/2-1] y d en x[M/2..M-1]
static void nivel_haar(float *x, int M, float *tmp)
{
    int h = M / 2;
    for (int n = 0; n < h; n++) {
        float e = x[2 * n], o = x[2 * n + 1];
        float d = o - e;                       // prediccion
        float s = e + 0.5f * d;                // actualizacion
        tmp[n] = R2 * s;
        tmp[h + n] = d * (1.0f / R2);
    }
    memcpy(x, tmp, M * sizeof(float));
}

static void inv_haar(float *x, int M, float *tmp)
{
    int h = M / 2;
    for (int n = 0; n < h; n++) {
        float s = x[n] * (1.0f / R2), d = x[h + n] * R2;
        float e = s - 0.5f * d;
        tmp[2 * n] = e;
        tmp[2 * n + 1] = d + e;
    }
    memcpy(x, tmp, M * sizeof(float));
}

static void nivel_db2(float *x, int M, float *tmp)
{
    int h = M / 2;
    float *s = tmp, *d = tmp + h;
    for (int n = 0; n < h; n++) s[n] = x[2 * n] + R3 * x[2 * n + 1];
    for (int n = 0; n < h; n++) {
        float s_ant = s[n == 0 ? h - 1 : n - 1];
        d[n] = x[2 * n + 1] - (R3 / 4.0f) * s[n] - ((R3 - 2.0f) / 4.0f) * s_ant;
    }
    for (int n = 0; n < h; n++) {
        float d_sig = d[n == h - 1 ? 0 : n + 1];
        x[n] = ((R3 - 1.0f) / R2) * (s[n] - d_sig);
    }
    for (int n = 0; n < h; n++) x[h + n] = ((R3 + 1.0f) / R2) * d[n];
}

static void inv_db2(float *x, int M, float *tmp)
{
    int h = M / 2;
    float *s1 = tmp, *d1 = tmp + h;
    for (int n = 0; n < h; n++) d1[n] = x[h + n] * (R2 / (R3 + 1.0f));
    for (int n = 0; n < h; n++) s1[n] = x[n] * (R2 / (R3 - 1.0f)) + d1[n == h - 1 ? 0 : n + 1];
    for (int n = 0; n < h; n++) {
        float o = d1[n] + (R3 / 4.0f) * s1[n] + ((R3 - 2.0f) / 4.0f) * s1[n == 0 ? h - 1 : n - 1];
        x[2 * n + 1] = o;
        x[2 * n] = s1[n] - R3 * o;
    }
}

static void nivel_db2_conv(float *x, int M, float *tmp)
{
    static const float H[4] = {(1 + R3) / (4 * R2), (3 + R3) / (4 * R2), (3 - R3) / (4 * R2), (1 - R3) / (4 * R2)};
    const float G[4] = {-H[3], H[2], -H[1], H[0]};
    int h = M / 2;
    for (int n = 0; n < h; n++) {
        float s = 0, d = 0;
        for (int k = 0; k < 4; k++) {
            s += H[k] * x[(2 * n + k) % M];
            d += G[k] * x[(2 * n - 2 + k + M) % M];
        }
        tmp[n] = s;
        tmp[h + n] = d;
    }
    memcpy(x, tmp, M * sizeof(float));
}

void dwt_haar(float *x, int N, int J, float *tmp) { for (int j = 0; j < J; j++) nivel_haar(x, N >> j, tmp); }
void idwt_haar(float *c, int N, int J, float *tmp) { for (int j = J - 1; j >= 0; j--) inv_haar(c, N >> j, tmp); }
void dwt_db2(float *x, int N, int J, float *tmp) { for (int j = 0; j < J; j++) nivel_db2(x, N >> j, tmp); }
void idwt_db2(float *c, int N, int J, float *tmp) { for (int j = J - 1; j >= 0; j--) inv_db2(c, N >> j, tmp); }
void dwt_db2_convolucion(float *x, int N, int J, float *tmp) { for (int j = 0; j < J; j++) nivel_db2_conv(x, N >> j, tmp); }
