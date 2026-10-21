// Comandos por el puerto serie (921600 baudios, fin de linea \n):
//   ayuda                          lista de comandos
//   tono <Hz> [dBFS]               tono por el amplificador (tono 0 = silencio)
//   monitor <0|1>                  microfono -> parlante
//   canal <0|1>                    canal del microfono (0 izquierdo, 1 derecho)
//   nivel                          RMS y pico del microfono en dBFS
//   captura <segundos>             graba el microfono y lo envia en binario
//   fs <Hz>                        cambia la frecuencia de muestreo de entrada y salida (8000 a 48000)
//   info                           memoria libre, bloques perdidos y carga del DSP
//   eq <0|1>                       activa o desactiva el ecualizador
//   ganancias <g> <m> <a>          ganancias del ecualizador en dB (desactiva los potenciometros)
//   pots <0|1>                     ganancias desde los potenciometros
//   filtro <nombre>                ninguno | pb_biquad | pb_fir | pa | notch | voz
//   limitador <0|1>                limitador suave a la salida
//   adc                            lectura cruda y calibrada de los tres potenciometros (P9e)
//   bench                          ciclos por muestra de esp-dsp optimizado contra C generico (P8e, P9b)
//   prueba <obj> [fs] [g m a]      obj = biquad | fir | eq: pasa un barrido (o ruido para eq) y envia entrada y salida
// Formato de la captura: "DATOS <n> <fs>\n", n muestras int16 little-endian, "\nFIN\n"
// Formato de la prueba:  "PRUEBA <n> <fs>\n", bloques de 256 float32 de entrada y 256 de salida, "\nFIN\n"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/uart.h"
#include "esp_heap_caps.h"
#include "esp_cpu.h"
#include "config.h"
#include "estado.h"
#include "comandos.h"
#include "dsp_cadena.h"
#include "potenciometros.h"
#include "coef_p8.h"

#define UART_CONSOLA UART_NUM_0
extern dsp_cadena_t g_dsp;

static void enviar_captura(void)
{
    char cab[48];
    int len = snprintf(cab, sizeof(cab), "DATOS %lu %lu\n", (unsigned long)g_estado.cap_len, (unsigned long)g_estado.fs_rx);
    fflush(stdout);
    uart_write_bytes(UART_CONSOLA, cab, len);
    const char *p = (const char *)g_estado.cap_buf;
    size_t total = g_estado.cap_len * sizeof(int16_t);
    for (size_t k = 0; k < total; k += 1024) {
        size_t trozo = (total - k) > 1024 ? 1024 : (total - k);
        uart_write_bytes(UART_CONSOLA, p + k, trozo);
    }
    uart_write_bytes(UART_CONSOLA, "\nFIN\n", 5);
    uart_wait_tx_done(UART_CONSOLA, pdMS_TO_TICKS(5000));
}

// ---------------------------------------------------------------- medicion de ciclos (P8e)
#define NB 1024
static float bx[NB], by[NB];

static uint32_t ciclos(void (*f)(void))
{
    uint32_t mejor = UINT32_MAX;
    for (int r = 0; r < 5; r++) {               // el minimo de 5 corridas quita interrupciones y cache
        uint32_t c0 = esp_cpu_get_cycle_count();
        f();
        uint32_t c = esp_cpu_get_cycle_count() - c0;
        if (c < mejor) mejor = c;
    }
    return mejor;
}

static float bq_coef[5], bq_w[2];
static fir_f32_t bfir;
static float bfir_coef[FIR_N], bfir_delay[FIR_N];
static dsp_cadena_t bcad;

static void f_bq_ae32(void) { dsps_biquad_f32_ae32(bx, by, NB, bq_coef, bq_w); }
static void f_bq_ansi(void) { dsps_biquad_f32_ansi(bx, by, NB, bq_coef, bq_w); }
static void f_fir_ae32(void) { dsps_fir_f32_ae32(&bfir, bx, by, NB); }
static void f_fir_ansi(void) { dsps_fir_f32_ansi(&bfir, bx, by, NB); }
static void f_cadena(void) { memcpy(by, bx, sizeof(by)); dsp_procesar(&bcad, by, NB); }

static void bench(void)
{
    for (int k = 0; k < NB; k++) bx[k] = 0.5f * sinf(0.01f * k);
    memcpy(bq_coef, BIQUAD_PB4K_16K, sizeof(bq_coef));
    memset(bq_w, 0, sizeof(bq_w));
    for (int k = 0; k < FIR_N; k++) bfir_coef[k] = FIR_PB4K_16K[FIR_N - 1 - k];
    dsps_fir_init_f32(&bfir, bfir_coef, bfir_delay, FIR_N);
    printf("Ciclos por muestra (bloques de %d, CPU a %d MHz):\n", NB, CONFIG_ESP_DEFAULT_CPU_FREQ_MHZ);
    printf("  biquad  dsps_biquad_f32_ae32 %6.1f   dsps_biquad_f32_ansi %6.1f\n",
           ciclos(f_bq_ae32) / (float)NB, ciclos(f_bq_ansi) / (float)NB);
    printf("  FIR 65  dsps_fir_f32_ae32    %6.1f   dsps_fir_f32_ansi    %6.1f\n",
           ciclos(f_fir_ae32) / (float)NB, ciclos(f_fir_ansi) / (float)NB);
    dsp_init(&bcad, FS_GRABACION);
    bcad.eq_on = true;
    dsp_fijar_eq(&bcad, 6, -6, 6);
    printf("  cadena: ecualizador (3 biquads + preatenuacion + limitador) %6.1f\n", ciclos(f_cadena) / (float)NB);
    dsp_fijar_filtro(&bcad, FILTRO_PB_FIR);
    f_cadena();                                  // conmuta el filtro
    printf("  cadena: FIR 65 + ecualizador + limitador                   %6.1f\n", ciclos(f_cadena) / (float)NB);
    printf("  presupuesto a %d Hz: %.0f ciclos por muestra en un nucleo\n", FS_GRABACION,
           CONFIG_ESP_DEFAULT_CPU_FREQ_MHZ * 1e6f / FS_GRABACION);
}

// ---------------------------------------------------------------- barrido o ruido a traves de la cadena (P8e, P9d)
static void prueba(const char *obj, float fs, float g1, float g2, float g3)
{
    const int n = 32768;
    dsp_init(&bcad, fs);
    bcad.limitador = false;
    if (strcmp(obj, "biquad") == 0) {
        dsp_fijar_filtro(&bcad, FILTRO_PB_BIQUAD);
    } else if (strcmp(obj, "fir") == 0) {
        dsp_fijar_filtro(&bcad, FILTRO_PB_FIR);
    } else {
        bcad.eq_on = true;
        dsp_fijar_eq(&bcad, g1, g2, g3);
    }
    char cab[48];
    int len = snprintf(cab, sizeof(cab), "PRUEBA %d %d\n", n, (int)fs);
    fflush(stdout);
    uart_write_bytes(UART_CONSOLA, cab, len);
    bool ruido = strcmp(obj, "eq") == 0;
    uint32_t semilla = 12345;
    double fase = 0.0, f1 = 20.0, f2 = 0.45 * fs, T = n / fs;
    for (int k0 = 0; k0 < n; k0 += 256) {
        for (int k = 0; k < 256; k++) {
            double t = (k0 + k) / fs;
            if (ruido) {
                semilla = semilla * 1664525u + 1013904223u;          // ruido blanco uniforme
                bx[k] = 0.25f * ((int32_t)semilla / 2147483648.0f);
            } else {
                // barrido logaritmico: f(t) = f1 (f2/f1)^(t/T)
                double f = f1 * pow(f2 / f1, t / T);
                fase += 2.0 * M_PI * f / fs;
                bx[k] = 0.5f * (float)sin(fase);
            }
        }
        memcpy(by, bx, 256 * sizeof(float));
        dsp_procesar(&bcad, by, 256);
        uart_write_bytes(UART_CONSOLA, (const char *)bx, 256 * sizeof(float));
        uart_write_bytes(UART_CONSOLA, (const char *)by, 256 * sizeof(float));
    }
    uart_write_bytes(UART_CONSOLA, "\nFIN\n", 5);
    uart_wait_tx_done(UART_CONSOLA, pdMS_TO_TICKS(5000));
}

static void procesar(char *linea)
{
    char *cmd = strtok(linea, " \t");
    char *a[5];
    for (int k = 0; k < 5; k++) a[k] = strtok(NULL, " \t");
    if (cmd == NULL) return;

    if (strcmp(cmd, "ayuda") == 0) {
        printf("Comandos: tono <Hz> [dBFS] | monitor <0|1> | canal <0|1> | nivel | captura <s> | fs <Hz> | info\n"
               "          eq <0|1> | ganancias <g> <m> <a> | pots <0|1> | filtro <nombre> | limitador <0|1>\n"
               "          adc | bench | prueba <biquad|fir|eq> [fs] [g m a]\n"
               "Filtros: ninguno pb_biquad pb_fir pa notch voz\n");
    } else if (strcmp(cmd, "tono") == 0 && a[0]) {
        g_estado.tono_hz = atof(a[0]);
        if (a[1]) g_estado.tono_amp = powf(10.0f, atof(a[1]) / 20.0f);
        else if (g_estado.tono_amp == 0.0f) g_estado.tono_amp = 0.25f;
        if (g_estado.tono_hz <= 0.0f) g_estado.tono_amp = 0.0f;
        g_estado.monitor = false;
        printf("OK tono %.1f Hz, amplitud %.4f\n", g_estado.tono_hz, g_estado.tono_amp);
    } else if (strcmp(cmd, "monitor") == 0 && a[0]) {
        g_estado.monitor = atoi(a[0]) != 0;
        printf("OK monitor %d\n", g_estado.monitor);
    } else if (strcmp(cmd, "canal") == 0 && a[0]) {
        g_estado.canal_mic = atoi(a[0]) ? 1 : 0;
        printf("OK canal %d\n", g_estado.canal_mic);
    } else if (strcmp(cmd, "nivel") == 0) {
        printf("RMS %.1f dBFS, pico %.1f dBFS\n",
               20.0f * log10f(g_estado.nivel_rms * 1.41421356f + 1e-9f),
               20.0f * log10f(g_estado.nivel_pico + 1e-9f));
    } else if (strcmp(cmd, "captura") == 0 && a[0]) {
        uint32_t n = (uint32_t)(atof(a[0]) * g_estado.fs_rx);
        if (n > g_estado.cap_max) n = g_estado.cap_max;
        g_estado.cap_len = n;
        g_estado.cap_idx = 0;
        g_estado.capturando = true;
        while (g_estado.capturando) vTaskDelay(pdMS_TO_TICKS(20));
        enviar_captura();
    } else if (strcmp(cmd, "info") == 0) {
        float carga = 100.0f * g_estado.ciclos_dsp / (CONFIG_ESP_DEFAULT_CPU_FREQ_MHZ * 1e6f * TAM_BLOQUE / g_estado.fs_tx);
        printf("fs %lu Hz, captura maxima %.2f s, RAM interna libre %u B (bloque mayor %u B), PSRAM libre %u B, bloques perdidos %lu\n",
               (unsigned long)g_estado.fs_tx, (float)g_estado.cap_max / g_estado.fs_rx,
               (unsigned)heap_caps_get_free_size(MALLOC_CAP_INTERNAL),
               (unsigned)heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL),
               (unsigned)heap_caps_get_free_size(MALLOC_CAP_SPIRAM),
               (unsigned long)g_estado.bloques_perdidos);
        printf("DSP: %lu ciclos por bloque (%.1f %% del nucleo 1), eq %d (%.1f / %.1f / %.1f dB), filtro %s, recortes %lu\n",
               (unsigned long)g_estado.ciclos_dsp, carga, g_dsp.eq_on,
               g_dsp.g_db[0], g_dsp.g_db[1], g_dsp.g_db[2],
               FILTRO_NOMBRES[g_dsp.fil[g_dsp.fil_activo].tipo], (unsigned long)g_dsp.recortes);
    } else if (strcmp(cmd, "fs") == 0 && a[0]) {
        uint32_t fs = (uint32_t)atoi(a[0]);
        if (fs < 8000 || fs > 48000) { printf("fs entre 8000 y 48000 Hz\n"); return; }
        g_estado.fs_pedida = fs;
        while (g_estado.fs_rx != fs || g_estado.fs_tx != fs) vTaskDelay(pdMS_TO_TICKS(5));
        g_estado.bloques_perdidos = 0;
        printf("OK fs %lu Hz (captura maxima %.2f s)\n", (unsigned long)fs, (float)g_estado.cap_max / fs);
    } else if (strcmp(cmd, "eq") == 0 && a[0]) {
        g_dsp.eq_on = atoi(a[0]) != 0;
        printf("OK eq %d\n", g_dsp.eq_on);
    } else if (strcmp(cmd, "ganancias") == 0 && a[2]) {
        g_estado.pots_activos = false;
        while (!dsp_fijar_eq(&g_dsp, atof(a[0]), atof(a[1]), atof(a[2]))) vTaskDelay(1);
        printf("OK ganancias %.1f %.1f %.1f dB, preatenuacion %.1f dB\n", g_dsp.g_db[0], g_dsp.g_db[1], g_dsp.g_db[2],
               g_dsp.pre_db);
    } else if (strcmp(cmd, "pots") == 0 && a[0]) {
        g_estado.pots_activos = atoi(a[0]) != 0;
        printf("OK pots %d\n", g_estado.pots_activos);
    } else if (strcmp(cmd, "filtro") == 0 && a[0]) {
        int t = -1;
        for (int k = 0; k < FILTRO_CANTIDAD; k++) if (strcmp(a[0], FILTRO_NOMBRES[k]) == 0) t = k;
        if (t < 0) { printf("Filtro desconocido\n"); return; }
        while (!dsp_fijar_filtro(&g_dsp, (filtro_t)t)) vTaskDelay(1);
        printf("OK filtro %s\n", FILTRO_NOMBRES[t]);
    } else if (strcmp(cmd, "limitador") == 0 && a[0]) {
        g_dsp.limitador = atoi(a[0]) != 0;
        printf("OK limitador %d\n", g_dsp.limitador);
    } else if (strcmp(cmd, "adc") == 0) {
        const char *nom[3] = {"graves", "medios", "agudos"};
        for (int k = 0; k < 3; k++) {
            int crudo, mv;
            pots_leer(k, &crudo, &mv);
            printf("%s: crudo %d, %d mV\n", nom[k], crudo, mv);
        }
    } else if (strcmp(cmd, "bench") == 0) {
        bench();
    } else if (strcmp(cmd, "prueba") == 0 && a[0]) {
        float fs = a[1] ? atof(a[1]) : FS_GRABACION;
        prueba(a[0], fs, a[2] ? atof(a[2]) : 0, a[3] ? atof(a[3]) : 0, a[4] ? atof(a[4]) : 0);
    } else {
        printf("Comando no reconocido. Escribe 'ayuda'.\n");
    }
}

void comandos_tarea(void *p)
{
    uart_driver_install(UART_CONSOLA, 1024, 0, 0, NULL, 0);
    char linea[96];
    int len = 0;
    uint8_t c;
    while (1) {
        if (uart_read_bytes(UART_CONSOLA, &c, 1, portMAX_DELAY) == 1) {
            if (c == '\r') continue;
            if (c == '\n') {
                linea[len] = 0;
                procesar(linea);
                len = 0;
            } else if (len < (int)sizeof(linea) - 1) {
                linea[len++] = (char)c;
            }
        }
    }
}
