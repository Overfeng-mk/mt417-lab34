#pragma once
#include <stdint.h>
#include <stdbool.h>

// Estado compartido entre tareas (lo modifica la tarea de interfaz)
typedef struct {
    volatile bool monitor;          // true: microfono -> parlante
    volatile float tono_hz;         // 0: sin tono
    volatile float tono_amp;        // amplitud lineal del tono
    volatile int canal_mic;         // 0 izquierdo, 1 derecho
    // Captura del microfono en memoria
    int16_t *cap_buf;
    volatile uint32_t cap_max;      // capacidad en muestras
    volatile uint32_t cap_len;      // muestras pedidas
    volatile uint32_t cap_idx;      // muestras ya guardadas
    volatile bool capturando;
    // Medidores
    volatile float nivel_rms;       // RMS del microfono en el ultimo bloque
    volatile float nivel_pico;
    volatile uint32_t bloques_perdidos;
    // Procesamiento (P8, P9)
    volatile bool pots_activos;     // true: las ganancias del ecualizador salen de los potenciometros
    volatile uint32_t ciclos_dsp;   // ciclos de CPU del ultimo bloque procesado (filtro + EQ + limitador)
    // Frecuencia de muestreo en uso. La interfaz pide un cambio en fs_pedida; la tarea i2s_rx reconfigura
    // el I2S0 y la tarea dsp el I2S1 y los coeficientes, cada una al terminar un bloque (P7d, P11d)
    volatile uint32_t fs_pedida;
    volatile uint32_t fs_rx;
    volatile uint32_t fs_tx;
} estado_t;

extern estado_t g_estado;
