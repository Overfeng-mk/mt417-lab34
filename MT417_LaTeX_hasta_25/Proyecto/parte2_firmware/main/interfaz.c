#include "interfaz.h"
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "driver/gpio.h"
#include "esp_heap_caps.h"
#include "esp_system.h"
#include "esp_timer.h"
#include "esp_attr.h"
#include "config.h"
#include "sd_io.h"
#include "audio_io.h"
#include "tarea_dsp.h"
#include "dsp_cadena.h"

const char *const MODO_NOMBRES[MODO_CANTIDAD] = {"tono", "monitor", "grabar", "reproducir", "ram", "wavelet"};
const char *const UMBRAL_NOMBRES[3] = {"no", "suave", "duro"};

static filtro_t filtro_elegido = FILTRO_PA;

// Contador de reinicios que sobrevive a un reinicio por software o por el perro guardian (no al apagado)
RTC_NOINIT_ATTR static uint32_t reinicios_rtc;
RTC_NOINIT_ATTR static uint32_t marca_rtc;

uint32_t ui_reinicios(void)
{
    static bool contado = false;
    if (!contado) {
        contado = true;
        if (esp_reset_reason() == ESP_RST_POWERON || marca_rtc != 0x4C414233u) {
            marca_rtc = 0x4C414233u;
            reinicios_rtc = 0;
        } else {
            reinicios_rtc++;
        }
    }
    return reinicios_rtc;
}

static bool esperar(volatile bool *cond, bool valor, int ms)
{
    for (int t = 0; t < ms; t += 5) {
        if (*cond == valor) return true;
        vTaskDelay(pdMS_TO_TICKS(5));
    }
    return *cond == valor;
}

void ui_modo(modo_t m)
{
    if (m >= MODO_CANTIDAD) return;
    g_estado.modo_pedido = m;
    for (int t = 0; t < 1000 && g_estado.modo != m; t += 5) vTaskDelay(pdMS_TO_TICKS(5));
}

bool ui_grabar(bool adpcm, float segundos)
{
    if (!sd_montada()) { printf("No hay microSD montada\n"); return false; }
    ui_modo(MODO_GRABAR);
    if (sd_grabando()) { printf("Ya se esta grabando ('parar' primero)\n"); return false; }
    g_estado.grab_adpcm = adpcm;
    g_estado.grab_muestras = 0;
    g_estado.grab_limite = segundos > 0 ? (uint32_t)(segundos * g_estado.fs_rx) : 0;
    char nombre[16];
    if (!sd_grabar_iniciar(adpcm, g_estado.fs_rx, nombre, sizeof(nombre))) {
        printf("No se pudo crear el archivo\n");
        return false;
    }
    printf("Grabando %s en %s a %lu Hz", adpcm ? "IMA ADPCM" : "WAV PCM16", nombre, (unsigned long)g_estado.fs_rx);
    if (segundos > 0) printf(" durante %.1f s", segundos);
    printf(" ('parar' para terminar)\n");
    return true;
}

static void parar_reproduccion(void)
{
    if (g_estado.repr_activo || g_estado.repr_pedido) {
        g_estado.repr_parar = true;
        esperar(&g_estado.repr_activo, false, 1000);
        g_estado.repr_pedido = false;
    }
    for (int t = 0; t < 500 && sd_reproduciendo(); t += 5) vTaskDelay(pdMS_TO_TICKS(5));
}

bool ui_reproducir(int indice)
{
    if (!sd_montada()) { printf("No hay microSD montada\n"); return false; }
    int n = sd_listar();
    if (n == 0) { printf("No hay archivos .wav ni .mp3 en la raiz de la microSD\n"); return false; }
    if (indice < 0 || indice >= n) indice = 0;
    ui_modo(MODO_REPRODUCIR);
    parar_reproduccion();
    if (!sd_reproducir_iniciar(sd_archivo(indice))) {
        printf("No se pudo abrir %s\n", sd_archivo(indice));
        return false;
    }
    g_estado.repr_indice = indice;
    g_estado.repr_parar = false;
    g_estado.repr_pedido = true;
    return true;
}

void ui_siguiente(void)
{
    int n = sd_listar();
    if (n == 0) return;
    int i = (g_estado.repr_indice + 1) % n;
    if (g_estado.repr_activo) {
        ui_reproducir(i);
    } else {
        g_estado.repr_indice = i;
        printf("Seleccionado %d: %s\n", i, sd_archivo(i));
    }
}

void ui_ram(uint32_t segundos)
{
    ui_modo(MODO_RAM);
    g_estado.ram_segundos = segundos ? segundos : 5;
    g_estado.ram_pedido = true;
}

void ui_parar(void)
{
    switch (g_estado.modo) {
    case MODO_GRABAR:
        if (sd_grabando()) {
            sd_grabar_parar();
            for (int t = 0; t < 3000 && sd_grabando(); t += 10) vTaskDelay(pdMS_TO_TICKS(10));
        }
        break;
    case MODO_REPRODUCIR:
        parar_reproduccion();
        break;
    case MODO_RAM:
        g_estado.ram_parar = true;
        break;
    default:
        break;
    }
}

void ui_alternar_eq(void)
{
    g_dsp.eq_on = !g_dsp.eq_on;
    printf("[eq] %s\n", g_dsp.eq_on ? "si" : "no");
}

void ui_alternar_filtro(void)
{
    filtro_t actual = g_dsp.fil[g_dsp.fil_activo].tipo;
    filtro_t nuevo = actual == FILTRO_NINGUNO ? filtro_elegido : FILTRO_NINGUNO;
    while (!dsp_fijar_filtro(&g_dsp, nuevo)) vTaskDelay(1);
    printf("[filtro] %s\n", FILTRO_NOMBRES[nuevo]);
}

static void siguiente_filtro(void)
{
    filtro_elegido = (filtro_t)(filtro_elegido % (FILTRO_CANTIDAD - 1) + 1);   // 1..5, sin 'ninguno'
    while (!dsp_fijar_filtro(&g_dsp, filtro_elegido)) vTaskDelay(1);
    printf("[filtro] %s\n", FILTRO_NOMBRES[filtro_elegido]);
}

void ui_accion(void)
{
    switch (g_estado.modo) {
    case MODO_TONO:
        g_estado.tono_hz = 1000.0f;
        g_estado.tono_amp = g_estado.tono_amp > 0.0f ? 0.0f : 0.1f;     // 1 kHz a -20 dBFS o silencio
        printf("[tono] %s\n", g_estado.tono_amp > 0 ? "1 kHz, -20 dBFS" : "silencio");
        break;
    case MODO_MONITOR:
        printf("[eco] midiendo la latencia parlante -> microfono...\n");
        g_estado.eco_pedido = true;
        break;
    case MODO_GRABAR:
        if (sd_grabando()) ui_parar();
        else ui_grabar(g_estado.grab_adpcm, 0);
        break;
    case MODO_REPRODUCIR:
        if (g_estado.repr_activo) ui_parar();
        else ui_reproducir(g_estado.repr_indice);
        break;
    case MODO_RAM:
        if (g_estado.ram != RAM_GRABANDO) ui_ram(5);
        break;
    case MODO_WAVELET:
        g_estado.umbral = (umbral_t)((g_estado.umbral + 1) % 3);
        printf("[umbral] %s\n", UMBRAL_NOMBRES[g_estado.umbral]);
        break;
    default:
        break;
    }
}

void ui_seleccion(void)
{
    if (g_estado.modo == MODO_REPRODUCIR) {
        ui_siguiente();
    } else if (g_estado.modo == MODO_GRABAR) {
        g_estado.grab_adpcm = !g_estado.grab_adpcm;
        printf("[formato] %s\n", g_estado.grab_adpcm ? "IMA ADPCM" : "WAV PCM16");
    } else {
        siguiente_filtro();
    }
}

void ui_imprimir_estado(void)
{
    printf("Modo %s | fs entrada %lu Hz, salida %lu Hz | eq %s | filtro %s | pots %s | wavelet %s (umbral %s)\n",
           MODO_NOMBRES[g_estado.modo], (unsigned long)g_estado.fs_rx, (unsigned long)g_estado.fs_tx,
           g_dsp.eq_on ? "si" : "no", FILTRO_NOMBRES[g_dsp.fil[g_dsp.fil_activo].tipo],
           g_estado.pots_activos ? "si" : "no", g_estado.wavelet_on ? "si" : "no", UMBRAL_NOMBRES[g_estado.umbral]);
    if (g_estado.modo == MODO_GRABAR) printf("  grabacion %s, formato %s\n", sd_grabando() ? "en curso" : "detenida",
                                             g_estado.grab_adpcm ? "IMA ADPCM" : "WAV PCM16");
    if (g_estado.modo == MODO_REPRODUCIR) printf("  archivo %d: %s (%s)\n", g_estado.repr_indice,
                                                 sd_archivo(g_estado.repr_indice) ?: "-",
                                                 g_estado.repr_activo ? "sonando" : "detenido");
}

// ---------------------------------------------------------------- pulsadores
typedef struct {
    gpio_num_t pin;
    void (*corto)(void);
    void (*largo)(void);
    int estable, cuenta;            // estado sin rebote (1 = apretado) y lecturas iguales seguidas
    int64_t t_baja;
    bool largo_hecho;
} pulsador_t;

static void modo_siguiente(void)
{
    static const modo_t orden[] = {MODO_MONITOR, MODO_GRABAR, MODO_REPRODUCIR, MODO_RAM, MODO_WAVELET, MODO_TONO};
    int i = 0;
    while (i < 6 && orden[i] != g_estado.modo) i++;
    ui_modo(orden[(i + 1) % 6]);
}

static void pots_alternar(void)
{
    g_estado.pots_activos = !g_estado.pots_activos;
    printf("[pots] %s\n", g_estado.pots_activos ? "si" : "no");
}

void pulsadores_tarea(void *p)
{
    (void)p;
    pulsador_t b[3] = {
        {.pin = PIN_BTN_MODO, .corto = modo_siguiente, .largo = ui_alternar_eq},
        {.pin = PIN_BTN_ACCION, .corto = ui_accion, .largo = ui_alternar_filtro},
        {.pin = PIN_BTN_SEL, .corto = ui_seleccion, .largo = pots_alternar},
    };
    for (int k = 0; k < 3; k++) {
        gpio_config_t c = {
            .pin_bit_mask = 1ULL << b[k].pin,
            .mode = GPIO_MODE_INPUT,
            .pull_up_en = GPIO_PULLUP_ENABLE,
            .pull_down_en = GPIO_PULLDOWN_DISABLE,
            .intr_type = GPIO_INTR_DISABLE,
        };
        gpio_config(&c);
    }
    while (1) {
        vTaskDelay(pdMS_TO_TICKS(10));
        int64_t ahora = esp_timer_get_time();
        for (int k = 0; k < 3; k++) {
            pulsador_t *q = &b[k];
            int lectura = gpio_get_level(q->pin) == 0;      // activo en bajo
            if (lectura == q->estable) { q->cuenta = 0; }
            else if (++q->cuenta >= 3) {                     // 30 ms estable: cambio valido (antirrebote)
                q->estable = lectura;
                q->cuenta = 0;
                if (lectura) { q->t_baja = ahora; q->largo_hecho = false; }
                else if (!q->largo_hecho) q->corto();
            }
            if (q->estable && !q->largo_hecho && ahora - q->t_baja > 700000) {
                q->largo_hecho = true;
                q->largo();
            }
        }
    }
}

// ---------------------------------------------------------------- carga por tarea (P12c)
#define MAX_TAREAS 24

void ui_carga(int segundos)
{
    static TaskStatus_t a[MAX_TAREAS], b[MAX_TAREAS];
    configRUN_TIME_COUNTER_TYPE ta, tb;
    if (segundos <= 0) segundos = 2;
    UBaseType_t na = uxTaskGetSystemState(a, MAX_TAREAS, &ta);
    vTaskDelay(pdMS_TO_TICKS(1000 * segundos));
    UBaseType_t nb = uxTaskGetSystemState(b, MAX_TAREAS, &tb);
    float total = (float)(tb - ta);                       // tiempo transcurrido en la unidad del contador
    float ocio[2] = {0, 0};
    printf("Modo %s, %d s. %% de un nucleo por tarea (contador de esp_timer):\n", MODO_NOMBRES[g_estado.modo], segundos);
    printf("  %-12s %4s %6s %8s %14s\n", "tarea", "prio", "nucleo", "CPU %", "pila libre min");
    for (UBaseType_t i = 0; i < nb; i++) {
        configRUN_TIME_COUNTER_TYPE antes = 0;
        for (UBaseType_t j = 0; j < na; j++) if (a[j].xHandle == b[i].xHandle) antes = a[j].ulRunTimeCounter;
        float pct = total > 0 ? 100.0f * (float)(b[i].ulRunTimeCounter - antes) / total : 0.0f;
        int nucleo = (int)b[i].xCoreID;
        if (strncmp(b[i].pcTaskName, "IDLE", 4) == 0 && nucleo >= 0 && nucleo < 2) ocio[nucleo] += pct;
        printf("  %-12s %4u %6s %8.1f %12u B\n", b[i].pcTaskName, (unsigned)b[i].uxCurrentPriority,
               nucleo == 0 ? "0" : nucleo == 1 ? "1" : "libre", pct, (unsigned)b[i].usStackHighWaterMark);
    }
    printf("Carga: nucleo 0 %.1f %%, nucleo 1 %.1f %%\n", 100.0f - ocio[0], 100.0f - ocio[1]);
    printf("Memoria: interna libre %u B (minimo historico %u B, bloque mayor %u B), PSRAM libre %u B\n",
           (unsigned)heap_caps_get_free_size(MALLOC_CAP_INTERNAL),
           (unsigned)heap_caps_get_minimum_free_size(MALLOC_CAP_INTERNAL),
           (unsigned)heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL),
           (unsigned)heap_caps_get_free_size(MALLOC_CAP_SPIRAM));
    printf("Contadores: bloques perdidos %lu, subdesbordes I2S %lu, recortes %lu, reinicios %lu\n",
           (unsigned long)g_estado.bloques_perdidos, (unsigned long)audio_subdesbordes(),
           (unsigned long)g_dsp.recortes, (unsigned long)ui_reinicios());
}

// ---------------------------------------------------------------- prueba de resistencia (P12d)
static int minutos_resistencia = 30;

static void resistencia_tarea(void *p)
{
    (void)p;
    int64_t fin = esp_timer_get_time() + (int64_t)minutos_resistencia * 60 * 1000000;
    uint32_t perd0 = g_estado.bloques_perdidos, sub0 = audio_subdesbordes(), ciclos = 0, fallos = 0;
    size_t min0 = heap_caps_get_free_size(MALLOC_CAP_INTERNAL);
    printf("Resistencia: %d min alternando monitor, grabar ADPCM, reproducir, RAM, wavelet y tono\n", minutos_resistencia);
    while (esp_timer_get_time() < fin && g_estado.resistencia) {
        ciclos++;
        ui_modo(MODO_MONITOR);
        vTaskDelay(pdMS_TO_TICKS(15000));
        if (sd_montada()) {
            if (!ui_grabar(true, 10)) fallos++;
            vTaskDelay(pdMS_TO_TICKS(11000));
            ui_parar();
            if (ui_reproducir(g_estado.repr_indice)) {
                vTaskDelay(pdMS_TO_TICKS(20000));
                ui_parar();
                ui_siguiente();
            } else {
                fallos++;
            }
        }
        ui_ram(5);
        vTaskDelay(pdMS_TO_TICKS(12000));
        ui_modo(MODO_WAVELET);
        g_estado.umbral = UMBRAL_SUAVE;
        vTaskDelay(pdMS_TO_TICKS(15000));
        ui_modo(MODO_TONO);
        vTaskDelay(pdMS_TO_TICKS(5000));
        printf("[resistencia] ciclo %lu: perdidos %lu, subdesbordes %lu, RAM libre %u B (minimo %u B), fallos %lu\n",
               (unsigned long)ciclos, (unsigned long)(g_estado.bloques_perdidos - perd0),
               (unsigned long)(audio_subdesbordes() - sub0),
               (unsigned)heap_caps_get_free_size(MALLOC_CAP_INTERNAL),
               (unsigned)heap_caps_get_minimum_free_size(MALLOC_CAP_INTERNAL), (unsigned long)fallos);
    }
    size_t libre = heap_caps_get_free_size(MALLOC_CAP_INTERNAL);
    printf("Resistencia terminada: %lu ciclos, fallos %lu, reinicios %lu, bloques perdidos %lu, subdesbordes %lu,\n"
           "  RAM libre al inicio %u B y al final %u B (una diferencia creciente indicaria una fuga)\n",
           (unsigned long)ciclos, (unsigned long)fallos, (unsigned long)ui_reinicios(),
           (unsigned long)(g_estado.bloques_perdidos - perd0), (unsigned long)(audio_subdesbordes() - sub0),
           (unsigned)min0, (unsigned)libre);
    g_estado.resistencia = false;
    vTaskDelete(NULL);
}

void ui_resistencia(int minutos)
{
    if (g_estado.resistencia) { g_estado.resistencia = false; printf("Se detendra al terminar el ciclo actual\n"); return; }
    minutos_resistencia = minutos > 0 ? minutos : 30;
    g_estado.resistencia = true;
    xTaskCreatePinnedToCore(resistencia_tarea, "resist", 4096, NULL, 2, NULL, 0);
}
