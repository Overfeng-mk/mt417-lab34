#pragma once
#include <stdint.h>
#include <stdbool.h>

// Modos de operacion (maquina de estados de la interfaz, P12a)
typedef enum {
    MODO_TONO = 0,      // tono de prueba o silencio (mediciones P7, P8)
    MODO_MONITOR,       // microfono -> filtro -> EQ -> limitador -> parlante
    MODO_GRABAR,        // microfono -> microSD (WAV PCM o IMA ADPCM), P10a
    MODO_REPRODUCIR,    // microSD (MP3, WAV, ADPCM) -> filtro -> EQ -> parlante, P11
    MODO_RAM,           // 5 s en RAM: grabar -> ecualizar -> reproducir, P10e
    MODO_WAVELET,       // monitor a 16 kHz con umbralado wavelet, P13
    MODO_CANTIDAD
} modo_t;

typedef enum { UMBRAL_NO = 0, UMBRAL_SUAVE, UMBRAL_DURO } umbral_t;
typedef enum { RAM_VACIO = 0, RAM_GRABANDO, RAM_REPRODUCIENDO } ram_estado_t;

extern const char *const MODO_NOMBRES[MODO_CANTIDAD];
extern const char *const UMBRAL_NOMBRES[3];

// Estado compartido entre tareas. La interfaz (comandos y pulsadores) escribe pedidos; la tarea DSP los atiende
// al inicio de un bloque y actualiza el estado en uso.
typedef struct {
    volatile modo_t modo;           // modo en uso (lo cambia solo la tarea DSP)
    volatile modo_t modo_pedido;    // modo que pide la interfaz
    volatile float tono_hz;         // 0: sin tono
    volatile float tono_amp;        // amplitud lineal del tono
    volatile int canal_mic;         // 0 izquierdo, 1 derecho
    // Captura del microfono en memoria (se reserva al pedirla y se libera al enviarla)
    int16_t *cap_buf;
    volatile uint32_t cap_len;      // muestras pedidas
    volatile uint32_t cap_idx;      // muestras ya guardadas
    volatile bool capturando;
    // Medidores
    volatile float nivel_rms;       // RMS del microfono en el ultimo bloque
    volatile float nivel_pico;
    volatile uint32_t bloques_perdidos;
    volatile bool mic_a_dsp;        // false mientras el DSP marca el ritmo con la salida (reproduccion)
    // Procesamiento (P8, P9)
    volatile bool pots_activos;     // true: las ganancias del ecualizador salen de los potenciometros
    volatile uint32_t ciclos_dsp;   // ciclos de CPU del ultimo bloque procesado (filtro + EQ + limitador)
    // Frecuencia de muestreo en uso. La interfaz pide un cambio en fs_pedida; la tarea i2s_rx reconfigura
    // el I2S0 y la tarea dsp el I2S1 y los coeficientes, cada una al terminar un bloque (P7d, P11d).
    // Durante la reproduccion fs_tx sigue al archivo.
    volatile uint32_t fs_pedida;
    volatile uint32_t fs_rx;
    volatile uint32_t fs_tx;
    // Grabacion en la microSD (P10a)
    volatile bool grab_adpcm;       // formato de la siguiente grabacion
    volatile uint32_t grab_limite;  // muestras por grabar (0: hasta 'parar')
    volatile uint32_t grab_muestras;
    // Reproduccion (P11)
    volatile int repr_indice;       // archivo seleccionado en la lista de la microSD
    volatile bool repr_pedido;      // la interfaz abrio un archivo y pide reproducirlo
    volatile bool repr_parar;       // la interfaz pide detener (el DSP hace el desvanecimiento)
    volatile bool repr_activo;      // el DSP esta reproduciendo
    // Grabacion en RAM (P10e)
    volatile ram_estado_t ram;
    volatile bool ram_pedido;       // grabar de nuevo
    volatile bool ram_parar;        // detener la reproduccion en bucle y liberar la memoria
    volatile uint32_t ram_segundos;
    // Wavelet (P13): etapa que se puede activar en cualquier modo; en MODO_WAVELET siempre esta activa
    volatile bool wavelet_on;
    volatile umbral_t umbral;
    volatile bool energias_on;      // imprime la energia por nivel cada 0.5 s
    volatile float energias_db[6];  // a5, d5, d4, d3, d2, d1
    volatile uint32_t ciclos_wavelet;     // ultima trama: DWT + umbral + IDWT
    volatile uint32_t ciclos_wavelet_max;
    // Medicion de latencia microfono -> parlante (P12b)
    volatile bool eco_pedido;
    // Prueba de resistencia (P12d)
    volatile bool resistencia;
} estado_t;

extern estado_t g_estado;
