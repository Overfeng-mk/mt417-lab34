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
//   volumen <dB>                   ganancia de salida antes del limitador (-40 a +30 dB; 0 por defecto)
//   fuerza <0..3>                  corriente de las salidas BCLK, LRC y DIN (prueba de clics por rebote en los cables)
//   adc                            lectura cruda y en mV (fabrica y polinomio propio) de los tres potenciometros (P9e)
//   bench                          ciclos de esp-dsp optimizado contra C generico, ADPCM y DWT (P8e, P10d, P13b)
//   prueba <obj> [fs] [g m a]      obj = biquad | fir | eq: pasa un barrido (o ruido para eq) y envia entrada y salida
// Formato de la captura: "DATOS <n> <fs>\n", n muestras int16 little-endian, "\nFIN\n"
//   modo <nombre>                  tono | monitor | grabar | reproducir | ram | wavelet
//   estado                         modo, fs, eq, filtro y archivo en uso
//   grabar <wav|adpcm> [s]         graba el microfono en la microSD (P10a); sin s, hasta 'parar'
//   parar                          detiene la grabacion, la reproduccion o la RAM
//   ls                             archivos .wav y .mp3 de la microSD
//   reproducir [n]                 reproduce el archivo n de 'ls' (P11)
//   sig                            siguiente archivo
//   borrar <n|grabaciones>         borra el archivo n de 'ls' o todas las G###.WAV / A###.WAV (no toca MP3)
//   latencia                       latencia de escritura en la microSD de la ultima grabacion (P10a)
//   repr                           estadisticas de la reproduccion (P11c)
//   ram [s]                        graba s segundos (5) en RAM en ADPCM y los reproduce en bucle con EQ (P10e)
//   dac <Hz>                       tono por el DAC interno en GPIO25 (P11e); dac 0 lo apaga
//   wavelet <0|1>                  etapa wavelet en el modo actual (en el modo wavelet siempre esta)
//   umbral <no|suave|duro>         umbral de Donoho-Johnstone en la etapa wavelet (P13d)
//   energias <0|1>                 energia por nivel de la DWT cada 0.5 s (P13c)
//   eco                            latencia parlante -> microfono con un pulso (P12b)
//   carga [s]                      CPU por tarea y nucleo, pila libre y memoria (P12c)
//   resistencia [min]              prueba de resistencia alternando modos (P12d); otra vez la detiene
// Formato de la prueba:  "PRUEBA <n> <fs>\n", bloques de 256 float32 de entrada y 256 de salida, "\nFIN\n"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/uart.h"
#include "driver/gpio.h"
#include "esp_heap_caps.h"
#include "esp_cpu.h"
#include "config.h"
#include "estado.h"
#include "comandos.h"
#include "dsp_cadena.h"
#include "potenciometros.h"
#include "coef_p8.h"
#include "interfaz.h"
#include "sd_io.h"
#include "tarea_dsp.h"
#include "dac_tono.h"
#include "audio_io.h"
#include "ima_adpcm.h"
#include "dwt.h"
#include "wavelet_rt.h"
#include "esp_system.h"
#include "esp_timer.h"

#define UART_CONSOLA UART_NUM_0

// Reserva la memoria de captura: PSRAM si existe; si no, RAM interna hasta el bloque libre mayor menos 16 kB
static uint32_t reservar_captura(uint32_t n)
{
    size_t bytes = (size_t)n * sizeof(int16_t);
    g_estado.cap_buf = heap_caps_malloc(bytes, MALLOC_CAP_SPIRAM);
    if (g_estado.cap_buf) return n;
    size_t mayor = heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL);
    size_t max = mayor > 16384 ? mayor - 16384 : 0;
    if (bytes > max) { bytes = max & ~1u; n = bytes / sizeof(int16_t); }
    g_estado.cap_buf = bytes ? heap_caps_malloc(bytes, MALLOC_CAP_INTERNAL | MALLOC_CAP_8BIT) : NULL;
    return g_estado.cap_buf ? n : 0;
}

static float captura_max_s(void)
{
    size_t psram = heap_caps_get_largest_free_block(MALLOC_CAP_SPIRAM);
    size_t interna = heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL);
    size_t b = psram > interna ? psram : (interna > 16384 ? interna - 16384 : 0);
    return b / 2.0f / g_estado.fs_rx;
}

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
static float *bx, *by;           // se reservan solo durante bench y prueba (no ocupan RAM el resto del tiempo)

static bool reservar_banco(void)
{
    bx = malloc(NB * sizeof(float));
    by = malloc(NB * sizeof(float));
    if (bx && by) return true;
    free(bx); free(by); bx = by = NULL;
    printf("Sin memoria para la prueba\n");
    return false;
}

static void liberar_banco(void) { free(bx); free(by); bx = by = NULL; }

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
static float bfir_coef[FIR_N], bfir_delay[FIR_N + 4];   // esp-dsp usa N + 4
static dsp_cadena_t bcad;

static void f_bq_ae32(void) { dsps_biquad_f32_ae32(bx, by, NB, bq_coef, bq_w); }
static void f_bq_ansi(void) { dsps_biquad_f32_ansi(bx, by, NB, bq_coef, bq_w); }
static void f_fir_ae32(void) { dsps_fir_f32_ae32(&bfir, bx, by, NB); }
static void f_fir_ansi(void) { dsps_fir_f32_ansi(&bfir, bx, by, NB); }
static void f_cadena(void) { memcpy(by, bx, NB * sizeof(float)); dsp_procesar(&bcad, by, NB); }

// IMA ADPCM (P10d): ciclos por muestra al codificar y decodificar un bloque de 505 muestras
static int16_t bpcm[IMA_MUESTRAS_BLOQUE], bdec[IMA_MUESTRAS_BLOQUE];
static uint8_t bblq[IMA_BLOQUE_BYTES];
static ima_estado_t bima;
static void f_ima_cod(void) { bima.pred = 0; bima.indice = 0; ima_codificar_bloque(&bima, bpcm, IMA_MUESTRAS_BLOQUE, bblq); }
static void f_ima_dec(void) { ima_decodificar_bloque(bblq, bdec); }

static void bench_adpcm(void)
{
    for (int k = 0; k < IMA_MUESTRAS_BLOQUE; k++) bpcm[k] = (int16_t)(12000.0f * sinf(0.05f * k) + 3000.0f * sinf(0.31f * k));
    float cod = ciclos(f_ima_cod) / (float)IMA_MUESTRAS_BLOQUE;
    float dec = ciclos(f_ima_dec) / (float)IMA_MUESTRAS_BLOQUE;
    double se = 0, sx = 0;
    for (int k = 0; k < IMA_MUESTRAS_BLOQUE; k++) { double e = bpcm[k] - bdec[k]; se += e * e; sx += (double)bpcm[k] * bpcm[k]; }
    printf("  IMA ADPCM: codificar %.1f, decodificar %.1f ciclos por muestra (SNR del bloque de prueba %.1f dB)\n",
           cod, dec, 10.0 * log10(sx / (se + 1e-9)));
}

// DWT de J = 5 niveles sobre 1024 muestras (P13b): ciclos por trama y error de reconstruccion
#define BW 1024
static float *bw_x, *bw_c, *bw_t;     // apuntan a la memoria de bench
static void f_haar(void) { memcpy(bw_c, bw_x, BW * sizeof(float)); dwt_haar(bw_c, BW, 5, bw_t); }
static void f_ihaar(void) { idwt_haar(bw_c, BW, 5, bw_t); }
static void f_db2(void) { memcpy(bw_c, bw_x, BW * sizeof(float)); dwt_db2(bw_c, BW, 5, bw_t); }
static void f_idb2(void) { idwt_db2(bw_c, BW, 5, bw_t); }
static void f_db2c(void) { memcpy(bw_c, bw_x, BW * sizeof(float)); dwt_db2_convolucion(bw_c, BW, 5, bw_t); }
static void f_copia(void) { memcpy(bw_c, bw_x, BW * sizeof(float)); }

static float error_max(void)
{
    float e = 0;
    for (int k = 0; k < BW; k++) { float d = fabsf(bw_c[k] - bw_x[k]); if (d > e) e = d; }
    return e;
}

static void bench_dwt(void)
{
    float *mem = malloc(4 * BW * sizeof(float));
    if (!mem) { printf("  DWT: sin memoria\n"); return; }
    bw_x = mem; bw_c = mem + BW; bw_t = mem + 2 * BW;
    float *lift = mem + 3 * BW;
    uint32_t semilla = 777;
    for (int k = 0; k < BW; k++) {
        semilla = semilla * 1664525u + 1013904223u;
        bw_x[k] = 0.5f * sinf(0.02f * k) + 0.1f * ((int32_t)semilla / 2147483648.0f);
    }
    uint32_t c_copia = ciclos(f_copia);
    uint32_t c_haar = ciclos(f_haar) - c_copia, c_ihaar;
    f_haar(); c_ihaar = 0;
    { uint32_t c0 = esp_cpu_get_cycle_count(); f_ihaar(); c_ihaar = esp_cpu_get_cycle_count() - c0; }
    float e_haar = error_max();
    uint32_t c_db2 = ciclos(f_db2) - c_copia, c_idb2;
    f_db2();
    { uint32_t c0 = esp_cpu_get_cycle_count(); f_idb2(); c_idb2 = esp_cpu_get_cycle_count() - c0; }
    float e_db2 = error_max();
    f_db2(); memcpy(lift, bw_c, BW * sizeof(float));
    uint32_t c_conv = ciclos(f_db2c) - c_copia;
    float d_conv = 0;
    for (int k = 0; k < BW; k++) { float d = fabsf(bw_c[k] - lift[k]); if (d > d_conv) d_conv = d; }
    float trama_us = BW / 16000.0f * 1e6f;
    float mhz = CONFIG_ESP_DEFAULT_CPU_FREQ_MHZ;
    printf("  DWT J = 5, trama de %d (%.0f us a 16 kHz), ciclos por trama:\n", BW, trama_us);
    printf("    Haar lifting    directa %7lu, inversa %7lu (%.1f us), error de reconstruccion max %.2e\n",
           (unsigned long)c_haar, (unsigned long)c_ihaar, (c_haar + c_ihaar) / mhz, e_haar);
    printf("    db2 lifting     directa %7lu, inversa %7lu (%.1f us), error de reconstruccion max %.2e\n",
           (unsigned long)c_db2, (unsigned long)c_idb2, (c_db2 + c_idb2) / mhz, e_db2);
    printf("    db2 convolucion directa %7lu (%.2f veces lifting), diferencia max con lifting %.2e\n",
           (unsigned long)c_conv, (float)c_conv / c_db2, d_conv);
    free(mem);
}

static void bench(void)
{
    if (!reservar_banco()) return;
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
    liberar_banco();
    bench_adpcm();
    bench_dwt();
}

// ---------------------------------------------------------------- barrido o ruido a traves de la cadena (P8e, P9d)
static void prueba_preparar(const char *obj, float fs, float g1, float g2, float g3)
{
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
}

static void prueba(const char *obj, float fs, float g1, float g2, float g3)
{
    const int n = 32768;
    if (!reservar_banco()) return;
    prueba_preparar(obj, fs, g1, g2, g3);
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
    liberar_banco();
}

static void procesar(char *linea)
{
    char *cmd = strtok(linea, " \t");
    char *a[5];
    for (int k = 0; k < 5; k++) a[k] = strtok(NULL, " \t");
    if (cmd == NULL) return;

    if (strcmp(cmd, "ayuda") == 0) {
        printf("Comandos: tono <Hz> [dBFS] | monitor <0|1> | canal <0|1> | nivel | captura <s> | fs <Hz> | info\n"
               "          eq <0|1> | ganancias <g> <m> <a> | pots <0|1> | filtro <nombre> | limitador <0|1> | volumen <dB>\n"
               "          adc | bench | prueba <biquad|fir|eq> [fs] [g m a]\n"
               "          modo <nombre> | estado | grabar <wav|adpcm> [s] | parar | ls | reproducir [n] | sig\n"
               "          borrar <n|grabaciones> | latencia | repr | ram [s] | dac <Hz> | wavelet <0|1> | umbral <no|suave|duro>\n"
               "          energias <0|1> | eco | carga [s] | resistencia [min]\n"
               "Modos: tono monitor grabar reproducir ram wavelet. Filtros: ninguno pb_biquad pb_fir pa notch voz\n");
    } else if (strcmp(cmd, "tono") == 0 && a[0]) {
        g_estado.tono_hz = atof(a[0]);
        if (a[1]) g_estado.tono_amp = powf(10.0f, atof(a[1]) / 20.0f);
        else if (g_estado.tono_amp == 0.0f) g_estado.tono_amp = 0.25f;
        if (g_estado.tono_hz <= 0.0f) g_estado.tono_amp = 0.0f;
        ui_modo(MODO_TONO);
        printf("OK tono %.1f Hz, amplitud %.4f\n", g_estado.tono_hz, g_estado.tono_amp);
    } else if (strcmp(cmd, "monitor") == 0 && a[0]) {
        ui_modo(atoi(a[0]) ? MODO_MONITOR : MODO_TONO);
        printf("OK monitor %d\n", g_estado.modo == MODO_MONITOR);
    } else if (strcmp(cmd, "canal") == 0 && a[0]) {
        g_estado.canal_mic = atoi(a[0]) ? 1 : 0;
        printf("OK canal %d\n", g_estado.canal_mic);
    } else if (strcmp(cmd, "nivel") == 0) {
        printf("RMS %.1f dBFS, pico %.1f dBFS\n",
               20.0f * log10f(g_estado.nivel_rms * 1.41421356f + 1e-9f),
               20.0f * log10f(g_estado.nivel_pico + 1e-9f));
    } else if (strcmp(cmd, "captura") == 0 && a[0]) {
        if (!g_estado.mic_a_dsp) { printf("La captura necesita un modo con microfono (tono, monitor, grabar...)\n"); return; }
        uint32_t n = reservar_captura((uint32_t)(atof(a[0]) * g_estado.fs_rx));
        if (n == 0) { printf("Sin memoria para la captura\n"); return; }
        g_estado.cap_len = n;
        g_estado.cap_idx = 0;
        g_estado.capturando = true;
        while (g_estado.capturando) vTaskDelay(pdMS_TO_TICKS(20));
        enviar_captura();
        free(g_estado.cap_buf);
        g_estado.cap_buf = NULL;
    } else if (strcmp(cmd, "info") == 0) {
        float carga = 100.0f * g_estado.ciclos_dsp / (CONFIG_ESP_DEFAULT_CPU_FREQ_MHZ * 1e6f * TAM_BLOQUE / g_estado.fs_tx);
        printf("fs %lu Hz, captura maxima %.2f s, RAM interna libre %u B (bloque mayor %u B), PSRAM libre %u B, bloques perdidos %lu\n",
               (unsigned long)g_estado.fs_tx, captura_max_s(),
               (unsigned)heap_caps_get_free_size(MALLOC_CAP_INTERNAL),
               (unsigned)heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL),
               (unsigned)heap_caps_get_free_size(MALLOC_CAP_SPIRAM),
               (unsigned long)g_estado.bloques_perdidos);
        printf("DSP: %lu ciclos por bloque (%.1f %% del nucleo 1), eq %d (%.1f / %.1f / %.1f dB), filtro %s, recortes %lu\n",
               (unsigned long)g_estado.ciclos_dsp, carga, g_dsp.eq_on,
               g_dsp.g_db[0], g_dsp.g_db[1], g_dsp.g_db[2],
               FILTRO_NOMBRES[g_dsp.fil[g_dsp.fil_activo].tipo], (unsigned long)g_dsp.recortes);
        printf("Modo %s, subdesbordes del I2S1 %lu, reinicios %lu (ultimo motivo %d)\n", MODO_NOMBRES[g_estado.modo],
               (unsigned long)audio_subdesbordes(), (unsigned long)ui_reinicios(), (int)esp_reset_reason());
        if (g_estado.wavelet_on) printf("Wavelet: %lu ciclos por trama de 1024 (max %lu), umbral %s\n",
                                        (unsigned long)g_estado.ciclos_wavelet, (unsigned long)g_estado.ciclos_wavelet_max,
                                        UMBRAL_NOMBRES[g_estado.umbral]);
    } else if (strcmp(cmd, "fs") == 0 && a[0]) {
        uint32_t fs = (uint32_t)atoi(a[0]);
        if (fs < 8000 || fs > 48000) { printf("fs entre 8000 y 48000 Hz\n"); return; }
        g_estado.fs_pedida = fs;
        for (int t = 0; t < 2000 && (g_estado.fs_rx != fs || (g_estado.mic_a_dsp && g_estado.fs_tx != fs)); t += 5)
            vTaskDelay(pdMS_TO_TICKS(5));
        g_estado.bloques_perdidos = 0;
        printf("OK fs %lu Hz (captura maxima %.2f s)\n", (unsigned long)fs, captura_max_s());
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
    } else if (strcmp(cmd, "volumen") == 0 && a[0]) {
        float db = atof(a[0]);
        if (db > 30.0f) db = 30.0f;
        if (db < -40.0f) db = -40.0f;
        g_dsp.volumen = powf(10.0f, db / 20.0f);
        printf("OK volumen %.1f dB\n", db);
    } else if (strcmp(cmd, "fuerza") == 0 && a[0]) {
        // Corriente de salida de BCLK, LRC y DIN (0 = ~5 mA ... 3 = ~40 mA; por defecto 2). Con cables largos en la
        // perfboard, flancos mas lentos (0 o 1) reducen el rebote en las lineas I2S que puede producir clics.
        int n = atoi(a[0]);
        if (n < 0 || n > 3) { printf("Uso: fuerza <0..3>\n"); return; }
        const int pines[3] = {PIN_AMP_BCLK, PIN_AMP_LRC, PIN_AMP_DIN};
        for (int k = 0; k < 3; k++) gpio_set_drive_capability(pines[k], (gpio_drive_cap_t)n);
        printf("OK fuerza %d en BCLK, LRC y DIN\n", n);
    } else if (strcmp(cmd, "limitador") == 0 && a[0]) {
        g_dsp.limitador = atoi(a[0]) != 0;
        printf("OK limitador %d\n", g_dsp.limitador);
    } else if (strcmp(cmd, "adc") == 0) {
        const char *nom[3] = {"graves", "medios", "agudos"};
        for (int k = 0; k < 3; k++) {
            int crudo, mv;
            pots_leer(k, &crudo, &mv);
            printf("%s: crudo %d, fabrica %d mV, polinomio %d mV\n", nom[k], crudo, mv, pots_mv_polinomio(crudo));
        }
    } else if (strcmp(cmd, "bench") == 0) {
        bench();
    } else if (strcmp(cmd, "prueba") == 0 && a[0]) {
        float fs = a[1] ? atof(a[1]) : FS_GRABACION;
        prueba(a[0], fs, a[2] ? atof(a[2]) : 0, a[3] ? atof(a[3]) : 0, a[4] ? atof(a[4]) : 0);
    } else if (strcmp(cmd, "modo") == 0 && a[0]) {
        int m = -1;
        for (int k = 0; k < MODO_CANTIDAD; k++) if (strcmp(a[0], MODO_NOMBRES[k]) == 0) m = k;
        if (m < 0) { printf("Modos: tono monitor grabar reproducir ram wavelet\n"); return; }
        ui_modo((modo_t)m);
    } else if (strcmp(cmd, "estado") == 0) {
        ui_imprimir_estado();
    } else if (strcmp(cmd, "grabar") == 0) {
        bool adpcm = a[0] && strcmp(a[0], "adpcm") == 0;
        ui_grabar(adpcm, a[1] ? atof(a[1]) : 0);
    } else if (strcmp(cmd, "parar") == 0) {
        ui_parar();
    } else if (strcmp(cmd, "ls") == 0) {
        if (!sd_montada()) { printf("No hay microSD montada\n"); return; }
        int n = sd_listar();
        for (int k = 0; k < n; k++) printf("%2d %s\n", k, sd_archivo(k));
        printf("%d archivo(s)\n", n);
    } else if (strcmp(cmd, "borrar") == 0 && a[0]) {
        if (!sd_montada()) { printf("No hay microSD montada\n"); return; }
        bool todas = strcmp(a[0], "grabaciones") == 0;
        int n = sd_borrar(todas ? -1 : atoi(a[0]), todas);
        if (n < 0) printf("La microSD esta ocupada: 'parar' primero\n");
        else printf("%d archivo(s) borrado(s); 'ls' para ver la lista\n", n);
    } else if (strcmp(cmd, "reproducir") == 0) {
        ui_reproducir(a[0] ? atoi(a[0]) : g_estado.repr_indice);
    } else if (strcmp(cmd, "sig") == 0) {
        ui_siguiente();
    } else if (strcmp(cmd, "latencia") == 0) {
        sd_imprimir_estadisticas();
    } else if (strcmp(cmd, "repr") == 0) {
        tarea_dsp_imprimir_repr();
    } else if (strcmp(cmd, "ram") == 0) {
        tarea_dsp_imprimir_ram();
        ui_ram(a[0] ? (uint32_t)atoi(a[0]) : 5);
    } else if (strcmp(cmd, "dac") == 0 && a[0]) {
        if (!dac_tono((uint32_t)atoi(a[0]))) printf("El DAC no acepto %s Hz\n", a[0]);
        else if (atoi(a[0]) == 0) printf("OK dac apagado\n");
    } else if (strcmp(cmd, "wavelet") == 0 && a[0]) {
        g_estado.wavelet_on = atoi(a[0]) != 0 || g_estado.modo == MODO_WAVELET;
        printf("OK wavelet %d (retardo de %d muestras = %.1f ms)\n", g_estado.wavelet_on, WRT_N,
               WRT_N * 1e3f / g_estado.fs_tx);
    } else if (strcmp(cmd, "umbral") == 0 && a[0]) {
        int u = -1;
        for (int k = 0; k < 3; k++) if (strcmp(a[0], UMBRAL_NOMBRES[k]) == 0) u = k;
        if (u < 0) { printf("umbral no | suave | duro\n"); return; }
        g_estado.umbral = (umbral_t)u;
        printf("OK umbral %s\n", UMBRAL_NOMBRES[u]);
    } else if (strcmp(cmd, "energias") == 0 && a[0]) {
        g_estado.energias_on = atoi(a[0]) != 0;
        if (g_estado.energias_on) {
            if (!g_estado.wavelet_on) printf("Aviso: la etapa wavelet esta apagada ('wavelet 1' o 'modo wavelet')\n");
            printf("Bandas a %lu Hz:", (unsigned long)g_estado.fs_tx);
            const char *nom[6] = {"a5", "d5", "d4", "d3", "d2", "d1"};
            for (int j = 0; j <= WRT_J; j++) {
                float f1, f2;
                wrt_banda(j, g_estado.fs_tx, &f1, &f2);
                printf(" %s %.0f-%.0f", nom[j], f1, f2);
            }
            printf(" Hz\n");
        }
    } else if (strcmp(cmd, "eco") == 0) {
        if (!g_estado.mic_a_dsp) { printf("El eco necesita un modo con microfono\n"); return; }
        g_estado.eco_pedido = true;
    } else if (strcmp(cmd, "carga") == 0) {
        ui_carga(a[0] ? atoi(a[0]) : 2);
    } else if (strcmp(cmd, "resistencia") == 0) {
        ui_resistencia(a[0] ? atoi(a[0]) : 30);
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
        static int64_t ultimo = 0;
        int64_t ahora = esp_timer_get_time();
        if (g_estado.energias_on && ahora - ultimo > 500000) {
            ultimo = ahora;
            printf("ENERGIA dB a5 %.1f d5 %.1f d4 %.1f d3 %.1f d2 %.1f d1 %.1f\n",
                   g_estado.energias_db[0], g_estado.energias_db[1], g_estado.energias_db[2],
                   g_estado.energias_db[3], g_estado.energias_db[4], g_estado.energias_db[5]);
        }
        if (uart_read_bytes(UART_CONSOLA, &c, 1, pdMS_TO_TICKS(50)) == 1) {
            // Enter puede llegar como CR (monitor de VS Code en Windows), LF (MATLAB) o CR LF
            if (c == '\r' || c == '\n') {
                if (len == 0) continue;
                linea[len] = 0;
                procesar(linea);
                len = 0;
            } else if (c == 8 || c == 127) {           // retroceso
                if (len > 0) len--;
            } else if (len < (int)sizeof(linea) - 1) {
                linea[len++] = (char)c;
            }
        }
    }
}
