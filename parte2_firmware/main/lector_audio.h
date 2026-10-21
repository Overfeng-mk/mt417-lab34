#pragma once
// Lector de archivos de audio para el reproductor (P11): WAV PCM de 16 bits, WAV IMA ADPCM y MP3 (Helix).
// No depende de ESP-IDF: los bytes llegan por una funcion de lectura (en el ESP32, desde la memoria
// circular que llena la tarea de la microSD; en la PC, desde un FILE*), asi se puede probar en la PC.
// La salida siempre es mono: los archivos estereo se mezclan (L + R) / 2 antes del procesamiento (P11b).
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>
#include "mp3dec.h"

#define LECTOR_MAX_MUESTRAS  1152          // una trama MPEG-1 Layer III
#define LECTOR_ENTRADA       4096          // bytes del buffer de entrada del MP3

// Devuelve los bytes leidos (0 = fin del archivo). Puede devolver menos de n.
typedef size_t (*lector_fuente_t)(void *ctx, uint8_t *buf, size_t n);

typedef enum { FMT_DESCONOCIDO = 0, FMT_WAV_PCM, FMT_WAV_IMA, FMT_MP3 } lector_formato_t;

typedef struct {
    lector_fuente_t leer;
    void *ctx;
    lector_formato_t formato;
    uint32_t fs;
    int canales;
    // WAV
    uint32_t datos_restantes;       // bytes que faltan del bloque 'data'
    uint32_t muestras_restantes;    // ADPCM: muestras reales segun 'fact'
    int bloque_bytes;               // ADPCM: nBlockAlign
    int pend_i, pend_n;             // ADPCM: muestras del bloque actual que faltan entregar
    // MP3
    HMP3Decoder mp3;
    uint8_t ent[LECTOR_ENTRADA];
    int ent_n;                      // bytes validos desde ent_p
    uint8_t *ent_p;
    bool fuente_agotada;
    int16_t pcm[LECTOR_MAX_MUESTRAS * 2];
    uint32_t bitrate;               // del ultimo marco, bit/s
    // Estadisticas
    uint32_t tramas;
    uint32_t errores;
} lector_t;

// Lee la cabecera y deja listo el decodificador. Devuelve 0 si reconoce el formato.
int lector_abrir(lector_t *l, lector_fuente_t leer, void *ctx);
// Decodifica la siguiente porcion: hasta LECTOR_MAX_MUESTRAS muestras mono. 0 = fin.
int lector_leer(lector_t *l, int16_t *mono, int max);
void lector_cerrar(lector_t *l);
const char *lector_nombre_formato(lector_formato_t f);
