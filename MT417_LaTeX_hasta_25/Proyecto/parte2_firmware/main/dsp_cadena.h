#pragma once
// Cadena de procesamiento del Problema 8 y 9: filtro seleccionado -> ecualizador de 3 bandas -> limitador.
// Todo en float32 (la FPU del ESP32 es de precision simple). Los biquads usan dsps_biquad_f32 de esp-dsp,
// forma directa II con coef = {b0, b1, b2, a1, a2} y denominador 1 + a1 z^-1 + a2 z^-2.
#include <stdbool.h>
#include <stdint.h>
#include "esp_dsp.h"

#define EQ_F_GRAVES   200.0f
#define EQ_F_MEDIOS   1000.0f
#define EQ_F_AGUDOS   8000.0f
#define EQ_Q          0.7071f
#define EQ_MAX_DB     12.0f
#define FIR_N         65          // orden 64 (P8d)
// Agudos cuando 8 kHz no cabe (fs = 16 kHz del modo wavelet, donde w0 = pi y el high-shelf degenera, P9b).
// 0: la seccion de agudos queda en 0 dB (pasa todo). 1: se baja a 0.4 fs (6.4 kHz a 16 kHz).
// DECISIONES 4, opcion B: a 16 kHz (modo wavelet) el high-shelf de 8 kHz cae en Nyquist y
// degenera en H = 1; se desplaza a 0.4 fs para que la perilla de agudos siga actuando (la guia lo permite, P9).
#define EQ_AGUDOS_DESPLAZAR  1

typedef enum { RBJ_PB, RBJ_PA, RBJ_PASABANDA, RBJ_NOTCH, RBJ_PEAKING, RBJ_LOWSHELF, RBJ_HIGHSHELF } rbj_tipo_t;

typedef enum {
    FILTRO_NINGUNO = 0,
    FILTRO_PB_BIQUAD,     // pasa-bajo Butterworth 2.o orden, 4 kHz
    FILTRO_PB_FIR,        // pasa-bajo FIR de orden 64 (Hamming), fc = fs/4 (4 kHz a 16 kHz)
    FILTRO_PA,            // pasa-alto Butterworth 2.o orden, 100 Hz (ruido de manipulacion y viento)
    FILTRO_NOTCH,         // notch de 60 Hz, Q = 10 (zumbido de la red)
    FILTRO_VOZ,           // pasa-banda 300-3400 Hz
    FILTRO_CANTIDAD
} filtro_t;

extern const char *const FILTRO_NOMBRES[FILTRO_CANTIDAD];

// Banco de coeficientes del ecualizador (Codigo 2 de la guia) mas la ganancia de compensacion
typedef struct { float coef[3][5]; float w[3][2]; } eq_bank_t;

typedef struct {
    filtro_t tipo;
    float coef[5];
    float w[2];
} filtro_bank_t;

typedef struct {
    float fs;
    // Ecualizador: la interfaz escribe en el banco inactivo y el DSP conmuta al inicio de un bloque
    eq_bank_t eq[2];
    float pre[2];                 // preatenuacion de cada banco (ganancia compensada, P9c)
    volatile int eq_activo;
    volatile bool eq_pendiente;
    volatile bool eq_on;
    float g_db[3];                // ganancias del banco mas reciente (graves, medios, agudos)
    float pre_db;                 // preatenuacion del banco mas reciente, en dB
    // Filtro seleccionado, con el mismo esquema de dos bancos
    filtro_bank_t fil[2];
    volatile int fil_activo;
    volatile bool fil_pendiente;
    fir_f32_t fir;
    float fir_coef[FIR_N];
    float fir_delay[FIR_N + 4];   // dsps_fir_init_f32 pone en cero N + 4 posiciones (ver su documentacion)
    // Limitador de seguridad
    volatile bool limitador;
    volatile float volumen;       // ganancia de salida antes del limitador (lineal; 1 = 0 dB)
    uint32_t recortes;            // muestras que entraron a la zona del limitador
} dsp_cadena_t;

// Coeficientes de Bristow-Johnson normalizados (a0 = 1). Se calculan en doble precision (solo al cambiar parametros).
void rbj_coef(rbj_tipo_t tipo, float f0, float Q, float dB, float fs, float c[5]);

// Respuesta en dB de una cascada de n biquads en la frecuencia f
float biquads_respuesta_db(const float coef[][5], int n, float f, float fs);

void dsp_init(dsp_cadena_t *d, float fs);
// Cambia fs y recalcula todo (P9b, P11d). No llamar con un cambio pendiente.
void dsp_fijar_fs(dsp_cadena_t *d, float fs);
// Devuelven false si todavia hay un cambio pendiente de conmutar (reintentar en el siguiente ciclo)
bool dsp_fijar_eq(dsp_cadena_t *d, float g_graves, float g_medios, float g_agudos);
bool dsp_fijar_filtro(dsp_cadena_t *d, filtro_t tipo);
// Procesa n muestras en el mismo arreglo. Lo llama solo la tarea DSP.
void dsp_procesar(dsp_cadena_t *d, float *x, int n);
