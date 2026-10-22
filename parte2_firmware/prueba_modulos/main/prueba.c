// Prueba de modulos sueltos: INMP441, MAX98357A + parlante, PAM8403 (DAC GPIO25) y 3 pulsadores.
// No usa la microSD, la OLED ni los potenciometros. Mismos pines que el firmware principal (config.h).
//
// Teclas en el monitor serie (sin Enter):
//   m  medidor del microfono on/off        t  tono en el MAX98357A on/off
//   f  siguiente frecuencia del tono       +  -  volumen del tono / eco (pasos de 6 dB)
//   e  eco: microfono -> MAX98357A         d  tono por el DAC GPIO25 -> PAM8403 on/off
//   r  ver una muestra cruda del microfono h  ayuda
//   a  reloj del I2S del MAX: PLL 160 MHz (divisor fraccional) <-> APLL (exacto)
//   u  subdesbordes del I2S de salida (el DMA se quedo sin datos)
// Los pulsadores se imprimen siempre al apretarlos y soltarlos.
#include <stdio.h>
#include <math.h>
#include <string.h>
#include <stdlib.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/i2s_std.h"
#include "driver/gpio.h"
#include "driver/uart.h"
#include "driver/dac_cosine.h"
#include "esp_attr.h"

#define PIN_MIC_SCK   32
#define PIN_MIC_WS    33
#define PIN_MIC_SD    35
#define PIN_AMP_BCLK  27
#define PIN_AMP_LRC   26
#define PIN_AMP_DIN   13
#define FS            32000
#define N             256

static const int PIN_BTN[3] = {4, 14, 16};
static const char *NOMBRE_BTN[3] = {"MODO (D4)", "ACCION (D14)", "SEL (RX2/GPIO16)"};
static const float FREC[] = {250, 500, 1000, 2000, 4000, 8000};

static i2s_chan_handle_t rx, tx;
static volatile bool medidor = true, tono = false, eco = false, ver_crudo = false;
static volatile int i_frec = 2;
static volatile int vol_db = -18;
static dac_cosine_handle_t dac = NULL;
static volatile uint32_t subdesbordes = 0;
static bool apll = false;
static volatile bool pedir_reloj = false;   // lo atiende la tarea del MAX entre dos escrituras

static bool IRAM_ATTR al_vaciarse(i2s_chan_handle_t h, i2s_event_data_t *ev, void *ctx)
{
    subdesbordes++;
    return false;
}

// Cambia la fuente del reloj del I2S de salida. Con PLL_F160M, MCLK = 256*32 kHz = 8.192 MHz
// sale de dividir 160 MHz entre 19.53 (fraccional): el divisor alterna 19 y 20 y mete jitter,
// cuyo ruido crece con la frecuencia del tono. La APLL se programa para dar 8.192 MHz exactos.
// Se llama solo desde tarea_amp: si otra tarea deshabilita el canal mientras tarea_amp esta
// bloqueada dentro de i2s_channel_write, las dos se quedan esperando el mismo semaforo.
static void cambiar_reloj(void)
{
    apll = !apll;
    i2s_std_clk_config_t clk = I2S_STD_CLK_DEFAULT_CONFIG(FS);
    if (apll) clk.clk_src = I2S_CLK_SRC_APLL;
    i2s_channel_disable(tx);
    esp_err_t e = i2s_channel_reconfig_std_clock(tx, &clk);
    i2s_channel_enable(tx);
    printf("Reloj del MAX: %s%s\n", apll ? "APLL (exacto)" : "PLL 160 MHz (fraccional)",
           e == ESP_OK ? "" : "  <- error al cambiar");
}

// Ultimo bloque del microfono, para el eco
static int16_t eco_buf[N];
static volatile bool eco_listo = false;

static void iniciar_i2s(void)
{
    i2s_chan_config_t c = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_0, I2S_ROLE_MASTER);
    c.dma_desc_num = 4;
    c.dma_frame_num = N;
    ESP_ERROR_CHECK(i2s_new_channel(&c, NULL, &rx));
    i2s_std_config_t s = {
        .clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(FS),
        .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_32BIT, I2S_SLOT_MODE_STEREO),
        .gpio_cfg = { .mclk = I2S_GPIO_UNUSED, .bclk = PIN_MIC_SCK, .ws = PIN_MIC_WS,
                      .dout = I2S_GPIO_UNUSED, .din = PIN_MIC_SD },
    };
    ESP_ERROR_CHECK(i2s_channel_init_std_mode(rx, &s));
    ESP_ERROR_CHECK(i2s_channel_enable(rx));

    i2s_chan_config_t c2 = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_1, I2S_ROLE_MASTER);
    c2.dma_desc_num = 4;
    c2.dma_frame_num = N;
    c2.auto_clear = true;
    ESP_ERROR_CHECK(i2s_new_channel(&c2, &tx, NULL));
    i2s_std_config_t s2 = {
        .clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(FS),
        .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_16BIT, I2S_SLOT_MODE_STEREO),
        .gpio_cfg = { .mclk = I2S_GPIO_UNUSED, .bclk = PIN_AMP_BCLK, .ws = PIN_AMP_LRC,
                      .dout = PIN_AMP_DIN, .din = I2S_GPIO_UNUSED },
    };
    ESP_ERROR_CHECK(i2s_channel_init_std_mode(tx, &s2));
    i2s_event_callbacks_t cb = { .on_send_q_ovf = al_vaciarse };
    ESP_ERROR_CHECK(i2s_channel_register_event_callback(tx, &cb, NULL));
    ESP_ERROR_CHECK(i2s_channel_enable(tx));
}

// ---------------------------------------------------------------- microfono
static void tarea_mic(void *p)
{
    static int32_t buf[N * 2];
    double suma_l = 0, suma_r = 0, media = 0;
    int32_t pico = 0, iguales = 0, n_tot = 0, bloques = 0;
    uint32_t primero = 0;
    for (;;) {
        size_t leidos = 0;
        i2s_channel_read(rx, buf, sizeof buf, &leidos, portMAX_DELAY);
        int n = leidos / 8;
        primero = (uint32_t)buf[0];
        for (int i = 0; i < n; i++) {
            int32_t l = buf[2 * i] >> 8;          // 24 bits utiles
            int32_t r = buf[2 * i + 1] >> 8;
            media = 0.999 * media + 0.001 * l;    // quitar la componente continua
            double x = l - media;
            suma_l += x * x;
            suma_r += (double)r * r;
            if (abs(l) > pico) pico = abs(l);
            if (l == (buf[0] >> 8)) iguales++;
            if (eco) {
                float y = (float)x / 8388608.0f * powf(10.0f, (vol_db + 30) / 20.0f);
                if (y > 1) y = 1; else if (y < -1) y = -1;
                eco_buf[i] = (int16_t)(y * 32767);
            }
        }
        if (eco) eco_listo = true;
        n_tot += n;
        if (ver_crudo) {
            ver_crudo = false;
            printf("Muestras crudas (hex, 32 bits): L=%08lx R=%08lx L=%08lx R=%08lx\n",
                   (unsigned long)(uint32_t)buf[0], (unsigned long)(uint32_t)buf[1],
                   (unsigned long)(uint32_t)buf[2], (unsigned long)(uint32_t)buf[3]);
        }
        if (++bloques >= 25) {                    // ~0.2 s
            double rms_l = sqrt(suma_l / n_tot) / 8388608.0;
            double rms_r = sqrt(suma_r / n_tot) / 8388608.0;
            double db = 20 * log10(rms_l + 1e-12);
            if (medidor) {
                char barra[41];
                int k = (int)((db + 90) / 2);     // -90 dBFS -> 0, -10 dBFS -> 40
                if (k < 0) k = 0;
                if (k > 40) k = 40;
                memset(barra, '#', k);
                memset(barra + k, '.', 40 - k);
                barra[40] = 0;
                const char *diag = "";
                if (iguales == n_tot && primero == 0) diag = "  <- todo ceros: revisar SD (D35), VDD o GND";
                else if (iguales == n_tot) diag = "  <- valor fijo: revisar SCK (D32) y WS (D33)";
                else if (rms_r > 4 * rms_l && rms_r > 1e-4) diag = "  <- sale por R: L/R no esta a GND";
                printf("MIC %6.1f dBFS |%s| pico %6.1f%s\n", db, barra,
                       20 * log10(pico / 8388608.0 + 1e-12), diag);
            }
            suma_l = suma_r = 0;
            pico = iguales = n_tot = bloques = 0;
        }
    }
}

// ---------------------------------------------------------------- MAX98357A
static void tarea_amp(void *p)
{
    static int16_t buf[N * 2];
    double fase = 0;
    for (;;) {
        if (pedir_reloj) {
            pedir_reloj = false;
            cambiar_reloj();
        }
        float a = powf(10.0f, vol_db / 20.0f);
        double w = 2 * M_PI * FREC[i_frec] / FS;
        for (int i = 0; i < N; i++) {
            int16_t v = 0;
            if (tono) {
                v = (int16_t)(32767 * a * sin(fase));
                fase += w;
                if (fase > 2 * M_PI) fase -= 2 * M_PI;
            } else if (eco && eco_listo) {
                v = eco_buf[i];
            }
            buf[2 * i] = buf[2 * i + 1] = v;
        }
        size_t escritos;
        i2s_channel_write(tx, buf, sizeof buf, &escritos, 100);   // nunca se queda colgada
    }
}

// ---------------------------------------------------------------- DAC -> PAM8403
static void dac_onoff(void)
{
    if (dac) {
        dac_cosine_stop(dac);
        dac_cosine_del_channel(dac);
        dac = NULL;
        printf("DAC GPIO25 apagado\n");
        return;
    }
    dac_cosine_config_t c = { .chan_id = DAC_CHAN_0, .freq_hz = 1000, .clk_src = DAC_COSINE_CLK_SRC_DEFAULT,
                              .atten = DAC_COSINE_ATTEN_DB_6, .phase = DAC_COSINE_PHASE_0, .offset = 0 };
    if (dac_cosine_new_channel(&c, &dac) == ESP_OK && dac_cosine_start(dac) == ESP_OK)
        printf("DAC GPIO25: coseno de ~1 kHz hacia la entrada L del PAM8403 (sube la perilla poco a poco)\n");
    else
        printf("No se pudo iniciar el DAC\n");
}

// ---------------------------------------------------------------- pulsadores
static void tarea_botones(void *p)
{
    int estado[3] = {1, 1, 1}, cuenta[3] = {0};
    for (int i = 0; i < 3; i++) {
        gpio_reset_pin(PIN_BTN[i]);
        gpio_set_direction(PIN_BTN[i], GPIO_MODE_INPUT);
        gpio_set_pull_mode(PIN_BTN[i], GPIO_PULLUP_ONLY);
    }
    vTaskDelay(pdMS_TO_TICKS(50));
    for (int i = 0; i < 3; i++) {
        estado[i] = gpio_get_level(PIN_BTN[i]);
        if (!estado[i]) printf("AVISO: %s lee 0 sin apretar: pulsador en corto o cable a GND\n", NOMBRE_BTN[i]);
    }
    int filtro[3] = {0};
    for (;;) {
        for (int i = 0; i < 3; i++) {
            int v = gpio_get_level(PIN_BTN[i]);
            filtro[i] = (v != estado[i]) ? filtro[i] + 1 : 0;
            if (filtro[i] >= 3) {                 // 3 lecturas iguales seguidas = 30 ms
                estado[i] = v;
                filtro[i] = 0;
                if (!v) printf("BOTON %s apretado (vez %d)\n", NOMBRE_BTN[i], ++cuenta[i]);
                else printf("BOTON %s soltado\n", NOMBRE_BTN[i]);
            }
        }
        vTaskDelay(pdMS_TO_TICKS(10));
    }
}

static void ayuda(void)
{
    printf("\n=== Prueba de modulos MT417 ===\n"
           "m medidor mic | r muestra cruda | t tono MAX | f frecuencia | + - volumen\n"
           "e eco mic->MAX (cuidado con el acople) | d tono DAC->PAM | h ayuda\n"
           "a reloj del MAX PLL/APLL | u subdesbordes de salida\n"
           "Pulsadores: se imprimen solos al apretarlos.\n\n");
}

void app_main(void)
{
    uart_driver_install(UART_NUM_0, 256, 0, 0, NULL, 0);
    iniciar_i2s();
    xTaskCreatePinnedToCore(tarea_mic, "mic", 4096, NULL, 5, NULL, 1);
    xTaskCreatePinnedToCore(tarea_amp, "amp", 4096, NULL, 5, NULL, 1);
    xTaskCreatePinnedToCore(tarea_botones, "btn", 3072, NULL, 3, NULL, 0);
    ayuda();
    for (;;) {
        uint8_t c;
        if (uart_read_bytes(UART_NUM_0, &c, 1, portMAX_DELAY) != 1) continue;
        switch (c) {
        case 'm': medidor = !medidor; break;
        case 'r': ver_crudo = true; break;
        case 't': tono = !tono; eco = false;
                  printf("Tono MAX: %s, %.0f Hz, %d dBFS\n", tono ? "on" : "off", FREC[i_frec], vol_db); break;
        case 'f': i_frec = (i_frec + 1) % 6; printf("Frecuencia: %.0f Hz\n", FREC[i_frec]); break;
        case '+': if (vol_db < 0) vol_db += 6; printf("Volumen: %d dBFS\n", vol_db); break;
        case '-': if (vol_db > -42) vol_db -= 6; printf("Volumen: %d dBFS\n", vol_db); break;
        case 'e': eco = !eco; tono = false; eco_listo = false;
                  printf("Eco: %s (si silba, aleja el parlante o baja con -)\n", eco ? "on" : "off"); break;
        case 'd': dac_onoff(); break;
        case 'a': pedir_reloj = true; break;
        case 'u': printf("Subdesbordes de salida: %lu\n", (unsigned long)subdesbordes); break;
        case 'h': ayuda(); break;
        default: break;
        }
    }
}
