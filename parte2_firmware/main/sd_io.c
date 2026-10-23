#include "sd_io.h"
#include <ctype.h>
#include <unistd.h>
#include <stdio.h>
#include <string.h>
#include <dirent.h>
#include <strings.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "freertos/stream_buffer.h"
#include "esp_vfs_fat.h"
#include "sdmmc_cmd.h"
#include "driver/sdspi_host.h"
#include "driver/spi_common.h"
#include "esp_timer.h"
#include "esp_log.h"
#include "config.h"
#include "grabador.h"
#include "estado.h"

static const char *TAG = "sd";

typedef enum { SD_LIBRE, SD_GRABANDO, SD_CERRANDO, SD_REPRODUCIENDO } sd_modo_t;

static sdmmc_card_t *tarjeta = NULL;
static StreamBufferHandle_t sb_grab, sb_repr;
static volatile sd_modo_t modo = SD_LIBRE;
static volatile bool parar_repr = false, fin_archivo = false;
static grabador_t grab;
static char nombre_grab[16] = "";
static FILE *f_repr = NULL;
static char lista[SD_MAX_ARCHIVOS][64];
static int n_lista = 0;
static volatile uint32_t perdidos_grab = 0, esperas_repr = 0;
static uint32_t ultima_lat_max = 0, ultima_escrituras = 0, ultimo_hist[8];
static uint64_t ultima_lat_suma = 0;
static uint8_t trozo[4096];

static uint64_t reloj_us(void) { return (uint64_t)esp_timer_get_time(); }

bool sd_iniciar(void)
{
    sdmmc_host_t host = SDSPI_HOST_DEFAULT();
    host.slot = SPI3_HOST;                         // VSPI: pines 18, 19, 23 y 5 por IO_MUX
    host.max_freq_khz = SD_FREQ_KHZ;
    spi_bus_config_t bus = {
        .mosi_io_num = PIN_SD_MOSI,
        .miso_io_num = PIN_SD_MISO,
        .sclk_io_num = PIN_SD_SCK,
        .quadwp_io_num = -1,
        .quadhd_io_num = -1,
        .max_transfer_sz = 4096,
    };
    if (spi_bus_initialize(host.slot, &bus, SDSPI_DEFAULT_DMA) != ESP_OK) return false;
    sdspi_device_config_t dev = SDSPI_DEVICE_CONFIG_DEFAULT();
    dev.gpio_cs = PIN_SD_CS;
    dev.host_id = host.slot;
    esp_vfs_fat_sdmmc_mount_config_t mc = {
        .format_if_mount_failed = false,
        .max_files = 3,
        .allocation_unit_size = 16 * 1024,
    };
    // Tras inicializar a 400 kHz, el driver sube a max_freq_khz y vuelve a leer el registro SCR: si llega
    // con error de CRC (0x109) es integridad de senal (cables Dupont y protoboard). Se reintenta mas lento.
    static const int frecs[] = {SD_FREQ_KHZ, 10000, 5000, 2000};
    esp_err_t e = ESP_FAIL;
    for (int k = 0; k < 4 && e != ESP_OK; k++) {
        if (k > 0 && frecs[k] >= SD_FREQ_KHZ) continue;
        host.max_freq_khz = frecs[k];
        e = esp_vfs_fat_sdspi_mount(SD_RAIZ, &host, &dev, &mc, &tarjeta);
        if (e != ESP_OK) ESP_LOGW(TAG, "microSD a %d kHz: %s", frecs[k], esp_err_to_name(e));
        else if (k > 0) ESP_LOGW(TAG, "microSD montada a %d kHz (a mas velocidad falla: acortar los cables)", frecs[k]);
    }
    if (e != ESP_OK) {
        ESP_LOGW(TAG, "No se pudo montar la microSD (%s)", esp_err_to_name(e));
        tarjeta = NULL;
        return false;
    }
    sdmmc_card_print_info(stdout, tarjeta);
    // Las memorias circulares se crean solo si hay tarjeta (48 kB de RAM interna)
    sb_grab = xStreamBufferCreate(SD_BUF_GRAB_BYTES, 2);
    sb_repr = xStreamBufferCreate(SD_BUF_REPR_BYTES, 1);
    if (!sb_grab || !sb_repr) {
        ESP_LOGE(TAG, "Sin memoria para las memorias circulares de la microSD");
        tarjeta = NULL;
        return false;
    }
    sd_listar();
    return true;
}

bool sd_montada(void) { return tarjeta != NULL; }

static bool es_audio(const char *n)
{
    const char *p = strrchr(n, '.');
    return p && (strcasecmp(p, ".wav") == 0 || strcasecmp(p, ".mp3") == 0);
}

int sd_listar(void)
{
    n_lista = 0;
    if (!tarjeta) return 0;
    DIR *d = opendir(SD_RAIZ);
    if (!d) return 0;
    struct dirent *e;
    while ((e = readdir(d)) != NULL && n_lista < SD_MAX_ARCHIVOS) {
        if (es_audio(e->d_name) && strlen(e->d_name) < sizeof(lista[0])) {
            strcpy(lista[n_lista++], e->d_name);
        }
    }
    closedir(d);
    return n_lista;
}

const char *sd_archivo(int i) { return (i >= 0 && i < n_lista) ? lista[i] : NULL; }

// Grabacion del propio sistema: G000.WAV (PCM) o A000.WAV (ADPCM)
static bool es_grabacion(const char *n)
{
    return strlen(n) == 8 && (n[0] == 'G' || n[0] == 'A') && isdigit((unsigned char)n[1]) &&
           isdigit((unsigned char)n[2]) && isdigit((unsigned char)n[3]) && strcasecmp(n + 4, ".WAV") == 0;
}

int sd_borrar(int i, bool grabaciones)
{
    if (!tarjeta || modo != SD_LIBRE) return -1;
    char ruta[300];
    int n = 0;
    sd_listar();
    for (int k = 0; k < n_lista; k++) {
        if (grabaciones ? !es_grabacion(lista[k]) : k != i) continue;
        snprintf(ruta, sizeof(ruta), SD_RAIZ "/%s", lista[k]);
        if (unlink(ruta) == 0) { printf("Borrado %s\n", lista[k]); n++; }
    }
    sd_listar();
    return n;
}

// ---------------------------------------------------------------- grabacion
bool sd_grabar_iniciar(bool adpcm, uint32_t fs, char *nombre, size_t tam_nombre)
{
    if (!tarjeta || modo != SD_LIBRE) return false;
    // Primer nombre libre: G000.WAV, G001.WAV... (nombres 8.3 de FAT)
    char ruta[48];
    for (int i = 0; i < 1000; i++) {
        snprintf(ruta, sizeof(ruta), SD_RAIZ "/%c%03d.WAV", adpcm ? 'A' : 'G', i);
        FILE *t = fopen(ruta, "rb");
        if (!t) break;
        fclose(t);
    }
    FILE *f = fopen(ruta, "wb");
    if (!f) return false;
    setvbuf(f, NULL, _IONBF, 0);                   // sin buffer de stdio: el grabador ya escribe de a 4096
    xStreamBufferReset(sb_grab);
    perdidos_grab = 0;
    grab_abrir(&grab, f, fs, adpcm, reloj_us);
    strlcpy(nombre_grab, ruta + strlen(SD_RAIZ) + 1, sizeof(nombre_grab));   // "G000.WAV": 8 caracteres
    if (nombre) snprintf(nombre, tam_nombre, "%s", nombre_grab);
    modo = SD_GRABANDO;
    return true;
}

void sd_grabar_parar(void)
{
    if (modo == SD_GRABANDO) modo = SD_CERRANDO;   // la tarea vacia la memoria circular y cierra
}

bool sd_grabando(void) { return modo == SD_GRABANDO || modo == SD_CERRANDO; }

void sd_grabar_empujar(const float *x, int n)
{
    if (modo != SD_GRABANDO) return;
    int16_t m[TAM_BLOQUE];
    if (n > TAM_BLOQUE) n = TAM_BLOQUE;
    for (int k = 0; k < n; k++) {
        float v = x[k] * 32768.0f;
        if (v > 32767.0f) v = 32767.0f;
        if (v < -32768.0f) v = -32768.0f;
        m[k] = (int16_t)v;
    }
    // Solo se envia el bloque completo (mantiene la alineacion de 2 bytes); si no cabe, se pierde y se cuenta
    if (xStreamBufferSpacesAvailable(sb_grab) >= (size_t)n * 2) {
        xStreamBufferSend(sb_grab, m, (size_t)n * 2, 0);
    } else {
        perdidos_grab++;
    }
}

// ---------------------------------------------------------------- reproduccion
bool sd_reproducir_iniciar(const char *nombre)
{
    if (!tarjeta || modo != SD_LIBRE || !nombre) return false;
    char ruta[80];
    snprintf(ruta, sizeof(ruta), SD_RAIZ "/%s", nombre);
    f_repr = fopen(ruta, "rb");
    if (!f_repr) return false;
    xStreamBufferReset(sb_repr);
    parar_repr = false;
    fin_archivo = false;
    esperas_repr = 0;
    modo = SD_REPRODUCIENDO;
    // Precarga: se espera a que la tarea de la SD llene media memoria circular (8 kB, unos 0.5 s de MP3 a
    // 128 kbit/s) antes de que arranque el decodificador. Sin esto, las primeras tramas esperaban a la tarjeta
    // hasta 52 ms, mas que los 34.8 ms del DMA de salida a 44.1 kHz, y el I2S se quedaba sin datos al inicio.
    for (int t = 0; t < 50 && !fin_archivo && xStreamBufferBytesAvailable(sb_repr) < SD_BUF_REPR_BYTES / 2; t++) {
        vTaskDelay(pdMS_TO_TICKS(10));
    }
    return true;
}

void sd_reproducir_parar(void) { if (modo == SD_REPRODUCIENDO) parar_repr = true; }

bool sd_reproduciendo(void) { return modo == SD_REPRODUCIENDO; }

size_t sd_fuente_leer(void *ctx, uint8_t *buf, size_t n)
{
    (void)ctx;
    bool espero = false;
    while (1) {
        // Fin del archivo: se responde de inmediato. Antes se esperaba el tiempo limite completo (50 ms) en la
        // ultima lectura, el DMA de salida (34.8 ms a 44.1 kHz) se vaciaba y aparecian 4 subdesbordes al final.
        if (fin_archivo && xStreamBufferIsEmpty(sb_repr)) return 0;
        size_t r = xStreamBufferReceive(sb_repr, buf, n, pdMS_TO_TICKS(5));
        if (r > 0) return r;
        if (parar_repr || modo != SD_REPRODUCIENDO) return 0;
        if (g_estado.repr_parar) return 0;           // la interfaz pidio detener mientras se esperaba a la tarjeta
        if (!fin_archivo && !espero) {
            esperas_repr++;                        // la tarjeta no alcanzo a llenar la memoria circular
            espero = true;
        }
    }
}

// ---------------------------------------------------------------- tarea (nucleo 0)
void sd_tarea(void *p)
{
    (void)p;
    while (1) {
        switch (modo) {
        case SD_GRABANDO:
        case SD_CERRANDO: {
            size_t r = xStreamBufferReceive(sb_grab, trozo, sizeof(trozo), pdMS_TO_TICKS(20));
            if (r > 0) grab_escribir(&grab, (const int16_t *)trozo, (int)(r / 2));
            if (modo == SD_CERRANDO && r == 0 && xStreamBufferIsEmpty(sb_grab)) {
                int e = grab_cerrar(&grab);
                ultima_lat_max = grab.lat_max_us;
                ultima_lat_suma = grab.lat_suma_us;
                ultima_escrituras = grab.escrituras;
                memcpy(ultimo_hist, grab.hist, sizeof(ultimo_hist));
                printf("Grabacion cerrada (%s): %lu muestras, %.1f s, %lu bloques perdidos\n",
                       e == 0 ? "ok" : "con errores", (unsigned long)grab.muestras,
                       (float)grab.muestras / grab.fs, (unsigned long)perdidos_grab);
                sd_imprimir_estadisticas();
                sd_listar();
                modo = SD_LIBRE;
            }
            break;
        }
        case SD_REPRODUCIENDO:
            if (parar_repr) {
                fclose(f_repr);
                f_repr = NULL;
                modo = SD_LIBRE;
                break;
            }
            if (!fin_archivo) {
                size_t r = fread(trozo, 1, sizeof(trozo), f_repr);
                size_t enviado = 0;
                while (enviado < r && !parar_repr) {
                    enviado += xStreamBufferSend(sb_repr, trozo + enviado, r - enviado, pdMS_TO_TICKS(50));
                }
                if (r < sizeof(trozo)) fin_archivo = true;
            } else {
                vTaskDelay(pdMS_TO_TICKS(20));     // el DSP termina de consumir y llama a sd_reproducir_parar
            }
            break;
        default:
            vTaskDelay(pdMS_TO_TICKS(20));
            break;
        }
    }
}

const char *sd_nombre_grabacion(void) { return nombre_grab; }

void sd_imprimir_estadisticas(void)
{
    const grabador_t *g = &grab;
    uint32_t esc = modo == SD_GRABANDO ? g->escrituras : ultima_escrituras;
    uint32_t mx = modo == SD_GRABANDO ? g->lat_max_us : ultima_lat_max;
    uint64_t suma = modo == SD_GRABANDO ? g->lat_suma_us : ultima_lat_suma;
    const uint32_t *h = modo == SD_GRABANDO ? g->hist : ultimo_hist;
    if (esc == 0) { printf("Sin escrituras medidas todavia\n"); return; }
    printf("Escrituras de 4096 B: %lu, latencia media %.2f ms, maxima %.2f ms\n",
           (unsigned long)esc, suma / 1000.0 / esc, mx / 1000.0);
    printf("Histograma (ms): <1 %lu | <2 %lu | <5 %lu | <10 %lu | <20 %lu | <50 %lu | <100 %lu | >=100 %lu\n",
           (unsigned long)h[0], (unsigned long)h[1], (unsigned long)h[2], (unsigned long)h[3],
           (unsigned long)h[4], (unsigned long)h[5], (unsigned long)h[6], (unsigned long)h[7]);
    printf("Memoria circular de grabacion: %d B = %.0f ms a %d Hz (debe superar la latencia maxima); bloques perdidos %lu\n",
           SD_BUF_GRAB_BYTES, SD_BUF_GRAB_BYTES / 2.0 / FS_GRABACION * 1000.0, FS_GRABACION,
           (unsigned long)perdidos_grab);
    printf("Reproduccion: esperas por datos de la tarjeta %lu\n", (unsigned long)esperas_repr);
}
