#include "dac_tono.h"
#include <stdio.h>
#include "driver/dac_cosine.h"

static dac_cosine_handle_t h = NULL;

bool dac_tono(uint32_t hz)
{
    if (h) {
        dac_cosine_stop(h);
        dac_cosine_del_channel(h);
        h = NULL;
    }
    if (hz == 0) return true;
    dac_cosine_config_t cfg = {
        .chan_id = DAC_CHAN_0,                  // GPIO25
        .freq_hz = hz,
        .clk_src = DAC_COSINE_CLK_SRC_DEFAULT,
        .atten = DAC_COSINE_ATTEN_DB_0,         // amplitud completa: 0 a 255 codigos
        .phase = DAC_COSINE_PHASE_0,
        .offset = 0,
        .flags.force_set_freq = true,           // permite cambiar la frecuencia sin reiniciar
    };
    if (dac_cosine_new_channel(&cfg, &h) != ESP_OK) { h = NULL; return false; }
    if (dac_cosine_start(h) != ESP_OK) return false;
    printf("DAC interno en GPIO25: coseno de ~%lu Hz pedido (paso del generador ~130 Hz: mida la frecuencia real\n"
           "con el microfono o un osciloscopio). SNR teorica de 8 bits: 6.02*8 + 1.76 = 49.9 dB\n", (unsigned long)hz);
    return true;
}
