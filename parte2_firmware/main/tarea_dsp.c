#include "tarea_dsp.h"
#include <stdio.h>
#include <string.h>
#include <math.h>
#include "freertos/task.h"
#include "esp_cpu.h"
#include "esp_heap_caps.h"
#include "esp_timer.h"
#include "estado.h"
#include "audio_io.h"
#include "sd_io.h"
#include "lector_audio.h"
#include "ima_adpcm.h"
#include "wavelet_rt.h"

QueueHandle_t g_q_entrada;
dsp_cadena_t g_dsp;

#define F_CPU   (CONFIG_ESP_DEFAULT_CPU_FREQ_MHZ * 1e6f)
#define DMA_TX_DESC  6                      // igual que en audio_io.c

static float y[LECTOR_MAX_MUESTRAS];
static int16_t pcm[LECTOR_MAX_MUESTRAS];
static lector_t lector;
static wrt_t wrt;
static float fase = 0.0f;
static float rampa_g = 0.0f, rampa_paso = 0.0f;
static bool por_mic = true;                 // quien marca el ritmo: el microfono o la salida
static uint32_t iteracion = 0;              // bloques del microfono atendidos (base de tiempo del eco)

static uint32_t ciclos(void) { return esp_cpu_get_cycle_count(); }

// ---------------------------------------------------------------- salida
// Rampa de ganancia: evita clics al empezar, detener o cambiar de fs (P11d)
static void subir(void)
{
    rampa_g = 0.0f;
    rampa_paso = 1.0f / (0.01f * g_estado.fs_tx);      // 10 ms
}

static void aplicar_rampa(float *x, int n)
{
    if (rampa_paso == 0.0f && rampa_g == 1.0f) return;
    for (int k = 0; k < n; k++) {
        rampa_g += rampa_paso;
        if (rampa_g >= 1.0f) { rampa_g = 1.0f; if (rampa_paso > 0) rampa_paso = 0.0f; }
        if (rampa_g <= 0.0f) { rampa_g = 0.0f; if (rampa_paso < 0) rampa_paso = 0.0f; }
        x[k] *= rampa_g;
    }
}

// [wavelet] -> filtro -> EQ -> limitador -> rampa -> I2S1
static void procesar_y_escribir(float *x, int n)
{
    uint32_t c0 = ciclos();
    if (g_estado.wavelet_on) {
        wrt_procesar(&wrt, x, n, g_estado.umbral);
        for (int j = 0; j <= WRT_J; j++) g_estado.energias_db[j] = 10.0f * log10f(wrt.energia[j] + 1e-12f);
        g_estado.ciclos_wavelet = wrt.ciclos_ultima;
        g_estado.ciclos_wavelet_max = wrt.ciclos_max;
    }
    dsp_procesar(&g_dsp, x, n);
    g_estado.ciclos_dsp = (uint32_t)((uint64_t)(ciclos() - c0) * TAM_BLOQUE / n);   // por bloque de 256
    aplicar_rampa(x, n);
    audio_escribir_bloque(x, n);
}

static void escribir_silencio(int n)
{
    static const float z[TAM_BLOQUE] = {0};
    while (n > 0) {
        int m = n > TAM_BLOQUE ? TAM_BLOQUE : n;
        audio_escribir_bloque(z, m);
        n -= m;
    }
}

// Cambio de fs del I2S1 sin clics (P11d): la senal anterior ya termino en silencio o en rampa de bajada;
// se llenan los descriptores DMA con ceros, se reconfigura el reloj, se recalculan los coeficientes con el
// estado de los filtros ya en cero y la senal nueva entra con rampa de subida.
static void fijar_fs_tx(uint32_t fs)
{
    if (fs == g_estado.fs_tx) return;
    float z[TAM_BLOQUE];
    for (int k = 0; k < DMA_TX_DESC + 1; k++) {
        memset(z, 0, sizeof(z));
        dsp_procesar(&g_dsp, z, TAM_BLOQUE);           // vacia el estado de los filtros y conmuta pendientes
        escribir_silencio(TAM_BLOQUE);
    }
    audio_tx_fijar_fs(fs);
    dsp_fijar_fs(&g_dsp, fs);
    memset(z, 0, sizeof(z));
    dsp_procesar(&g_dsp, z, TAM_BLOQUE);               // conmuta a los coeficientes nuevos
    wrt_reiniciar(&wrt);
    g_estado.fs_tx = fs;
    subir();
}

// ---------------------------------------------------------------- reproductor (P11)
static bool repr_abierto = false;
static struct {
    uint32_t llamadas, muestras, max_n;
    uint64_t c_dec, c_proc;
    uint32_t c_dec_max, c_proc_max;       // por llamada (una trama en MP3)
    uint32_t sub0, sub;
    int64_t t0_us, t_us;
    uint32_t fs, bitrate, errores;
    lector_formato_t formato;
    bool listo;
} rs;

static void repr_empezar(void)
{
    g_estado.repr_pedido = false;
    if (lector_abrir(&lector, sd_fuente_leer, NULL) != 0) {
        printf("Formato no soportado (WAV PCM16, WAV IMA ADPCM mono o MP3)\n");
        sd_reproducir_parar();
        return;
    }
    printf("Reproduciendo %s: %s, %lu Hz, %d canal(es)%s\n", sd_archivo(g_estado.repr_indice) ?: "?",
           lector_nombre_formato(lector.formato), (unsigned long)lector.fs, lector.canales,
           lector.canales == 2 ? ", se mezcla a mono antes de procesar" : "");
    memset(&rs, 0, sizeof(rs));
    rs.fs = lector.fs;
    rs.formato = lector.formato;
    repr_abierto = true;
    g_estado.repr_activo = true;
    if (lector.fs != g_estado.fs_tx) fijar_fs_tx(lector.fs);
    else subir();
}

static void repr_terminar(bool natural)
{
    rs.errores = lector.errores;
    lector_cerrar(&lector);
    sd_reproducir_parar();
    repr_abierto = false;
    g_estado.repr_activo = false;
    g_estado.repr_parar = false;
    rs.listo = true;
    printf("%s\n", natural ? "Fin del archivo" : "Reproduccion detenida");
    tarea_dsp_imprimir_repr();
}

static void repr_paso(void)
{
    uint32_t c0 = ciclos();
    int n = lector_leer(&lector, pcm, LECTOR_MAX_MUESTRAS);
    uint32_t c_dec = ciclos() - c0;
    if (n <= 0) {
        escribir_silencio(TAM_BLOQUE);
        repr_terminar(true);
        return;
    }
    if (lector.fs != g_estado.fs_tx) fijar_fs_tx(lector.fs);
    for (int k = 0; k < n; k++) y[k] = pcm[k] * (1.0f / 32768.0f);
    bool parar = g_estado.repr_parar;
    if (parar) rampa_paso = -1.0f / n;                 // desvanece en esta porcion
    uint32_t c1 = ciclos();
    procesar_y_escribir(y, n);
    uint32_t c_proc = ciclos() - c1;                   // incluye la espera de i2s_channel_write si el DMA esta lleno
    // Estadisticas (la primera porcion no cuenta: hasta ahi el DMA pudo vaciarse mientras se abria el archivo)
    if (rs.llamadas == 0) {
        rs.sub0 = audio_subdesbordes();
        rs.t0_us = esp_timer_get_time();
    } else {
        rs.c_dec += c_dec;
        rs.c_proc += g_estado.ciclos_dsp * (uint64_t)n / TAM_BLOQUE;
        if (c_dec > rs.c_dec_max) rs.c_dec_max = c_dec;
        uint32_t cp = (uint32_t)((uint64_t)g_estado.ciclos_dsp * n / TAM_BLOQUE);
        if (cp > rs.c_proc_max) rs.c_proc_max = cp;
        rs.muestras += n;
        (void)c_proc;
    }
    rs.llamadas++;
    if ((uint32_t)n > rs.max_n) rs.max_n = n;
    rs.sub = audio_subdesbordes() - rs.sub0;
    rs.t_us = esp_timer_get_time() - rs.t0_us;
    rs.bitrate = lector.bitrate;
    if (parar) {
        escribir_silencio(TAM_BLOQUE);
        repr_terminar(false);
    }
}

void tarea_dsp_imprimir_repr(void)
{
    if (rs.muestras == 0) { printf("Sin reproduccion medida\n"); return; }
    // Todo se expresa por trama MPEG-1 de 1152 muestras para comparar formatos
    float por_trama = 1152.0f / rs.muestras;
    float dec_ms = rs.c_dec * por_trama / F_CPU * 1e3f;
    float proc_ms = rs.c_proc * por_trama / F_CPU * 1e3f;
    float trama_ms = 1152.0f / rs.fs * 1e3f;
    printf("%s a %lu Hz%s: %.1f s reproducidos, %lu llamadas al decodificador (hasta %lu muestras)\n",
           lector_nombre_formato(rs.formato), (unsigned long)rs.fs,
           rs.formato == FMT_MP3 ? "" : " (MP3: una llamada = una trama)", rs.t_us / 1e6f,
           (unsigned long)rs.llamadas, (unsigned long)rs.max_n);
    if (rs.formato == FMT_MP3) printf("  tasa del ultimo marco %lu kbit/s, errores de decodificacion %lu\n",
                                      (unsigned long)(rs.bitrate / 1000), (unsigned long)rs.errores);
    printf("  por trama de 1152 muestras (%.2f ms): decodificar %.3f ms (max %.3f por llamada), procesar %.3f ms (max %.3f)\n",
           trama_ms, dec_ms, rs.c_dec_max / F_CPU * 1e3f, proc_ms, rs.c_proc_max / F_CPU * 1e3f);
    printf("  carga del nucleo 1 por la cadena: %.1f %%; subdesbordamientos del I2S1: %lu\n",
           100.0f * (dec_ms + proc_ms) / trama_ms, (unsigned long)rs.sub);
    printf("  DMA de salida: %d descriptores x %d muestras = %.1f ms de latencia de salida\n",
           DMA_TX_DESC, TAM_BLOQUE, DMA_TX_DESC * TAM_BLOQUE * 1e3f / rs.fs);
}

// ---------------------------------------------------------------- grabacion en RAM (P10e)
static uint8_t *ram_buf = NULL;
static uint32_t ram_cap = 0, ram_bloques = 0, ram_lect = 0, ram_fs = 0;
static ima_estado_t ram_ima;
static int16_t ram_pend[IMA_MUESTRAS_BLOQUE];
static int ram_npend = 0, ram_dec_i = 0, ram_dec_n = 0, ram_pausa = 0;
static uint64_t ram_c_cod = 0, ram_c_dec = 0;
static uint32_t ram_m_cod = 0, ram_m_dec = 0;

static void ram_liberar(void)
{
    free(ram_buf);
    ram_buf = NULL;
    ram_cap = ram_bloques = 0;
    g_estado.ram = RAM_VACIO;
}

static void ram_empezar(void)
{
    g_estado.ram_pedido = false;
    ram_liberar();
    uint32_t s = g_estado.ram_segundos ? g_estado.ram_segundos : 5;
    ram_fs = g_estado.fs_rx;
    uint32_t muestras = s * ram_fs;
    ram_cap = (muestras + IMA_MUESTRAS_BLOQUE - 1) / IMA_MUESTRAS_BLOQUE;
    ram_buf = heap_caps_malloc(ram_cap * IMA_BLOQUE_BYTES, MALLOC_CAP_INTERNAL | MALLOC_CAP_8BIT);
    if (!ram_buf) {
        printf("No hay %lu B contiguos en la RAM interna (bloque libre mayor %u B)\n",
               (unsigned long)(ram_cap * IMA_BLOQUE_BYTES),
               (unsigned)heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL));
        ram_cap = 0;
        return;
    }
    memset(&ram_ima, 0, sizeof(ram_ima));
    ram_npend = 0;
    ram_c_cod = ram_c_dec = 0;
    ram_m_cod = ram_m_dec = 0;
    g_estado.ram = RAM_GRABANDO;
    printf("Grabando %lu s en RAM (IMA ADPCM, %lu B)...\n", (unsigned long)s, (unsigned long)(ram_cap * IMA_BLOQUE_BYTES));
}

static void ram_grabar(const float *x)
{
    for (int k = 0; k < TAM_BLOQUE && g_estado.ram == RAM_GRABANDO; k++) {
        float v = x[k] * 32768.0f;
        if (v > 32767.0f) v = 32767.0f;
        if (v < -32768.0f) v = -32768.0f;
        ram_pend[ram_npend++] = (int16_t)lrintf(v);
        if (ram_npend == IMA_MUESTRAS_BLOQUE) {
            uint32_t c0 = ciclos();
            ima_codificar_bloque(&ram_ima, ram_pend, IMA_MUESTRAS_BLOQUE, ram_buf + ram_bloques * IMA_BLOQUE_BYTES);
            ram_c_cod += ciclos() - c0;
            ram_m_cod += IMA_MUESTRAS_BLOQUE;
            ram_npend = 0;
            if (++ram_bloques == ram_cap) {
                ram_lect = 0;
                ram_dec_i = ram_dec_n = 0;
                ram_pausa = 0;
                g_estado.ram = RAM_REPRODUCIENDO;
                printf("Listo. Reproduciendo en bucle con filtro y EQ (cambie ganancias o potenciometros en vivo).\n");
                tarea_dsp_imprimir_ram();
            }
        }
    }
}

// Entrega TAM_BLOQUE muestras de la grabacion; entre vueltas deja 0.5 s de silencio
static void ram_reproducir_bloque(float *x)
{
    for (int k = 0; k < TAM_BLOQUE; k++) {
        if (ram_pausa > 0) { ram_pausa--; x[k] = 0.0f; continue; }
        if (ram_dec_i == ram_dec_n) {
            if (ram_lect == ram_bloques) {
                ram_lect = 0;
                ram_pausa = ram_fs / 2;
                x[k] = 0.0f;
                ram_dec_i = ram_dec_n = 0;
                continue;
            }
            uint32_t c0 = ciclos();
            ima_decodificar_bloque(ram_buf + ram_lect * IMA_BLOQUE_BYTES, pcm);
            ram_c_dec += ciclos() - c0;
            ram_m_dec += IMA_MUESTRAS_BLOQUE;
            ram_lect++;
            ram_dec_i = 0;
            ram_dec_n = IMA_MUESTRAS_BLOQUE;
        }
        x[k] = pcm[ram_dec_i++] * (1.0f / 32768.0f);
    }
}

void tarea_dsp_imprimir_ram(void)
{
    uint32_t fs = ram_fs ? ram_fs : FS_GRABACION;
    uint32_t s = g_estado.ram_segundos ? g_estado.ram_segundos : 5;
    uint32_t m = s * fs;
    printf("%lu s a %lu Hz = %lu muestras: int16 %lu B, float32 %lu B, IMA ADPCM %lu B (%lu bloques de 256 B)\n",
           (unsigned long)s, (unsigned long)fs, (unsigned long)m, (unsigned long)(2 * m), (unsigned long)(4 * m),
           (unsigned long)(((m + IMA_MUESTRAS_BLOQUE - 1) / IMA_MUESTRAS_BLOQUE) * IMA_BLOQUE_BYTES),
           (unsigned long)((m + IMA_MUESTRAS_BLOQUE - 1) / IMA_MUESTRAS_BLOQUE));
    printf("RAM interna libre %u B, bloque contiguo mayor %u B, PSRAM libre %u B\n",
           (unsigned)heap_caps_get_free_size(MALLOC_CAP_INTERNAL),
           (unsigned)heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL),
           (unsigned)heap_caps_get_free_size(MALLOC_CAP_SPIRAM));
    if (ram_m_cod) printf("Ciclos por muestra: codificar ADPCM %.1f", (float)ram_c_cod / ram_m_cod);
    if (ram_m_dec) printf(", decodificar %.1f", (float)ram_c_dec / ram_m_dec);
    if (ram_m_cod) printf("\n");
}

// ---------------------------------------------------------------- latencia microfono -> parlante (P12b)
// Se emite un pulso corto y se busca en el microfono. Base de tiempo: un bloque de entrada por iteracion.
static struct {
    int estado;                // 0 inactivo, 1 midiendo ruido, 2 emitir, 3 escuchar
    uint32_t cont, k0;
    double suma;
    uint32_t nsuma;
    float umbral;
} eco;

static bool eco_bloque(const float *x, float *salida)
{
    if (eco.estado == 0) {
        if (!g_estado.eco_pedido) return false;
        g_estado.eco_pedido = false;
        eco.estado = 1;
        eco.cont = 0;
        eco.suma = 0;
        eco.nsuma = 0;
    }
    uint32_t fs = g_estado.fs_rx;
    memset(salida, 0, TAM_BLOQUE * sizeof(float));
    if (eco.estado == 1) {                              // 0.3 s de silencio para medir el ruido de fondo
        for (int k = 0; k < TAM_BLOQUE; k++) { eco.suma += x[k] * x[k]; }
        eco.nsuma += TAM_BLOQUE;
        if (++eco.cont * TAM_BLOQUE >= 0.3f * fs) {
            float rms = sqrtf(eco.suma / eco.nsuma);
            eco.umbral = fmaxf(10.0f * rms, 0.01f);
            eco.estado = 2;
        }
    } else if (eco.estado == 2) {                       // pulso de 2 kHz con ventana de Hann, 2 ms, al inicio del bloque
        int L = (int)(0.002f * fs);
        for (int k = 0; k < L && k < TAM_BLOQUE; k++) {
            float w = 0.5f * (1.0f - cosf(2.0f * (float)M_PI * k / L));
            salida[k] = 0.5f * w * sinf(2.0f * (float)M_PI * 2000.0f * k / fs);
        }
        eco.k0 = iteracion;
        eco.estado = 3;
    } else if (eco.estado == 3) {
        for (int k = 0; k < TAM_BLOQUE; k++) {
            if (fabsf(x[k]) > eco.umbral) {
                uint32_t L = (iteracion - eco.k0) * TAM_BLOQUE + k;
                printf("Latencia del lazo parlante -> aire -> microfono: %lu muestras = %.2f ms (umbral %.4f)\n",
                       (unsigned long)L, L * 1e3f / fs, eco.umbral);
                printf("  teoria: DMA de entrada ~%d muestras (1 bloque) + procesamiento %d + DMA de salida hasta %d (%d descriptores)\n"
                       "          + acustica d/343 m/s + retardo de grupo del INMP441; restar la acustica para la del modo Monitorear\n",
                       TAM_BLOQUE, TAM_BLOQUE, DMA_TX_DESC * TAM_BLOQUE, DMA_TX_DESC);
                eco.estado = 0;
                return true;
            }
        }
        if ((iteracion - eco.k0) * TAM_BLOQUE > fs / 2) {
            printf("No se detecto el pulso en 0.5 s (suba el volumen o acerque el microfono)\n");
            eco.estado = 0;
        }
    }
    return true;
}

// ---------------------------------------------------------------- modos
static void salir(modo_t m)
{
    switch (m) {
    case MODO_GRABAR:
        if (sd_grabando()) sd_grabar_parar();
        break;
    case MODO_REPRODUCIR:
        if (repr_abierto) { g_estado.repr_parar = true; repr_paso(); }
        else if (g_estado.repr_pedido) { g_estado.repr_pedido = false; sd_reproducir_parar(); }
        break;
    case MODO_RAM:
        if (g_estado.ram == RAM_REPRODUCIENDO) {
            ram_reproducir_bloque(y);
            rampa_paso = -1.0f / TAM_BLOQUE;
            procesar_y_escribir(y, TAM_BLOQUE);
        }
        ram_liberar();
        break;
    case MODO_WAVELET:
        g_estado.wavelet_on = false;
        g_estado.fs_pedida = FS_GRABACION;
        break;
    default:
        break;
    }
}

static void entrar(modo_t m)
{
    if (m == MODO_WAVELET) {
        g_estado.fs_pedida = 16000;                    // P13c
        wrt_reiniciar(&wrt);
        g_estado.wavelet_on = true;
    }
    if (m == MODO_RAM) g_estado.ram = RAM_VACIO;
}

static void atender_modo(void)
{
    static bool bajando = false;
    modo_t m = g_estado.modo_pedido;
    if (m == g_estado.modo) { bajando = false; return; }
    modo_t v = g_estado.modo;
    // Los modos que suenan con el ritmo del microfono terminan con un bloque de rampa de bajada (sin clic)
    if ((v == MODO_TONO || v == MODO_MONITOR || v == MODO_WAVELET) && por_mic && rampa_g > 0.0f) {
        if (!bajando) { bajando = true; rampa_paso = -1.0f / TAM_BLOQUE; }
        return;
    }
    bajando = false;
    salir(v);
    entrar(m);
    g_estado.modo = m;
    subir();
    printf("[modo] %s\n", MODO_NOMBRES[m]);
}

// ---------------------------------------------------------------- tarea
void tarea_dsp_iniciar(void)
{
    g_q_entrada = xQueueCreate(8, sizeof(bloque_t));
    wrt_iniciar(&wrt, ciclos);
}

static void bloque_del_microfono(bloque_t *b, float *out)
{
    iteracion++;
    if (g_estado.capturando) {
        for (int n = 0; n < TAM_BLOQUE && g_estado.cap_idx < g_estado.cap_len; n++) {
            float v = b->x[n] * 32767.0f;
            if (v > 32767.0f) v = 32767.0f;
            if (v < -32768.0f) v = -32768.0f;
            g_estado.cap_buf[g_estado.cap_idx++] = (int16_t)lrintf(v);
        }
        if (g_estado.cap_idx >= g_estado.cap_len) g_estado.capturando = false;
    }
    if (eco_bloque(b->x, out)) {                        // la medicion de latencia manda sobre la salida
        audio_escribir_bloque(out, TAM_BLOQUE);
        return;
    }
    switch (g_estado.modo) {
    case MODO_TONO: {
        float df = 2.0f * (float)M_PI * g_estado.tono_hz / g_estado.fs_tx;
        for (int n = 0; n < TAM_BLOQUE; n++) {
            out[n] = g_estado.tono_amp * sinf(fase);
            fase += df;
            if (fase > 2.0f * (float)M_PI) fase -= 2.0f * (float)M_PI;
        }
        procesar_y_escribir(out, TAM_BLOQUE);
        break;
    }
    case MODO_MONITOR:
    case MODO_WAVELET:
        memcpy(out, b->x, TAM_BLOQUE * sizeof(float));
        procesar_y_escribir(out, TAM_BLOQUE);
        break;
    case MODO_GRABAR:
        if (sd_grabando()) {
            sd_grabar_empujar(b->x, TAM_BLOQUE);
            g_estado.grab_muestras += TAM_BLOQUE;
            if (g_estado.grab_limite && g_estado.grab_muestras >= g_estado.grab_limite) sd_grabar_parar();
        }
        escribir_silencio(TAM_BLOQUE);                  // sin parlante: evita la realimentacion en la grabacion
        break;
    case MODO_RAM:
        if (g_estado.ram == RAM_GRABANDO) ram_grabar(b->x);
        escribir_silencio(TAM_BLOQUE);
        break;
    default:                                            // Reproducir sin archivo
        escribir_silencio(TAM_BLOQUE);
        break;
    }
}

void tarea_dsp(void *p)
{
    (void)p;
    static bloque_t b;
    subir();
    while (1) {
        atender_modo();
        if (g_estado.modo == MODO_REPRODUCIR && g_estado.repr_pedido && !repr_abierto) repr_empezar();
        if (g_estado.ram_parar) {
            g_estado.ram_parar = false;
            if (g_estado.ram == RAM_REPRODUCIENDO) {         // ultimo bloque con rampa de bajada
                ram_reproducir_bloque(y);
                rampa_paso = -1.0f / TAM_BLOQUE;
                procesar_y_escribir(y, TAM_BLOQUE);
            }
            if (g_estado.ram != RAM_VACIO) { ram_liberar(); printf("RAM liberada\n"); }
        }
        if (g_estado.modo == MODO_RAM && g_estado.ram_pedido) ram_empezar();

        bool marca_salida = (g_estado.modo == MODO_REPRODUCIR && repr_abierto) ||
                            (g_estado.modo == MODO_RAM && g_estado.ram == RAM_REPRODUCIENDO);
        if (marca_salida) {
            if (por_mic) {                              // el microfono deja de alimentar la cola
                por_mic = false;
                g_estado.mic_a_dsp = false;
            }
            if (g_estado.modo == MODO_REPRODUCIR) {
                repr_paso();
            } else {
                ram_reproducir_bloque(y);
                procesar_y_escribir(y, TAM_BLOQUE);
            }
            continue;
        }
        if (!por_mic) {                                 // vuelve el ritmo del microfono
            xQueueReset(g_q_entrada);
            por_mic = true;
            g_estado.mic_a_dsp = true;
            subir();
        }
        if (xQueueReceive(g_q_entrada, &b, pdMS_TO_TICKS(100)) != pdTRUE) continue;
        // En los modos del microfono la salida usa la misma fs que la entrada
        if (g_estado.fs_tx != g_estado.fs_rx) fijar_fs_tx(g_estado.fs_rx);
        bloque_del_microfono(&b, y);
    }
}
