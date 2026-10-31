#pragma once
// Potenciometros de graves, medios y agudos en ADC1 (P9e)
#include <stdbool.h>

void pots_init(void);
// Lectura promediada de un canal (0 graves, 1 medios, 2 agudos): valor crudo y tension en mV con la
// calibracion de fabrica (eFuse), la que gano en la validacion de P9e
void pots_leer(int canal, int *crudo, int *mv);
// Tension en mV de un valor crudo con la calibracion de fabrica
int pots_mv_fabrica(int crudo);
// Tension en mV con el polinomio de grado 3 probado en P9e (solo para comparar con el comando "adc")
int pots_mv_polinomio(int crudo);
// Tarea que lee los tres potenciometros cada 20 ms y actualiza el ecualizador
void pots_tarea(void *p);
