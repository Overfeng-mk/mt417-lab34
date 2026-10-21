#pragma once
// Pines (tabla 1 de la guia) y parametros generales del sistema

// INMP441 en I2S0 (recepcion). L/R del microfono a GND -> canal izquierdo
#define PIN_MIC_SCK   32
#define PIN_MIC_WS    33
#define PIN_MIC_SD    35

// MAX98357A en I2S1 (transmision)
#define PIN_AMP_BCLK  27
#define PIN_AMP_LRC   26
#define PIN_AMP_DIN   13

// microSD por SPI (se usa desde el Problema 10)
#define PIN_SD_SCK    18
#define PIN_SD_MISO   19
#define PIN_SD_MOSI   23
#define PIN_SD_CS     5

// Potenciometros en ADC1 (Problema 9)
#define PIN_POT_GRAVES   34
#define PIN_POT_MEDIOS   36
#define PIN_POT_AGUDOS   39

// Pulsadores (modo, accion, seleccion)
#define PIN_BTN_MODO     4
#define PIN_BTN_ACCION   14
#define PIN_BTN_SEL      0

// Audio
#define FS_GRABACION     32000      // Hz, decision del contrato del grupo
#define TAM_BLOQUE       256        // muestras por bloque de procesamiento
#define FC_DC_HZ         20.0f      // corte del paso-alto que quita la componente continua
#define CAPTURA_MAX_S    15         // segundos maximos de captura en PSRAM (sin PSRAM: lo que quepa en RAM interna)

// microSD (P10, P11)
#define SD_FREQ_KHZ        20000    // reloj SPI; bajar a 10000 si hay errores con cables largos
#define SD_BUF_GRAB_BYTES  32768    // memoria circular de grabacion: 512 ms a 32 kHz; dimensionar con 'latencia' (P10a)
#define SD_BUF_REPR_BYTES  16384    // memoria circular de reproduccion: 1 s de MP3 a 128 kbit/s, 186 ms de WAV a 44.1 kHz
