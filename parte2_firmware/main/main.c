// MT417 Lab 3-4, Parte II: firmware base y de medicion
// Nucleo 0: E/S (I2S RX, interfaz, potenciometros). Nucleo 1: DSP (filtro, ecualizador y limitador).
#include <string.h>
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "freertos/queue.h"
#include "esp_heap_caps.h"
#include "esp_log.h"
#include "esp_cpu.h"
#include "config.h"
#include "estado.h"
#include "audio_io.h"
#include "comandos.h"
#include "dsp_cadena.h"
#include "potenciometros.h"

static const char *TAG = "main";

typedef struct {
    float x[TAM_BLOQUE];
} bloque_t;

estado_t g_estado = {
    .monitor = false,
    .tono_hz = 1000.0f,
    .tono_amp = 0.25f,
    .canal_mic = 0,
    .fs_pedida = FS_GRABACION,
    .fs_rx = FS_GRABACION,
    .fs_tx = FS_GRABACION,
};

static QueueHandle_t q_entrada;
dsp_cadena_t g_dsp;                 // cadena de la tarea DSP (la interfaz solo escribe sus bancos inactivos)

// Nucleo 0: microfono -> cola de entrada
static void task_i2s_rx(void *p)
{
    bloque_t b;
    while (1) {
        if (g_estado.fs_rx != g_estado.fs_pedida) {
            uint32_t fs = g_estado.fs_pedida;
            audio_rx_fijar_fs(fs);
            g_estado.fs_rx = fs;
        }
        audio_leer_bloque(b.x, g_estado.canal_mic);
        float suma = 0.0f, pico = 0.0f;
        for (int n = 0; n < TAM_BLOQUE; n++) {
            suma += b.x[n] * b.x[n];
            if (fabsf(b.x[n]) > pico) pico = fabsf(b.x[n]);
        }
        g_estado.nivel_rms = sqrtf(suma / TAM_BLOQUE);
        g_estado.nivel_pico = pico;
        if (xQueueSend(q_entrada, &b, 0) != pdTRUE) {
            g_estado.bloques_perdidos++;
        }
    }
}

// Nucleo 1: procesamiento y salida al amplificador
static void task_dsp(void *p)
{
    bloque_t b;
    float y[TAM_BLOQUE];
    float fase = 0.0f;
    while (1) {
        xQueueReceive(q_entrada, &b, portMAX_DELAY);
        if (g_estado.fs_tx != g_estado.fs_pedida) {
            uint32_t fs = g_estado.fs_pedida;
            audio_tx_fijar_fs(fs);
            dsp_fijar_fs(&g_dsp, fs);               // los coeficientes dependen de fs (P9b)
            g_estado.fs_tx = fs;
        }

        if (g_estado.capturando) {
            for (int n = 0; n < TAM_BLOQUE && g_estado.cap_idx < g_estado.cap_len; n++) {
                float v = b.x[n] * 32767.0f;
                if (v > 32767.0f) v = 32767.0f;
                if (v < -32768.0f) v = -32768.0f;
                g_estado.cap_buf[g_estado.cap_idx++] = (int16_t)lrintf(v);
            }
            if (g_estado.cap_idx >= g_estado.cap_len) g_estado.capturando = false;
        }

        if (g_estado.monitor) {
            memcpy(y, b.x, sizeof(y));
        } else {
            float df = 2.0f * (float)M_PI * g_estado.tono_hz / g_estado.fs_tx;
            for (int n = 0; n < TAM_BLOQUE; n++) {
                y[n] = g_estado.tono_amp * sinf(fase);
                fase += df;
                if (fase > 2.0f * (float)M_PI) fase -= 2.0f * (float)M_PI;
            }
        }
        uint32_t c0 = esp_cpu_get_cycle_count();
        dsp_procesar(&g_dsp, y, TAM_BLOQUE);         // filtro seleccionado -> ecualizador -> limitador
        g_estado.ciclos_dsp = esp_cpu_get_cycle_count() - c0;
        audio_escribir_bloque(y, TAM_BLOQUE);
    }
}

void app_main(void)
{
    // Memoria de captura: PSRAM si existe, si no un buffer pequeno en RAM interna
    uint32_t max_muestras = CAPTURA_MAX_S * FS_GRABACION;
    g_estado.cap_buf = heap_caps_malloc(max_muestras * sizeof(int16_t), MALLOC_CAP_SPIRAM);
    if (g_estado.cap_buf == NULL) {
        max_muestras = 2 * FS_GRABACION;
        g_estado.cap_buf = heap_caps_malloc(max_muestras * sizeof(int16_t), MALLOC_CAP_8BIT);
        ESP_LOGW(TAG, "Sin PSRAM: captura limitada a 2 s");
    }
    g_estado.cap_max = max_muestras;

    dsp_init(&g_dsp, FS_GRABACION);
    pots_init();
    audio_io_init(FS_GRABACION);
    q_entrada = xQueueCreate(8, sizeof(bloque_t));

    xTaskCreatePinnedToCore(task_i2s_rx, "i2s_rx", 4096, NULL, 6, NULL, 0);
    xTaskCreatePinnedToCore(task_dsp, "dsp", 4096, NULL, 5, NULL, 1);
    xTaskCreatePinnedToCore(comandos_tarea, "ui", 6144, NULL, 3, NULL, 0);
    xTaskCreatePinnedToCore(pots_tarea, "pots", 3072, NULL, 2, NULL, 0);
    // task_sd_io se agrega en el Problema 10

    ESP_LOGI(TAG, "Listo: fs = %d Hz, captura maxima %lu muestras. Escribe 'ayuda'.",
             FS_GRABACION, (unsigned long)max_muestras);
}
