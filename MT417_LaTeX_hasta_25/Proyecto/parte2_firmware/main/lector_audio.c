#include "lector_audio.h"
#include <string.h>
#include "ima_adpcm.h"

static uint32_t le32(const uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((uint32_t)p[3] << 24); }
static uint16_t le16(const uint8_t *p) { return (uint16_t)(p[0] | (p[1] << 8)); }

// Lee exactamente n bytes (o menos solo al final del archivo)
static size_t leer_todo(lector_t *l, uint8_t *buf, size_t n)
{
    size_t total = 0;
    while (total < n) {
        size_t r = l->leer(l->ctx, buf + total, n - total);
        if (r == 0) break;
        total += r;
    }
    return total;
}

static void descartar(lector_t *l, uint32_t n)
{
    uint8_t tmp[64];
    while (n > 0) {
        size_t k = n > sizeof(tmp) ? sizeof(tmp) : n;
        if (leer_todo(l, tmp, k) < k) return;
        n -= (uint32_t)k;
    }
}

const char *lector_nombre_formato(lector_formato_t f)
{
    switch (f) {
    case FMT_WAV_PCM: return "WAV PCM";
    case FMT_WAV_IMA: return "WAV IMA ADPCM";
    case FMT_MP3: return "MP3";
    default: return "desconocido";
    }
}

static int abrir_wav(lector_t *l)
{
    uint8_t h[24];
    bool hay_fmt = false;
    while (1) {
        if (leer_todo(l, h, 8) < 8) return -1;
        uint32_t tam = le32(h + 4);
        if (memcmp(h, "fmt ", 4) == 0) {
            uint8_t f[40];
            uint32_t k = tam < sizeof(f) ? tam : sizeof(f);
            if (leer_todo(l, f, k) < k) return -1;
            descartar(l, tam - k + (tam & 1));
            uint16_t tag = le16(f);
            l->canales = le16(f + 2);
            l->fs = le32(f + 4);
            l->bloque_bytes = le16(f + 12);
            uint16_t bits = le16(f + 14);
            if (tag == 1 && bits == 16 && (l->canales == 1 || l->canales == 2)) l->formato = FMT_WAV_PCM;
            else if (tag == 0x11 && l->canales == 1 && l->bloque_bytes > 4 && l->bloque_bytes <= 2048) l->formato = FMT_WAV_IMA;
            else return -2;                                  // formato de WAV no soportado
            hay_fmt = true;
        } else if (memcmp(h, "fact", 4) == 0 && tam >= 4) {
            uint8_t f[4];
            if (leer_todo(l, f, 4) < 4) return -1;
            l->muestras_restantes = le32(f);
            descartar(l, tam - 4 + (tam & 1));
        } else if (memcmp(h, "data", 4) == 0) {
            if (!hay_fmt) return -1;
            l->datos_restantes = tam;
            if (l->formato == FMT_WAV_IMA && l->muestras_restantes == 0) {
                l->muestras_restantes = (tam / l->bloque_bytes) * (1 + 2 * (l->bloque_bytes - 4));
            }
            return 0;
        } else {
            descartar(l, tam + (tam & 1));                  // LIST, etc.
        }
    }
}

static void rellenar(lector_t *l)
{
    // Corre lo que queda al inicio y completa el buffer de entrada del MP3
    if (l->ent_n > 0 && l->ent_p != l->ent) memmove(l->ent, l->ent_p, l->ent_n);
    l->ent_p = l->ent;
    while (!l->fuente_agotada && l->ent_n < LECTOR_ENTRADA) {
        size_t r = l->leer(l->ctx, l->ent + l->ent_n, LECTOR_ENTRADA - l->ent_n);
        if (r == 0) l->fuente_agotada = true;
        l->ent_n += (int)r;
    }
}

int lector_abrir(lector_t *l, lector_fuente_t leer, void *ctx)
{
    memset(l, 0, sizeof(*l));
    l->leer = leer;
    l->ctx = ctx;
    uint8_t h[12];
    size_t n = leer_todo(l, h, 12);
    if (n == 12 && memcmp(h, "RIFF", 4) == 0 && memcmp(h + 8, "WAVE", 4) == 0) {
        return abrir_wav(l);
    }
    // MP3: los 12 bytes leidos pasan al buffer de entrada
    if (n > sizeof(h)) n = sizeof(h);
    memcpy(l->ent, h, n);
    l->ent_n = (int)n;
    l->ent_p = l->ent;
    if (n >= 10 && memcmp(h, "ID3", 3) == 0) {
        // Etiqueta ID3v2: tamano en 4 bytes de 7 bits; se salta para que no se confunda con datos
        uint32_t tam = ((h[6] & 0x7F) << 21) | ((h[7] & 0x7F) << 14) | ((h[8] & 0x7F) << 7) | (h[9] & 0x7F);
        if (h[5] & 0x10) tam += 10;                           // pie de pagina
        uint32_t ya = (uint32_t)n - 10;
        if (tam > ya) descartar(l, tam - ya);
        if (tam >= ya) { l->ent_n = 0; l->ent_p = l->ent; }
        else { l->ent_n = (int)(ya - tam); l->ent_p = l->ent + 10 + tam; }
    }
    l->mp3 = MP3InitDecoder();
    if (l->mp3 == NULL) return -3;
    l->formato = FMT_MP3;
    rellenar(l);
    // Leer la primera cabecera para conocer fs y canales
    int off = MP3FindSyncWord(l->ent_p, l->ent_n);
    if (off < 0) return -1;
    MP3FrameInfo fi;
    if (MP3GetNextFrameInfo(l->mp3, &fi, l->ent_p + off) != ERR_MP3_NONE) return -1;
    l->fs = (uint32_t)fi.samprate;
    l->canales = fi.nChans;
    l->bitrate = (uint32_t)fi.bitrate;
    return 0;
}

static int leer_mp3(lector_t *l, int16_t *mono, int max)
{
    for (int intentos = 0; intentos < 64; intentos++) {
        if (l->ent_n < LECTOR_ENTRADA / 2) rellenar(l);
        if (l->ent_n <= 0) return 0;
        int off = MP3FindSyncWord(l->ent_p, l->ent_n);
        if (off < 0) {                                        // sin sincronia: descartar y seguir leyendo
            l->ent_p += l->ent_n > 3 ? l->ent_n - 3 : 0;
            l->ent_n = l->ent_n > 3 ? 3 : l->ent_n;
            if (l->fuente_agotada) return 0;
            continue;
        }
        l->ent_p += off;
        l->ent_n -= off;
        int err = MP3Decode(l->mp3, &l->ent_p, &l->ent_n, l->pcm, 0);
        if (err == ERR_MP3_NONE) {
            MP3FrameInfo fi;
            MP3GetLastFrameInfo(l->mp3, &fi);
            l->tramas++;
            l->bitrate = (uint32_t)fi.bitrate;
            int n = fi.outputSamps / (fi.nChans > 0 ? fi.nChans : 1);
            if (n > max) n = max;
            if (fi.nChans == 2) {
                for (int k = 0; k < n; k++) mono[k] = (int16_t)(((int32_t)l->pcm[2 * k] + l->pcm[2 * k + 1]) / 2);
            } else {
                memcpy(mono, l->pcm, (size_t)n * sizeof(int16_t));
            }
            return n;
        }
        if (err == ERR_MP3_INDATA_UNDERFLOW) {
            if (l->fuente_agotada) return 0;
            rellenar(l);
            continue;
        }
        if (err == ERR_MP3_MAINDATA_UNDERFLOW) continue;     // al inicio falta la reserva de bits: siguiente trama
        // Cualquier otro error: trama danada; se salta un byte y se busca la siguiente sincronia
        l->errores++;
        if (l->ent_n > 0) { l->ent_p++; l->ent_n--; }
    }
    return 0;
}

int lector_leer(lector_t *l, int16_t *mono, int max)
{
    if (max > LECTOR_MAX_MUESTRAS) max = LECTOR_MAX_MUESTRAS;
    switch (l->formato) {
    case FMT_WAV_PCM: {
        uint32_t bytes = (uint32_t)max * 2 * l->canales;
        if (bytes > l->datos_restantes) bytes = l->datos_restantes;
        uint8_t *b = (uint8_t *)l->pcm;
        size_t r = leer_todo(l, b, bytes);
        l->datos_restantes -= (uint32_t)r;
        int n = (int)(r / (2 * l->canales));
        for (int k = 0; k < n; k++) {
            if (l->canales == 2) mono[k] = (int16_t)(((int32_t)(int16_t)le16(b + 4 * k) + (int16_t)le16(b + 4 * k + 2)) / 2);
            else mono[k] = (int16_t)le16(b + 2 * k);
        }
        return n;
    }
    case FMT_WAV_IMA: {
        // Un bloque decodificado puede tener mas muestras que max (nBlockAlign grande): se entrega por partes
        if (l->pend_n == 0) {
            if (l->datos_restantes < (uint32_t)l->bloque_bytes || l->muestras_restantes == 0) return 0;
            int spb = 1 + 2 * (l->bloque_bytes - 4);
            if (spb > LECTOR_MAX_MUESTRAS * 2) return 0;
            if (leer_todo(l, l->ent, (size_t)l->bloque_bytes) < (size_t)l->bloque_bytes) return 0;
            l->datos_restantes -= (uint32_t)l->bloque_bytes;
            ima_decodificar_bloque_n(l->ent, l->bloque_bytes, l->pcm);
            l->pend_n = spb;
            if ((uint32_t)l->pend_n > l->muestras_restantes) l->pend_n = (int)l->muestras_restantes;
            l->muestras_restantes -= (uint32_t)l->pend_n;
            l->pend_i = 0;
            l->tramas++;
        }
        int n = l->pend_n < max ? l->pend_n : max;
        memcpy(mono, l->pcm + l->pend_i, (size_t)n * sizeof(int16_t));
        l->pend_i += n;
        l->pend_n -= n;
        return n;
    }
    case FMT_MP3:
        return leer_mp3(l, mono, max);
    default:
        return 0;
    }
}

void lector_cerrar(lector_t *l)
{
    if (l->mp3) MP3FreeDecoder(l->mp3);
    l->mp3 = NULL;
    l->formato = FMT_DESCONOCIDO;
}
