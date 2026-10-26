#pragma once
// Potenciometros de graves, medios y agudos en ADC1 (P9e)
#include <stdbool.h>

void pots_init(void);
// Lectura promediada de un canal (0 graves, 1 medios, 2 agudos): valor crudo y tension calibrada en mV
void pots_leer(int canal, int *crudo, int *mv);
// Tarea que lee los tres potenciometros cada 20 ms y actualiza el ecualizador
void pots_tarea(void *p);
