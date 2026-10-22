#pragma once
// Pantalla OLED de 0.96" (128 x 64, SSD1306 o SH1106 por I2C): indicacion de estado (P12a).
// Una tarea del nucleo 0 redibuja cada 200 ms: modo, fs, ecualizador, filtro y una linea propia de cada modo
// (nivel del microfono, archivo, tiempo de grabacion, energia por nivel de la DWT).
#include <stdbool.h>

bool pantalla_iniciar(void);      // false si no responde en el bus I2C (el sistema sigue sin pantalla)
void pantalla_tarea(void *p);
