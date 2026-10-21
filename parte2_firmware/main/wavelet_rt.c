#include "wavelet_rt.h"
#include <math.h>
#include <string.h>
#include "dwt.h"

void wrt_reiniciar(wrt_t *w)
{
    memset(w->viejo, 0, sizeof(w->viejo));
    memset(w->nuevo, 0, sizeof(w->nuevo));
    memset(w->salida, 0, sizeof(w->salida));
    memset(w->acum, 0, sizeof(w->acum));
    w->k = 0;
}

void wrt_iniciar(wrt_t *w, uint32_t (*ciclos)(void))
{
    memset(w, 0, sizeof(*w));
    w->ciclos = ciclos;
    // Raiz de Hann periodica: w^2[n] = (1 - cos(2 pi n / N)) / 2
    for (int n = 0; n < WRT_N; n++) {
        w->ventana[n] = sqrtf(0.5f * (1.0f - cosf(2.0f * (float)M_PI * n / WRT_N)));
    }
}

// k-esimo menor de a[0..n-1] (seleccion rapida de Hoare; desordena a)
static float seleccionar(float *a, int n, int k)
{
    int lo = 0, hi = n - 1;
    while (lo < hi) {
        float p = a[(lo + hi) / 2];
        int i = lo, j = hi;
        while (i <= j) {
            while (a[i] < p) i++;
            while (a[j] > p) j--;
            if (i <= j) { float t = a[i]; a[i] = a[j]; a[j] = t; i++; j--; }
        }
        if (k <= j) hi = j;
        else if (k >= i) lo = i;
        else return a[k];
    }
    return a[k];
}

static void trama(wrt_t *w, umbral_t umbral)
{
    uint32_t c0 = w->ciclos ? w->ciclos() : 0;
    float *c = w->trama;
    for (int n = 0; n < WRT_SALTO; n++) {
        c[n] = w->viejo[n] * w->ventana[n];
        c[WRT_SALTO + n] = w->nuevo[n] * w->ventana[WRT_SALTO + n];
    }
    memcpy(w->viejo, w->nuevo, sizeof(w->viejo));
    dwt_db2(c, WRT_N, WRT_J, w->tmp);

    // Energia por nivel. Orden [a5 | d5 | d4 | d3 | d2 | d1]: limites N/32, N/16, N/8, N/4, N/2, N.
    // Se divide entre el numero de coeficientes y entre la potencia media de la ventana (1/2).
    int ini = 0, fin = WRT_N >> WRT_J;
    for (int j = 0; j <= WRT_J; j++) {
        float e = 0.0f;
        for (int n = ini; n < fin; n++) e += c[n] * c[n];
        w->energia[j] = 2.0f * e / (fin - ini);
        ini = fin;
        fin *= 2;
    }

    if (umbral != UMBRAL_NO) {
        // sigma = MAD(d1) / 0.6745; la mediana de |d1| se busca en tmp para no desordenar c
        const int h = WRT_N / 2;
        for (int n = 0; n < h; n++) w->tmp[n] = fabsf(c[h + n]);
        float m1 = seleccionar(w->tmp, h, h / 2 - 1);
        float m2 = seleccionar(w->tmp, h, h / 2);
        float sigma = 0.5f * (m1 + m2) / 0.6745f;
        float lambda = sigma * sqrtf(2.0f * logf((float)WRT_N));
        w->lambda = lambda;
        for (int n = WRT_N >> WRT_J; n < WRT_N; n++) {     // solo detalles
            float a = fabsf(c[n]);
            if (umbral == UMBRAL_SUAVE) {
                c[n] = a > lambda ? copysignf(a - lambda, c[n]) : 0.0f;
            } else if (a <= lambda) {
                c[n] = 0.0f;
            }
        }
    }

    idwt_db2(c, WRT_N, WRT_J, w->tmp);
    for (int n = 0; n < WRT_N; n++) w->acum[n] += c[n] * w->ventana[n];
    memcpy(w->salida, w->acum, sizeof(w->salida));
    memmove(w->acum, w->acum + WRT_SALTO, WRT_SALTO * sizeof(float));
    memset(w->acum + WRT_SALTO, 0, WRT_SALTO * sizeof(float));
    w->tramas++;
    if (w->ciclos) {
        w->ciclos_ultima = w->ciclos() - c0;
        if (w->ciclos_ultima > w->ciclos_max) w->ciclos_max = w->ciclos_ultima;
    }
}

void wrt_procesar(wrt_t *w, float *x, int n, umbral_t umbral)
{
    while (n > 0) {
        int m = WRT_SALTO - w->k;
        if (m > n) m = n;
        memcpy(w->nuevo + w->k, x, m * sizeof(float));
        memcpy(x, w->salida + w->k, m * sizeof(float));
        w->k += m;
        x += m;
        n -= m;
        if (w->k == WRT_SALTO) {
            w->k = 0;
            trama(w, umbral);
        }
    }
}

void wrt_banda(int nivel, float fs, float *f1, float *f2)
{
    if (nivel == 0) {
        *f1 = 0.0f;
        *f2 = fs / (float)(2 << WRT_J);
    } else {
        int j = WRT_J + 1 - nivel;              // nivel 1 -> d5, nivel 5 -> d1
        *f1 = fs / (float)(2 << j);
        *f2 = fs / (float)(1 << j);
    }
}
