#pragma once
// Tarea DSP (nucleo 1): atiende los pedidos de modo, marca el ritmo con el microfono o con la salida y pasa
// toda senal por la misma cadena: [wavelet] -> filtro -> EQ -> limitador -> rampa -> I2S1.
#include "freertos/FreeRTOS.h"
#include "freertos/queue.h"
#include "config.h"
#include "dsp_cadena.h"

typedef struct {
    float x[TAM_BLOQUE];
} bloque_t;

extern QueueHandle_t g_q_entrada;   // microfono -> DSP (8 bloques)
extern dsp_cadena_t g_dsp;

void tarea_dsp_iniciar(void);       // crea la cola y la etapa wavelet; llamar antes de crear las tareas
void tarea_dsp(void *p);
void tarea_dsp_imprimir_repr(void); // estadisticas de la reproduccion en curso o de la ultima (P11c)
void tarea_dsp_imprimir_ram(void);  // memoria de la grabacion en RAM (P10e)
