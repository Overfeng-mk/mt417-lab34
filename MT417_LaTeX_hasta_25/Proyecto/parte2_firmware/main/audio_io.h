#pragma once
#include <stdint.h>
#include <stddef.h>

// Inicializa I2S0 (microfono, receptor maestro) e I2S1 (amplificador, transmisor maestro)
void audio_io_init(uint32_t fs);

// Cambian la frecuencia de muestreo de cada canal. Llamar solo desde la tarea que usa ese canal.
void audio_rx_fijar_fs(uint32_t fs);
void audio_tx_fijar_fs(uint32_t fs);

// Lee TAM_BLOQUE muestras del microfono como float en [-1, 1), sin componente continua.
// canal: 0 izquierdo, 1 derecho (depende de como este conectado L/R)
void audio_leer_bloque(float *x, int canal);

// Envia n muestras float en [-1, 1) al amplificador (se duplican en ambos canales). n puede ser > TAM_BLOQUE
void audio_escribir_bloque(const float *y, size_t n);
// Veces que el DMA de salida se quedo sin datos desde el arranque
uint32_t audio_subdesbordes(void);
