#include "ima_adpcm.h"
#include <string.h>

static const int16_t PASO[89] = {
    7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97,
    107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796,
    876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428,
    4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350,
    22385, 24623, 27086, 29794, 32767
};
static const int8_t AJUSTE[8] = {-1, -1, -1, -1, 2, 4, 6, 8};

static inline int32_t saturar(int32_t v, int32_t lo, int32_t hi) { return v < lo ? lo : (v > hi ? hi : v); }

// Paso comun de codificador y decodificador: reconstruccion de la ec. (11) y adaptacion del paso
static inline void actualizar(ima_estado_t *st, uint8_t c)
{
    // ec. (11): |d| = paso (c2 + c1/2 + c0/4 + 1/8) = ((2 (c & 7) + 1) paso) / 8, truncado (igual que ffmpeg).
    // La version original de IMA suma q>>3 + q + q>>1 + q>>2 y difiere en 1 o 2 unidades.
    int32_t vp = ((2 * (c & 7) + 1) * (int32_t)PASO[st->indice]) >> 3;
    int32_t p = (c & 8) ? st->pred - vp : st->pred + vp;
    st->pred = (int16_t)saturar(p, -32768, 32767);
    st->indice = (uint8_t)saturar(st->indice + AJUSTE[c & 7], 0, 88);
}

static inline uint8_t codificar(ima_estado_t *st, int16_t x)
{
    int32_t dif = (int32_t)x - st->pred;
    uint8_t c = 0;
    if (dif < 0) { c = 8; dif = -dif; }
    int32_t q = PASO[st->indice];
    if (dif >= q) { c |= 4; dif -= q; }
    q >>= 1;
    if (dif >= q) { c |= 2; dif -= q; }
    q >>= 1;
    if (dif >= q) { c |= 1; }
    actualizar(st, c);                  // el codificador sigue exactamente al decodificador
    return c;
}

void ima_codificar_bloque(ima_estado_t *st, const int16_t *x, int n, uint8_t *bloque)
{
    int16_t m[IMA_MUESTRAS_BLOQUE] = {0};
    memcpy(m, x, (size_t)n * sizeof(int16_t));
    st->pred = m[0];
    bloque[0] = (uint8_t)(m[0] & 0xFF);
    bloque[1] = (uint8_t)((uint16_t)m[0] >> 8);
    bloque[2] = st->indice;
    bloque[3] = 0;
    for (int k = 0; k < 252; k++) {
        uint8_t lo = codificar(st, m[1 + 2 * k]);
        uint8_t hi = codificar(st, m[2 + 2 * k]);
        bloque[4 + k] = (uint8_t)(lo | (hi << 4));
    }
}

int ima_decodificar_bloque_n(const uint8_t *bloque, int bytes, int16_t *y)
{
    ima_estado_t st;
    st.pred = (int16_t)(bloque[0] | (bloque[1] << 8));
    st.indice = bloque[2] > 88 ? 88 : bloque[2];
    y[0] = st.pred;
    for (int k = 0; k < bytes - 4; k++) {
        actualizar(&st, bloque[4 + k] & 0x0F);
        y[1 + 2 * k] = st.pred;
        actualizar(&st, bloque[4 + k] >> 4);
        y[2 + 2 * k] = st.pred;
    }
    return 1 + 2 * (bytes - 4);
}

void ima_decodificar_bloque(const uint8_t *bloque, int16_t *y)
{
    ima_decodificar_bloque_n(bloque, IMA_BLOQUE_BYTES, y);
}

static uint8_t *u32(uint8_t *p, uint32_t v) { p[0] = v; p[1] = v >> 8; p[2] = v >> 16; p[3] = v >> 24; return p + 4; }
static uint8_t *u16(uint8_t *p, uint16_t v) { p[0] = v; p[1] = v >> 8; return p + 2; }
static uint8_t *txt(uint8_t *p, const char *s) { memcpy(p, s, 4); return p + 4; }

size_t wav_ima_cabecera(uint8_t *buf, uint32_t fs, uint32_t muestras, uint32_t bytes_datos)
{
    uint8_t *p = buf;
    p = txt(p, "RIFF"); p = u32(p, WAV_IMA_CABECERA - 8 + bytes_datos); p = txt(p, "WAVE");
    p = txt(p, "fmt "); p = u32(p, 20);
    p = u16(p, 0x0011); p = u16(p, 1); p = u32(p, fs); p = u32(p, (uint32_t)((uint64_t)fs * 256 / 505));
    p = u16(p, IMA_BLOQUE_BYTES); p = u16(p, 4); p = u16(p, 2); p = u16(p, IMA_MUESTRAS_BLOQUE);
    p = txt(p, "fact"); p = u32(p, 4); p = u32(p, muestras);
    p = txt(p, "data"); p = u32(p, bytes_datos);
    return (size_t)(p - buf);
}

size_t wav_pcm_cabecera(uint8_t *buf, uint32_t fs, uint32_t muestras)
{
    uint8_t *p = buf;
    uint32_t datos = muestras * 2;
    p = txt(p, "RIFF"); p = u32(p, 36 + datos); p = txt(p, "WAVE");
    p = txt(p, "fmt "); p = u32(p, 16);
    p = u16(p, 1); p = u16(p, 1); p = u32(p, fs); p = u32(p, fs * 2); p = u16(p, 2); p = u16(p, 16);
    p = txt(p, "data"); p = u32(p, datos);
    return (size_t)(p - buf);
}
