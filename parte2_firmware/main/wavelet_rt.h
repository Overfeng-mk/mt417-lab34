#pragma once
// Etapa wavelet en tiempo real (P13c, P13d). No depende de ESP-IDF.
// Tramas de N = 1024 muestras con salto de N/2 y ventana raiz de Hann en analisis y sintesis (solapamiento y
// suma, WOLA): w^2[n] + w^2[n + N/2] = 1, asi sin umbral la salida es la entrada retrasada N muestras.
// En cada trama: DWT db2 de J = 5 niveles, energia por nivel, umbral universal lambda = sigma sqrt(2 ln N)
// con sigma = MAD(d1) / 0.6745 sobre los detalles (la aproximacion no se toca), IDWT.
#include <stdint.h>
#include "estado.h"

#define WRT_N     1024
#define WRT_J     5
#define WRT_SALTO (WRT_N / 2)

typedef struct {
    float viejo[WRT_SALTO];        // segunda mitad de la trama anterior
    float nuevo[WRT_SALTO];        // muestras que van llegando
    float salida[WRT_SALTO];       // salida lista para entregar
    float acum[WRT_N];             // solapamiento y suma
    float trama[WRT_N];
    float tmp[WRT_N];
    float ventana[WRT_N];
    int k;                         // posicion dentro del salto
    float energia[WRT_J + 1];      // a5, d5, ..., d1 de la ultima trama (lineal, por muestra)
    float lambda;                  // umbral de la ultima trama
    uint32_t tramas;
    uint32_t (*ciclos)(void);      // contador de ciclos (en la PC puede ser NULL)
    uint32_t ciclos_ultima, ciclos_max;
} wrt_t;

void wrt_iniciar(wrt_t *w, uint32_t (*ciclos)(void));
void wrt_reiniciar(wrt_t *w);     // borra la historia (al cambiar de fuente o de fs)
// Procesa n muestras (cualquier n) en el mismo arreglo; retraso de WRT_N muestras.
void wrt_procesar(wrt_t *w, float *x, int n, umbral_t umbral);
// Banda de cada nivel: nivel 0 = aproximacion a5 [0, fs/64]; nivel j = 1..5 = d(6-j)
void wrt_banda(int nivel, float fs, float *f1, float *f2);
