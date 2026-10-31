// Lectura de los potenciometros por ADC1 con la calibracion de fabrica (eFuse), filtrado y control de cambios (P9e).
// Se probo un polinomio propio de grado 3: en la validacion con 15 puntos nuevos (Erick, 29/10) fue peor que la
// calibracion de fabrica (137 mV contra 47 mV de error maximo), asi que solo se conserva para comparar en "adc".
#include "potenciometros.h"
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "esp_idf_version.h"
#include "esp_adc/adc_oneshot.h"
#include "esp_adc/adc_cali.h"
#include "esp_adc/adc_cali_scheme.h"
#include "esp_log.h"
#include "config.h"
#include "estado.h"
#include "dsp_cadena.h"

#if ESP_IDF_VERSION >= ESP_IDF_VERSION_VAL(5, 2, 0)
#define ATENUACION ADC_ATTEN_DB_12
#else
#define ATENUACION ADC_ATTEN_DB_11
#endif

// GPIO34 = ADC1_CH6, GPIO36 = ADC1_CH0, GPIO39 = ADC1_CH3 (tabla 1 de la guia)
static const adc_channel_t CANALES[3] = {ADC_CHANNEL_6, ADC_CHANNEL_0, ADC_CHANNEL_3};
// Tramo util de la tension calibrada: con 12 dB de atenuacion el ADC del ESP32 no distingue cerca de 0 V ni
// sobre ~3.1 V (la calibracion de fabrica satura en ~3130 mV), asi que los extremos del potenciometro se
// saturan a -12 y +12 dB. Centro en 1625 mV: con el ~+25 mV de sesgo de fabrica, el centro de la perilla cae en la
// zona muerta de 0 dB.
#define MV_MIN     150.0f
#define MV_MAX     3100.0f
#define ZONA_MUERTA_DB  0.75f     // alrededor del centro se fuerza 0 dB
#define HISTERESIS_DB   0.25f     // no se recalcula por cambios menores
#define PASO_MAX_DB     1.0f      // cambio maximo por actualizacion (cada 20 ms): evita saltos audibles

// Polinomio de grado 3 de codigo crudo a mV ajustado en MATLAB (p9e_adc.m) con 5 puntos, dos de ellos en las zonas
// donde el ADC satura (0 V y 3.3 V): por eso falla en los extremos. Coeficientes de datos/resultados/P9e.txt.
static const float POLI[4] = {5.03813e-09f, -5.99031e-05f, 0.965768f, 4.22414f};

static const char *TAG = "pots";
static adc_oneshot_unit_handle_t adc;
static adc_cali_handle_t cali;
static bool cali_ok = false;
extern dsp_cadena_t g_dsp;

void pots_init(void)
{
    adc_oneshot_unit_init_cfg_t u = { .unit_id = ADC_UNIT_1 };
    ESP_ERROR_CHECK(adc_oneshot_new_unit(&u, &adc));
    adc_oneshot_chan_cfg_t cc = { .atten = ATENUACION, .bitwidth = ADC_BITWIDTH_12 };
    for (int k = 0; k < 3; k++) ESP_ERROR_CHECK(adc_oneshot_config_channel(adc, CANALES[k], &cc));
#if ADC_CALI_SCHEME_LINE_FITTING_SUPPORTED
    adc_cali_line_fitting_config_t lc = { .unit_id = ADC_UNIT_1, .atten = ATENUACION, .bitwidth = ADC_BITWIDTH_12 };
    cali_ok = adc_cali_create_scheme_line_fitting(&lc, &cali) == ESP_OK;
#endif
    if (!cali_ok) ESP_LOGW(TAG, "Sin calibracion de fabrica (eFuse): se usa la conversion lineal nominal");
}

int pots_mv_polinomio(int crudo)
{
    float c = (float)crudo;
    float v = ((POLI[0] * c + POLI[1]) * c + POLI[2]) * c + POLI[3];     // Horner
    if (v < 0.0f) v = 0.0f;
    if (v > 3300.0f) v = 3300.0f;
    return (int)lrintf(v);
}

int pots_mv_fabrica(int crudo)
{
    int mv = crudo * 3100 / 4095;
    if (cali_ok) adc_cali_raw_to_voltage(cali, crudo, &mv);
    return mv;
}

void pots_leer(int canal, int *crudo, int *mv)
{
    // 16 lecturas promediadas: baja el ruido del ADC unos 12 dB
    int suma = 0, r = 0;
    for (int k = 0; k < 16; k++) {
        adc_oneshot_read(adc, CANALES[canal], &r);
        suma += r;
    }
    *crudo = suma / 16;
    *mv = pots_mv_fabrica(*crudo);
}

static float mv_a_db(float mv)
{
    float g = -EQ_MAX_DB + 2.0f * EQ_MAX_DB * (mv - MV_MIN) / (MV_MAX - MV_MIN);
    if (g > EQ_MAX_DB) g = EQ_MAX_DB;
    if (g < -EQ_MAX_DB) g = -EQ_MAX_DB;
    if (fabsf(g) < ZONA_MUERTA_DB) g = 0.0f;
    return g;
}

void pots_tarea(void *p)
{
    float mv_f[3] = {0}, aplicado[3] = {0};
    bool primera = true;
    while (1) {
        vTaskDelay(pdMS_TO_TICKS(20));
        if (!g_estado.pots_activos) { primera = true; continue; }
        bool cambio = false;
        float objetivo[3];
        for (int k = 0; k < 3; k++) {
            int crudo, mv;
            pots_leer(k, &crudo, &mv);
            // paso-bajo de primer orden de la lectura (constante de tiempo de unos 100 ms)
            mv_f[k] = primera ? mv : mv_f[k] + 0.2f * (mv - mv_f[k]);
            objetivo[k] = mv_a_db(mv_f[k]);
            if (fabsf(objetivo[k] - aplicado[k]) > HISTERESIS_DB) cambio = true;
        }
        primera = false;
        if (!cambio) continue;
        float nuevo[3];
        for (int k = 0; k < 3; k++) {
            float d = objetivo[k] - aplicado[k];
            if (d > PASO_MAX_DB) d = PASO_MAX_DB;
            if (d < -PASO_MAX_DB) d = -PASO_MAX_DB;
            nuevo[k] = aplicado[k] + d;
        }
        if (dsp_fijar_eq(&g_dsp, nuevo[0], nuevo[1], nuevo[2])) {
            for (int k = 0; k < 3; k++) aplicado[k] = nuevo[k];
        }
    }
}
