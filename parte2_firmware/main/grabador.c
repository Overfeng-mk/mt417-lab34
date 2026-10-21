#include "grabador.h"
#include <string.h>

const uint16_t GRAB_HIST_MS[7] = {1, 2, 5, 10, 20, 50, 100};

static void volcar(grabador_t *g, int bytes)
{
    // Escribe los primeros 'bytes' del buffer y mide cuanto tarda la microSD
    uint64_t t0 = g->reloj_us ? g->reloj_us() : 0;
    if (fwrite(g->buf, 1, (size_t)bytes, g->f) != (size_t)bytes) g->error = true;
    if (g->reloj_us) {
        uint32_t dt = (uint32_t)(g->reloj_us() - t0);
        g->escrituras++;
        g->lat_suma_us += dt;
        if (dt > g->lat_max_us) g->lat_max_us = dt;
        int k = 0;
        while (k < 7 && dt >= GRAB_HIST_MS[k] * 1000u) k++;
        g->hist[k]++;
    }
    memmove(g->buf, g->buf + bytes, (size_t)(g->n - bytes));
    g->n -= bytes;
}

static void agregar(grabador_t *g, const uint8_t *b, int n)
{
    while (n > 0) {
        int k = GRAB_TROZO - g->n;
        if (k > n) k = n;
        memcpy(g->buf + g->n, b, (size_t)k);
        g->n += k; b += k; n -= k;
        if (g->n == GRAB_TROZO) volcar(g, GRAB_TROZO);
    }
}

static size_t cabecera(grabador_t *g, uint8_t *h)
{
    return g->adpcm ? wav_ima_cabecera(h, g->fs, g->muestras, g->bytes_datos)
                    : wav_pcm_cabecera(h, g->fs, g->muestras);
}

int grab_abrir(grabador_t *g, FILE *f, uint32_t fs, bool adpcm, uint64_t (*reloj_us)(void))
{
    memset(g, 0, sizeof(*g));
    g->f = f;
    g->fs = fs;
    g->adpcm = adpcm;
    g->reloj_us = reloj_us;
    uint8_t h[64];
    size_t n = cabecera(g, h);                      // tamanos en cero por ahora
    agregar(g, h, (int)n);
    return f ? 0 : -1;
}

static void bloque_adpcm(grabador_t *g, int n)
{
    uint8_t b[IMA_BLOQUE_BYTES];
    ima_codificar_bloque(&g->ima, g->pend, n, b);
    agregar(g, b, IMA_BLOQUE_BYTES);
    g->bytes_datos += IMA_BLOQUE_BYTES;
}

int grab_escribir(grabador_t *g, const int16_t *x, int n)
{
    g->muestras += (uint32_t)n;
    if (!g->adpcm) {
        // PCM de 16 bits little-endian (el ESP32 ya es little-endian)
        agregar(g, (const uint8_t *)x, n * 2);
        g->bytes_datos += (uint32_t)n * 2;
        return g->error ? -1 : 0;
    }
    while (n > 0) {
        int k = IMA_MUESTRAS_BLOQUE - g->npend;
        if (k > n) k = n;
        memcpy(g->pend + g->npend, x, (size_t)k * sizeof(int16_t));
        g->npend += k; x += k; n -= k;
        if (g->npend == IMA_MUESTRAS_BLOQUE) {
            bloque_adpcm(g, IMA_MUESTRAS_BLOQUE);
            g->npend = 0;
        }
    }
    return g->error ? -1 : 0;
}

int grab_cerrar(grabador_t *g)
{
    if (g->adpcm && g->npend > 0) {               // ultimo bloque incompleto: se rellena con ceros
        bloque_adpcm(g, g->npend);
        g->npend = 0;
    }
    if (g->n > 0) volcar(g, g->n);
    // Reescribir la cabecera con los tamanos finales
    uint8_t h[64];
    size_t n = cabecera(g, h);
    if (fseek(g->f, 0, SEEK_SET) != 0 || fwrite(h, 1, n, g->f) != n) g->error = true;
    if (fclose(g->f) != 0) g->error = true;
    g->f = NULL;
    return g->error ? -1 : 0;
}
