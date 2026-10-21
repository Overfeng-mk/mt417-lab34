#pragma once
// Grabador de WAV PCM de 16 bits o WAV IMA ADPCM (P10a, P10c). No depende de ESP-IDF (usa FILE*).
// - La cabecera se escribe al inicio con tamanos provisionales y se reescribe al cerrar (fseek al inicio).
// - Cabecera y datos pasan por un mismo buffer que se escribe en trozos de GRAB_TROZO bytes (multiplo de 512),
//   asi cada fwrite cae alineado con los sectores de la microSD.
// - Se mide la latencia de cada fwrite con un reloj externo (en el ESP32, esp_timer_get_time).
#include <stdint.h>
#include <stdio.h>
#include <stdbool.h>
#include "ima_adpcm.h"

#define GRAB_TROZO   4096           // 8 sectores de 512 bytes

typedef struct {
    FILE *f;
    bool adpcm;
    uint32_t fs;
    uint32_t muestras;              // muestras escritas (las reales, sin el relleno del ultimo bloque ADPCM)
    uint32_t bytes_datos;           // bytes del bloque 'data'
    uint8_t buf[GRAB_TROZO];
    int n;                          // bytes en buf
    ima_estado_t ima;
    int16_t pend[IMA_MUESTRAS_BLOQUE];
    int npend;
    // Latencia de escritura (P10a)
    uint64_t (*reloj_us)(void);
    uint32_t escrituras;
    uint32_t lat_max_us;
    uint64_t lat_suma_us;
    uint32_t hist[8];               // < 1, 2, 5, 10, 20, 50, 100 ms y mas
    bool error;
} grabador_t;

int grab_abrir(grabador_t *g, FILE *f, uint32_t fs, bool adpcm, uint64_t (*reloj_us)(void));
int grab_escribir(grabador_t *g, const int16_t *x, int n);
// Cierra el archivo (fclose incluido). Devuelve 0 si todo se escribio bien.
int grab_cerrar(grabador_t *g);
extern const uint16_t GRAB_HIST_MS[7];
