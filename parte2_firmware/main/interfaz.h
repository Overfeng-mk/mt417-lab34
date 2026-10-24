#pragma once
// Interfaz de usuario (P12a): acciones comunes a los comandos del puerto serie y a los pulsadores,
// tarea de pulsadores, medicion de carga por tarea (P12c) y prueba de resistencia (P12d).
//
// Pulsadores (activos en bajo, con pull-up):     toque corto                     sostenido (> 0.7 s)
//   MODO   (GPIO4)   siguiente modo                                              EQ si/no
//   ACCION (GPIO14)  accion del modo (ver ui_accion)                             filtro elegido si/no
//   SEL    (GPIO16)  Reproducir: siguiente archivo; Grabar: WAV <-> ADPCM;       potenciometros si/no
//                    otros modos: siguiente filtro
// SEL estaba en GPIO0 (BOOT), pero el DevKit V1 de 30 pines no lo saca: paso al GPIO16 (ver DECISIONES 13).
#include <stdbool.h>
#include <stdint.h>
#include "estado.h"

void ui_modo(modo_t m);                       // pide el modo y espera a que la tarea DSP lo tome
bool ui_grabar(bool adpcm, float segundos);   // segundos = 0: hasta ui_parar
bool ui_reproducir(int indice);
void ui_siguiente(void);
void ui_ram(uint32_t segundos);
void ui_parar(void);
void ui_accion(void);
void ui_seleccion(void);
void ui_alternar_eq(void);
void ui_alternar_filtro(void);
void ui_imprimir_estado(void);

void pulsadores_tarea(void *p);
void ui_carga(int segundos);                  // CPU por tarea y por nucleo, pila libre y memoria (P12c)
void ui_resistencia(int minutos);             // alterna modos durante 'minutos' e informa fallos (P12d)
uint32_t ui_reinicios(void);                  // reinicios contados desde el ultimo encendido
