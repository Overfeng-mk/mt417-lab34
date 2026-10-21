#pragma once
// IMA ADPCM (P10c), sin bibliotecas. Bloques de Microsoft: nBlockAlign = 256 bytes, mono,
// cabecera de 4 bytes (muestra inicial int16, indice del paso, 0) y 504 codigos de 4 bits.
#include <stdint.h>
#include <stddef.h>

#define IMA_BLOQUE_BYTES     256
#define IMA_MUESTRAS_BLOQUE  505     // 1 en la cabecera + 2 * (256 - 4)
#define WAV_IMA_CABECERA     60      // RIFF + fmt (20) + fact + data
#define WAV_PCM_CABECERA     44

typedef struct {
    int16_t pred;     // ultima muestra reconstruida
    uint8_t indice;   // indice del paso, 0..88
} ima_estado_t;

// Codifica n <= 505 muestras en un bloque de 256 bytes (si n < 505 se completa con ceros)
void ima_codificar_bloque(ima_estado_t *st, const int16_t *x, int n, uint8_t *bloque);
// Decodifica un bloque completo: escribe 505 muestras en y
void ima_decodificar_bloque(const uint8_t *bloque, int16_t *y);
// Igual, para cualquier nBlockAlign (archivos de otros programas): devuelve 1 + 2 (bytes - 4) muestras
int ima_decodificar_bloque_n(const uint8_t *bloque, int bytes, int16_t *y);

// Cabeceras WAV. Al cerrar el archivo se vuelven a escribir con los tamanos finales (P10a).
size_t wav_ima_cabecera(uint8_t *buf, uint32_t fs, uint32_t muestras, uint32_t bytes_datos);
size_t wav_pcm_cabecera(uint8_t *buf, uint32_t fs, uint32_t muestras);
