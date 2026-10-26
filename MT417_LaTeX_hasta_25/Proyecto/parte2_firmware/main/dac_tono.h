#pragma once
// Tono por el DAC interno de 8 bits del ESP32 en GPIO25 (P11e, solo para comparar con el MAX98357A).
// Se usa el generador de coseno del DAC: no ocupa el I2S0 (que usa el microfono) ni CPU.
// Su frecuencia avanza en pasos de unos 130 Hz (reloj RTC de 8 MHz / 65536), por eso se informa la real.
#include <stdint.h>
#include <stdbool.h>

// hz = 0 apaga el DAC. Devuelve false si el driver no acepta la configuracion.
bool dac_tono(uint32_t hz);
