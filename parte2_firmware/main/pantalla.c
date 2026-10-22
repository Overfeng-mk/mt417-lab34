#include "pantalla.h"
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include <math.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/i2c_master.h"
#include "esp_log.h"
#include "config.h"
#include "estado.h"
#include "tarea_dsp.h"
#include "sd_io.h"
#include "fuente5x7.h"

static const char *TAG = "oled";
static i2c_master_bus_handle_t bus = NULL;
static i2c_master_dev_handle_t dev = NULL;
static uint8_t fb[8][128];                 // 8 paginas de 8 filas

static esp_err_t comandos(const uint8_t *c, size_t n)
{
    uint8_t b[32];
    b[0] = 0x00;                            // byte de control: lo que sigue son comandos
    memcpy(b + 1, c, n);
    return i2c_master_transmit(dev, b, n + 1, 50);
}

bool pantalla_iniciar(void)
{
    i2c_master_bus_config_t bc = {
        .i2c_port = I2C_NUM_0,
        .sda_io_num = PIN_OLED_SDA,
        .scl_io_num = PIN_OLED_SCL,
        .clk_source = I2C_CLK_SRC_DEFAULT,
        .glitch_ignore_cnt = 7,
        .flags.enable_internal_pullup = true,
    };
    if (i2c_new_master_bus(&bc, &bus) != ESP_OK) return false;
    if (i2c_master_probe(bus, OLED_DIRECCION, 50) != ESP_OK) {
        ESP_LOGW(TAG, "No hay pantalla en 0x%02X (SDA %d, SCL %d): se sigue sin ella", OLED_DIRECCION,
                 PIN_OLED_SDA, PIN_OLED_SCL);
        i2c_del_master_bus(bus);
        bus = NULL;
        return false;
    }
    i2c_device_config_t dc = {
        .dev_addr_length = I2C_ADDR_BIT_LEN_7,
        .device_address = OLED_DIRECCION,
        .scl_speed_hz = 400000,
    };
    if (i2c_master_bus_add_device(bus, &dc, &dev) != ESP_OK) return false;
#if OLED_SH1106
    static const uint8_t ini[] = {0xAE, 0xD5, 0x80, 0xA8, 0x3F, 0xD3, 0x00, 0x40, 0xAD, 0x8B, 0xA1, 0xC8,
                                  0xDA, 0x12, 0x81, 0xCF, 0xD9, 0x22, 0xDB, 0x40, 0xA4, 0xA6, 0xAF};
#else
    // SSD1306: reloj, 64 filas, sin desplazamiento, bomba de carga, direccionamiento por paginas,
    // espejado para que el conector quede arriba, contraste, encendido
    static const uint8_t ini[] = {0xAE, 0xD5, 0x80, 0xA8, 0x3F, 0xD3, 0x00, 0x40, 0x8D, 0x14, 0x20, 0x02,
                                  0xA1, 0xC8, 0xDA, 0x12, 0x81, 0xCF, 0xD9, 0xF1, 0xDB, 0x40, 0xA4, 0xA6, 0xAF};
#endif
    return comandos(ini, sizeof(ini)) == ESP_OK;
}

static void enviar(void)
{
    const int desplazamiento = OLED_SH1106 ? 2 : 0;          // el SH1106 tiene 132 columnas
    for (int p = 0; p < 8; p++) {
        uint8_t c[3] = {(uint8_t)(0xB0 + p), (uint8_t)(desplazamiento & 0x0F), (uint8_t)(0x10 | (desplazamiento >> 4))};
        if (comandos(c, 3) != ESP_OK) return;
        uint8_t b[129];
        b[0] = 0x40;                                         // lo que sigue son datos
        memcpy(b + 1, fb[p], 128);
        i2c_master_transmit(dev, b, sizeof(b), 50);
    }
}

// Texto en la pagina 'linea' (0..7) desde la columna x, 6 puntos por caracter
static void texto(int linea, int x, const char *s)
{
    for (; *s && x <= 122; s++, x += 6) {
        char ch = *s;
        if (ch < 32 || ch > 126) ch = '?';
        memcpy(&fb[linea][x], FUENTE_5X7[ch - 32], 5);
    }
}

static void linea_texto(int linea, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
static void linea_texto(int linea, const char *fmt, ...)
{
    char s[24];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(s, sizeof(s), fmt, ap);
    va_end(ap);
    texto(linea, 0, s);
}

// Barra horizontal en la pagina 'linea': fraccion 0..1 del ancho, con borde
static void barra(int linea, float f)
{
    if (f < 0) f = 0;
    if (f > 1) f = 1;
    int n = (int)(f * 126);
    fb[linea][0] = fb[linea][127] = 0x7E;
    for (int x = 1; x < 127; x++) fb[linea][x] = (x <= n) ? 0x7E : 0x42;
}

// Seis barras verticales en las paginas 5 a 7 (24 filas): energia por nivel de la DWT, de -80 a 0 dB
static void barras_wavelet(void)
{
    static const char *nom[6] = {"a5", "d5", "d4", "d3", "d2", "d1"};
    for (int j = 0; j < 6; j++) {
        float f = (g_estado.energias_db[j] + 80.0f) / 80.0f;
        if (f < 0) f = 0;
        if (f > 1) f = 1;
        int alto = (int)(f * 16);                           // filas 40..55
        int x0 = j * 21 + 3;
        for (int x = x0; x < x0 + 14; x++) {
            for (int y = 0; y < alto; y++) {
                int fila = 55 - y;
                fb[fila / 8][x] |= (uint8_t)(1 << (fila % 8));
            }
        }
        texto(7, x0 + 1, nom[j]);
    }
}

static float dbfs(float rms) { return 20.0f * log10f(rms * 1.41421356f + 1e-9f); }

static void dibujar(void)
{
    memset(fb, 0, sizeof(fb));
    static const char *mayus[MODO_CANTIDAD] = {"TONO", "MONITOR", "GRABAR", "REPRODUCIR", "RAM", "WAVELET"};
    linea_texto(0, "%-10s %5lu Hz", mayus[g_estado.modo], (unsigned long)g_estado.fs_tx);
    linea_texto(1, "EQ %s %+3.0f %+3.0f %+3.0f%s", g_dsp.eq_on ? "si" : "no", g_dsp.g_db[0], g_dsp.g_db[1],
                g_dsp.g_db[2], g_estado.pots_activos ? " P" : "");
    linea_texto(2, "Filtro %s", FILTRO_NOMBRES[g_dsp.fil[g_dsp.fil_activo].tipo]);
    float mic = dbfs(g_estado.nivel_rms);
    switch (g_estado.modo) {
    case MODO_TONO:
        if (g_estado.tono_amp > 0) linea_texto(4, "Tono %.0f Hz %.0f dBFS", g_estado.tono_hz, 20 * log10f(g_estado.tono_amp));
        else linea_texto(4, "Silencio");
        break;
    case MODO_MONITOR:
        linea_texto(4, "Microfono %.0f dBFS", mic);
        barra(6, (mic + 80.0f) / 80.0f);
        break;
    case MODO_GRABAR:
        if (sd_grabando()) {
            linea_texto(4, "REC %s", sd_nombre_grabacion());
            linea_texto(5, "%.1f s  %s", (float)g_estado.grab_muestras / g_estado.fs_rx,
                        g_estado.grab_adpcm ? "ADPCM" : "WAV");
        } else {
            linea_texto(4, "Listo: %s", g_estado.grab_adpcm ? "IMA ADPCM" : "WAV PCM16");
        }
        barra(6, (mic + 80.0f) / 80.0f);
        break;
    case MODO_REPRODUCIR: {
        const char *a = sd_archivo(g_estado.repr_indice);
        linea_texto(4, "%d %s", g_estado.repr_indice, a ? a : "(sin microSD)");
        linea_texto(5, "%s", g_estado.repr_activo ? "Sonando" : "Detenido");
        break;
    }
    case MODO_RAM:
        linea_texto(4, "%s", g_estado.ram == RAM_GRABANDO ? "Grabando en RAM" :
                             g_estado.ram == RAM_REPRODUCIENDO ? "Reproduciendo RAM" : "Vacia");
        if (g_estado.ram == RAM_GRABANDO) barra(6, (mic + 80.0f) / 80.0f);
        break;
    case MODO_WAVELET:
        linea_texto(3, "Umbral %s", UMBRAL_NOMBRES[g_estado.umbral]);
        barras_wavelet();
        break;
    default:
        break;
    }
    if (g_estado.wavelet_on && g_estado.modo != MODO_WAVELET) linea_texto(3, "Wavelet %s", UMBRAL_NOMBRES[g_estado.umbral]);
}

void pantalla_tarea(void *p)
{
    (void)p;
    while (1) {
        dibujar();
        enviar();
        vTaskDelay(pdMS_TO_TICKS(200));
    }
}
