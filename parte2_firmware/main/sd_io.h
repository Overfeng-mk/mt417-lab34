#pragma once
// microSD por SPI y tarea de E/S del nucleo 0 (task_sd_io del Codigo 2 de la guia).
// Grabacion (P10a): la tarea DSP deja muestras int16 en una memoria circular y esta tarea las escribe
// en la tarjeta en trozos de 4096 bytes (WAV PCM o WAV IMA ADPCM), midiendo la latencia de cada escritura.
// Reproduccion (P11): esta tarea lee el archivo en trozos de 4096 bytes y los deja en otra memoria
// circular; la tarea DSP los toma con sd_fuente_leer() y los decodifica (lector_audio).
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>

#define SD_RAIZ          "/sdcard"
#define SD_MAX_ARCHIVOS  32

bool sd_iniciar(void);                  // monta la tarjeta y crea las memorias circulares
bool sd_montada(void);
int sd_listar(void);                    // actualiza la lista de .wav y .mp3; devuelve cuantos hay
const char *sd_archivo(int i);          // nombre del archivo i de la lista (o NULL)
int sd_borrar(int i, bool grabaciones); // borra el archivo i, o todas las grabaciones G###/A###; -1 si ocupada

// Grabacion
bool sd_grabar_iniciar(bool adpcm, uint32_t fs, char *nombre, size_t tam_nombre);
void sd_grabar_parar(void);
bool sd_grabando(void);
// Lo llama la tarea DSP en cada bloque; no bloquea. Si la memoria circular esta llena, cuenta el bloque perdido.
void sd_grabar_empujar(const float *x, int n);

// Reproduccion
bool sd_reproducir_iniciar(const char *nombre);
void sd_reproducir_parar(void);
bool sd_reproduciendo(void);
size_t sd_fuente_leer(void *ctx, uint8_t *buf, size_t n);   // fuente para lector_abrir()

void sd_tarea(void *p);
void sd_imprimir_estadisticas(void);
const char *sd_nombre_grabacion(void);   // archivo de la grabacion en curso o de la ultima
