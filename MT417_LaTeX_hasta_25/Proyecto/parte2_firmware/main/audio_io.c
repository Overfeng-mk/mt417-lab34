#include "audio_io.h"
#include "config.h"
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "driver/i2s_std.h"
#include "esp_err.h"
#include "esp_attr.h"

static i2s_chan_handle_t rx_chan;
static i2s_chan_handle_t tx_chan;
static int32_t raw_rx[TAM_BLOQUE * 2];      // estereo: L, R, L, R...
static int16_t raw_tx[TAM_BLOQUE * 2];
static float a_dc;                          // polo del paso-alto de primer orden
static float x_ant = 0.0f, y_ant = 0.0f;
static volatile uint32_t subdesbordes = 0;

// El DMA de salida se quedo sin datos nuevos (subdesbordamiento del I2S, P11c)
static bool IRAM_ATTR al_vaciarse_tx(i2s_chan_handle_t h, i2s_event_data_t *ev, void *ctx)
{
    (void)h; (void)ev; (void)ctx;
    subdesbordes++;
    return false;
}

// Reloj de la salida al MAX98357A desde la APLL. Con el PLL de 160 MHz, MCLK = 256 fs sale de un
// divisor fraccional (160 MHz / 8.192 MHz = 19.53 a 32 kHz): el jitter se oia como raspado en los
// tonos de 4 y 8 kHz (prueba_modulos, tecla 'a'). La APLL da la MCLK exacta. Hay una sola APLL:
// la usa solo la salida, que es la que cambia de fs al reproducir; el microfono sigue con el PLL.
static i2s_std_clk_config_t reloj_tx(uint32_t fs)
{
    i2s_std_clk_config_t clk = I2S_STD_CLK_DEFAULT_CONFIG(fs);
    clk.clk_src = I2S_CLK_SRC_APLL;
    return clk;
}

void audio_io_init(uint32_t fs)
{
    // Microfono INMP441: 24 bits justificados a la izquierda en ranuras de 32 bits
    i2s_chan_config_t rx_cfg = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_0, I2S_ROLE_MASTER);
    rx_cfg.dma_desc_num = 6;
    rx_cfg.dma_frame_num = TAM_BLOQUE;
    ESP_ERROR_CHECK(i2s_new_channel(&rx_cfg, NULL, &rx_chan));
    i2s_std_config_t rx_std = {
        .clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(fs),
        .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_32BIT, I2S_SLOT_MODE_STEREO),
        .gpio_cfg = {
            .mclk = I2S_GPIO_UNUSED,
            .bclk = PIN_MIC_SCK,
            .ws = PIN_MIC_WS,
            .dout = I2S_GPIO_UNUSED,
            .din = PIN_MIC_SD,
            .invert_flags = { .mclk_inv = false, .bclk_inv = false, .ws_inv = false },
        },
    };
    ESP_ERROR_CHECK(i2s_channel_init_std_mode(rx_chan, &rx_std));
    ESP_ERROR_CHECK(i2s_channel_enable(rx_chan));

    // Amplificador MAX98357A: 16 bits, estereo (el MAX mezcla (L+R)/2)
    i2s_chan_config_t tx_cfg = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_1, I2S_ROLE_MASTER);
    tx_cfg.dma_desc_num = 6;
    tx_cfg.dma_frame_num = TAM_BLOQUE;
    tx_cfg.auto_clear = true;               // silencio si no llegan datos a tiempo
    ESP_ERROR_CHECK(i2s_new_channel(&tx_cfg, &tx_chan, NULL));
    i2s_std_config_t tx_std = {
        .clk_cfg = reloj_tx(fs),
        .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_16BIT, I2S_SLOT_MODE_STEREO),
        .gpio_cfg = {
            .mclk = I2S_GPIO_UNUSED,
            .bclk = PIN_AMP_BCLK,
            .ws = PIN_AMP_LRC,
            .dout = PIN_AMP_DIN,
            .din = I2S_GPIO_UNUSED,
            .invert_flags = { .mclk_inv = false, .bclk_inv = false, .ws_inv = false },
        },
    };
    ESP_ERROR_CHECK(i2s_channel_init_std_mode(tx_chan, &tx_std));
    i2s_event_callbacks_t cb = { .on_send_q_ovf = al_vaciarse_tx };
    ESP_ERROR_CHECK(i2s_channel_register_event_callback(tx_chan, &cb, NULL));
    ESP_ERROR_CHECK(i2s_channel_enable(tx_chan));

    // Paso-alto y[n] = x[n] - x[n-1] + a y[n-1], con a = exp(-2 pi fc / fs)
    a_dc = expf(-2.0f * (float)M_PI * FC_DC_HZ / (float)fs);
}

void audio_rx_fijar_fs(uint32_t fs)
{
    i2s_std_clk_config_t clk = I2S_STD_CLK_DEFAULT_CONFIG(fs);
    ESP_ERROR_CHECK(i2s_channel_disable(rx_chan));
    ESP_ERROR_CHECK(i2s_channel_reconfig_std_clock(rx_chan, &clk));
    ESP_ERROR_CHECK(i2s_channel_enable(rx_chan));
    a_dc = expf(-2.0f * (float)M_PI * FC_DC_HZ / (float)fs);
}

void audio_tx_fijar_fs(uint32_t fs)
{
    i2s_std_clk_config_t clk = reloj_tx(fs);
    ESP_ERROR_CHECK(i2s_channel_disable(tx_chan));
    ESP_ERROR_CHECK(i2s_channel_reconfig_std_clock(tx_chan, &clk));
    ESP_ERROR_CHECK(i2s_channel_enable(tx_chan));
}

void audio_leer_bloque(float *x, int canal)
{
    size_t leidos = 0;
    i2s_channel_read(rx_chan, raw_rx, sizeof(raw_rx), &leidos, portMAX_DELAY);
    for (int n = 0; n < TAM_BLOQUE; n++) {
        int32_t s24 = raw_rx[2 * n + canal] >> 8;          // 24 bits con signo
        float v = (float)s24 / 8388608.0f;                  // a [-1, 1)
        float y = v - x_ant + a_dc * y_ant;
        x_ant = v;
        y_ant = y;
        x[n] = y;
    }
}

void audio_escribir_bloque(const float *y, size_t n)
{
    // Por trozos de TAM_BLOQUE (el reproductor entrega tramas MP3 de 1152 muestras)
    while (n > 0) {
        size_t m = n > TAM_BLOQUE ? TAM_BLOQUE : n;
        for (size_t k = 0; k < m; k++) {
            float v = y[k];
            if (v > 0.99997f) v = 0.99997f;
            if (v < -1.0f) v = -1.0f;
            int16_t s = (int16_t)lrintf(v * 32767.0f);
            raw_tx[2 * k] = s;
            raw_tx[2 * k + 1] = s;
        }
        size_t escritos = 0;
        i2s_channel_write(tx_chan, raw_tx, m * 2 * sizeof(int16_t), &escritos, portMAX_DELAY);
        y += m;
        n -= m;
    }
}

uint32_t audio_subdesbordes(void)
{
    return subdesbordes;
}
