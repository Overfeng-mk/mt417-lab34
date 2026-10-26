// MT417 Lab 3-4, Parte II: firmware del sistema de audio (P7 a P13)
// Nucleo 0: E/S (microfono, microSD, comandos, pulsadores, potenciometros).
// Nucleo 1: DSP (decodificadores, filtro, ecualizador, limitador, wavelet) y salida al amplificador.
//
// Tarea      Nucleo  Prioridad  Comunicacion
// i2s_rx     0       6          -> cola g_q_entrada (8 bloques de 256 float)
// sd_io      0       4          <- memoria circular de grabacion (32 kB), -> memoria circular de reproduccion (16 kB)
// ui         0       3          comandos del puerto serie; escribe pedidos en g_estado
// botones    0       3          pulsadores; mismas acciones que los comandos
// pots       0       2          potenciometros -> banco inactivo del ecualizador
// oled       0       1          lee g_estado y dibuja la pantalla cada 200 ms (I2C)
// dsp        1       5          <- cola o memoria circular de reproduccion, -> I2S1
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "esp_log.h"
#include "esp_system.h"
#include "config.h"
#include "estado.h"
#include "audio_io.h"
#include "comandos.h"
#include "dsp_cadena.h"
#include "potenciometros.h"
#include "sd_io.h"
#include "interfaz.h"
#include "tarea_dsp.h"
#include "pantalla.h"

static const char *TAG = "main";

estado_t g_estado = {
    .modo = MODO_TONO,
    .modo_pedido = MODO_TONO,
    .tono_hz = 1000.0f,
    .tono_amp = 0.0f,           // arranca en silencio: abrir el puerto desde MATLAB reinicia el ESP32
    .canal_mic = 0,
    .mic_a_dsp = true,
    .fs_pedida = FS_GRABACION,
    .fs_rx = FS_GRABACION,
    .fs_tx = FS_GRABACION,
    .ram_segundos = 5,
};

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
        // Durante la reproduccion el DSP marca el ritmo con la salida y no lee el microfono
        if (g_estado.mic_a_dsp && xQueueSend(g_q_entrada, &b, 0) != pdTRUE) {
            g_estado.bloques_perdidos++;
        }
    }
}

void app_main(void)
{
    uint32_t reinicios = ui_reinicios();
    dsp_init(&g_dsp, FS_GRABACION);
    pots_init();
    audio_io_init(FS_GRABACION);
    tarea_dsp_iniciar();
    bool sd = sd_iniciar();
    bool oled = pantalla_iniciar();

    xTaskCreatePinnedToCore(task_i2s_rx, "i2s_rx", 4096, NULL, 6, NULL, 0);
    xTaskCreatePinnedToCore(tarea_dsp, "dsp", 6144, NULL, 5, NULL, 1);
    xTaskCreatePinnedToCore(sd_tarea, "sd_io", 4096, NULL, 4, NULL, 0);
    xTaskCreatePinnedToCore(comandos_tarea, "ui", 6144, NULL, 3, NULL, 0);
    xTaskCreatePinnedToCore(pulsadores_tarea, "botones", 4096, NULL, 3, NULL, 0);
    xTaskCreatePinnedToCore(pots_tarea, "pots", 3072, NULL, 2, NULL, 0);
    if (oled) xTaskCreatePinnedToCore(pantalla_tarea, "oled", 3072, NULL, 1, NULL, 0);

    ESP_LOGI(TAG, "Listo: fs = %d Hz, microSD %s, pantalla %s, reinicios %lu (motivo %d). Escribe 'ayuda'.",
             FS_GRABACION, sd ? "montada" : "ausente", oled ? "si" : "no", (unsigned long)reinicios, (int)esp_reset_reason());
}
