#include "dsp_cadena.h"
#include <math.h>
#include <string.h>
#include "coef_p8.h"
#include "freertos/FreeRTOS.h"
#include "freertos/semphr.h"

// Protege el calculo en los bancos inactivos: lo hacen la tarea de potenciometros, la de comandos y la DSP (al cambiar fs)
static SemaphoreHandle_t candado = NULL;
static void tomar(void) { if (candado) xSemaphoreTake(candado, portMAX_DELAY); }
static void soltar(void) { if (candado) xSemaphoreGive(candado); }

const char *const FILTRO_NOMBRES[FILTRO_CANTIDAD] = {
    "ninguno", "pb_biquad", "pb_fir", "pa", "notch", "voz"
};

void rbj_coef(rbj_tipo_t tipo, float f0, float Q, float dB, float fs, float c[5])
{
    // Formulas de R. Bristow-Johnson ("Audio EQ Cookbook"), transformacion bilineal con predistorsion en f0
    double A = pow(10.0, dB / 40.0);
    double w0 = 2.0 * M_PI * f0 / fs;
    double cw = cos(w0), sw = sin(w0);
    double al = sw / (2.0 * Q);
    double sA = 2.0 * sqrt(A) * al;
    double b0, b1, b2, a0, a1, a2;
    switch (tipo) {
    case RBJ_PB:
        b0 = (1 - cw) / 2; b1 = 1 - cw; b2 = b0;
        a0 = 1 + al; a1 = -2 * cw; a2 = 1 - al;
        break;
    case RBJ_PA:
        b0 = (1 + cw) / 2; b1 = -(1 + cw); b2 = b0;
        a0 = 1 + al; a1 = -2 * cw; a2 = 1 - al;
        break;
    case RBJ_PASABANDA:                    // ganancia 0 dB en f0
        b0 = al; b1 = 0; b2 = -al;
        a0 = 1 + al; a1 = -2 * cw; a2 = 1 - al;
        break;
    case RBJ_NOTCH:
        b0 = 1; b1 = -2 * cw; b2 = 1;
        a0 = 1 + al; a1 = -2 * cw; a2 = 1 - al;
        break;
    case RBJ_PEAKING:
        b0 = 1 + al * A; b1 = -2 * cw; b2 = 1 - al * A;
        a0 = 1 + al / A; a1 = -2 * cw; a2 = 1 - al / A;
        break;
    case RBJ_LOWSHELF:
        b0 = A * ((A + 1) - (A - 1) * cw + sA);
        b1 = 2 * A * ((A - 1) - (A + 1) * cw);
        b2 = A * ((A + 1) - (A - 1) * cw - sA);
        a0 = (A + 1) + (A - 1) * cw + sA;
        a1 = -2 * ((A - 1) + (A + 1) * cw);
        a2 = (A + 1) + (A - 1) * cw - sA;
        break;
    case RBJ_HIGHSHELF:
    default:
        b0 = A * ((A + 1) + (A - 1) * cw + sA);
        b1 = -2 * A * ((A - 1) + (A + 1) * cw);
        b2 = A * ((A + 1) + (A - 1) * cw - sA);
        a0 = (A + 1) - (A - 1) * cw + sA;
        a1 = 2 * ((A - 1) - (A + 1) * cw);
        a2 = (A + 1) - (A - 1) * cw - sA;
        break;
    }
    c[0] = (float)(b0 / a0); c[1] = (float)(b1 / a0); c[2] = (float)(b2 / a0);
    c[3] = (float)(a1 / a0); c[4] = (float)(a2 / a0);
}

float biquads_respuesta_db(const float coef[][5], int n, float f, float fs)
{
    double w = 2.0 * M_PI * f / fs;
    double c1 = cos(w), s1 = -sin(w), c2 = cos(2 * w), s2 = -sin(2 * w);   // z^-1 y z^-2
    double g = 0.0;
    for (int k = 0; k < n; k++) {
        const float *c = coef[k];
        double nr = c[0] + c[1] * c1 + c[2] * c2, ni = c[1] * s1 + c[2] * s2;
        double dr = 1.0 + c[3] * c1 + c[4] * c2, di = c[3] * s1 + c[4] * s2;
        g += 10.0 * log10((nr * nr + ni * ni) / (dr * dr + di * di));
    }
    return (float)g;
}

// Con fs = 16 kHz, 8 kHz es Nyquist y el high-shelf degenera (alfa = 0, P9b): ver EQ_AGUDOS_DESPLAZAR
static bool agudos_validos(float fs)
{
    return EQ_F_AGUDOS <= 0.4f * fs;
}

static void calcular_eq(dsp_cadena_t *d, int banco, const float g[3])
{
    eq_bank_t *b = &d->eq[banco];
    rbj_coef(RBJ_LOWSHELF, EQ_F_GRAVES, EQ_Q, g[0], d->fs, b->coef[0]);
    rbj_coef(RBJ_PEAKING, EQ_F_MEDIOS, EQ_Q, g[1], d->fs, b->coef[1]);
    if (agudos_validos(d->fs)) {
        rbj_coef(RBJ_HIGHSHELF, EQ_F_AGUDOS, EQ_Q, g[2], d->fs, b->coef[2]);
    } else if (EQ_AGUDOS_DESPLAZAR) {
        rbj_coef(RBJ_HIGHSHELF, 0.4f * d->fs, EQ_Q, g[2], d->fs, b->coef[2]);
    } else {
        const float id[5] = {1, 0, 0, 0, 0};          // seccion transparente
        memcpy(b->coef[2], id, sizeof(id));
    }
    // Ganancia compensada (P9c): se preatenua el maximo de la respuesta, buscado en 64 frecuencias logaritmicas
    float maxdb = 0.0f;
    for (int k = 0; k < 64; k++) {
        float f = 20.0f * powf(0.49f * d->fs / 20.0f, k / 63.0f);
        float r = biquads_respuesta_db((const float (*)[5])b->coef, 3, f, d->fs);
        if (r > maxdb) maxdb = r;
    }
    d->pre[banco] = powf(10.0f, -maxdb / 20.0f);
    d->pre_db = -maxdb;
    memcpy(d->g_db, g, sizeof(d->g_db));
}

static void calcular_filtro(dsp_cadena_t *d, int banco, filtro_t tipo)
{
    filtro_bank_t *f = &d->fil[banco];
    f->tipo = tipo;
    switch (tipo) {
    case FILTRO_PB_BIQUAD: rbj_coef(RBJ_PB, 4000.0f, 0.7071f, 0.0f, d->fs, f->coef); break;
    case FILTRO_PA:        rbj_coef(RBJ_PA, 100.0f, 0.7071f, 0.0f, d->fs, f->coef); break;
    case FILTRO_NOTCH:     rbj_coef(RBJ_NOTCH, 60.0f, 10.0f, 0.0f, d->fs, f->coef); break;
    case FILTRO_VOZ: {
        float f0 = sqrtf(300.0f * 3400.0f);                    // centro geometrico, 1010 Hz
        rbj_coef(RBJ_PASABANDA, f0, f0 / (3400.0f - 300.0f), 0.0f, d->fs, f->coef);
        break;
    }
    default: memset(f->coef, 0, sizeof(f->coef)); f->coef[0] = 1.0f; break;
    }
}

void dsp_init(dsp_cadena_t *d, float fs)
{
    if (candado == NULL) candado = xSemaphoreCreateMutex();
    memset(d, 0, sizeof(*d));
    d->fs = fs;
    d->limitador = true;
    d->volumen = 1.0f;
    // El FIR de esp-dsp multiplica coeffs[0] por la muestra mas antigua: se guarda h invertido
    for (int k = 0; k < FIR_N; k++) d->fir_coef[k] = FIR_PB4K_16K[FIR_N - 1 - k];
    dsps_fir_init_f32(&d->fir, d->fir_coef, d->fir_delay, FIR_N);
    const float g0[3] = {0, 0, 0};
    calcular_eq(d, 0, g0);
    calcular_filtro(d, 0, FILTRO_NINGUNO);
}

void dsp_fijar_fs(dsp_cadena_t *d, float fs)
{
    // Se recalculan en los bancos inactivos y se conmutan en el siguiente bloque, igual que un cambio de ganancia
    tomar();
    d->fs = fs;
    float g[3];
    memcpy(g, d->g_db, sizeof(g));
    int e = d->eq_activo ^ 1, f = d->fil_activo ^ 1;
    // Si habia un cambio sin conmutar, el banco inactivo ya trae el tipo de filtro nuevo
    filtro_t tipo = d->fil_pendiente ? d->fil[f].tipo : d->fil[d->fil_activo].tipo;
    calcular_eq(d, e, g);
    calcular_filtro(d, f, tipo);
    d->eq_pendiente = true;
    d->fil_pendiente = true;
    soltar();
}

bool dsp_fijar_eq(dsp_cadena_t *d, float g_graves, float g_medios, float g_agudos)
{
    tomar();
    if (d->eq_pendiente) { soltar(); return false; }
    float g[3] = {g_graves, g_medios, g_agudos};
    for (int k = 0; k < 3; k++) {
        if (g[k] > EQ_MAX_DB) g[k] = EQ_MAX_DB;
        if (g[k] < -EQ_MAX_DB) g[k] = -EQ_MAX_DB;
    }
    calcular_eq(d, d->eq_activo ^ 1, g);
    d->eq_pendiente = true;                 // el DSP conmuta al inicio del siguiente bloque
    soltar();
    return true;
}

bool dsp_fijar_filtro(dsp_cadena_t *d, filtro_t tipo)
{
    if (tipo >= FILTRO_CANTIDAD) return false;
    tomar();
    if (d->fil_pendiente) { soltar(); return false; }
    calcular_filtro(d, d->fil_activo ^ 1, tipo);
    d->fil_pendiente = true;
    soltar();
    return true;
}

static inline float limitar(float v, uint32_t *recortes)
{
    // Limitador suave: lineal hasta 0.9 y curva tanh hasta 1.0
    const float u = 0.9f, r = 0.1f;
    float a = fabsf(v);
    if (a <= u) return v;
    (*recortes)++;
    float s = u + r * tanhf((a - u) / r);
    return v > 0 ? s : -s;
}

void dsp_procesar(dsp_cadena_t *d, float *x, int n)
{
    // Conmutacion de bancos al inicio del bloque: el estado w pasa al banco nuevo para no cortar la senal
    if (d->eq_pendiente) {
        int nuevo = d->eq_activo ^ 1;
        memcpy(d->eq[nuevo].w, d->eq[d->eq_activo].w, sizeof(d->eq[0].w));
        d->eq_activo = nuevo;
        d->eq_pendiente = false;
    }
    if (d->fil_pendiente) {
        int nuevo = d->fil_activo ^ 1;
        if (d->fil[nuevo].tipo == d->fil[d->fil_activo].tipo) {
            memcpy(d->fil[nuevo].w, d->fil[d->fil_activo].w, sizeof(d->fil[0].w));
        } else {
            memset(d->fil[nuevo].w, 0, sizeof(d->fil[0].w));
            memset(d->fir_delay, 0, sizeof(d->fir_delay));
        }
        d->fil_activo = nuevo;
        d->fil_pendiente = false;
    }

    filtro_bank_t *f = &d->fil[d->fil_activo];
    if (f->tipo == FILTRO_PB_FIR) {
        dsps_fir_f32(&d->fir, x, x, n);
    } else if (f->tipo != FILTRO_NINGUNO) {
        dsps_biquad_f32(x, x, n, f->coef, f->w);
    }

    if (d->eq_on) {
        eq_bank_t *b = &d->eq[d->eq_activo];
        float pre = d->pre[d->eq_activo];
        for (int k = 0; k < n; k++) x[k] *= pre;
        for (int s = 0; s < 3; s++) dsps_biquad_f32(x, x, n, b->coef[s], b->w[s]);
    }

    // Volumen de salida: la voz llega del microfono a unos -30 dBFS y el ecualizador preatenua el
    // refuerzo maximo (P9c), de modo que en Monitorear hace falta ganancia; el limitador evita el recorte.
    float v = d->volumen;
    if (v != 1.0f) {
        for (int k = 0; k < n; k++) x[k] *= v;
    }

    if (d->limitador) {
        for (int k = 0; k < n; k++) x[k] = limitar(x[k], &d->recortes);
    }
}
