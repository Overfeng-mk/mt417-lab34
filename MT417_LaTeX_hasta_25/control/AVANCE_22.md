> Registro histórico del borrador previo. Estado actual: ACTUALIZACION_HASTA_22.md y PENDIENTES_HASTA_22.md.

# Avance para el jueves 22 — Braulio

Se conserva la guía limpia, el reparto y el contrato. El trabajo desarrolla P4(a,d,f), P5(a,d), P6(b) y P7(a). El cuerpo resume las conclusiones; el Apéndice H y el cuaderno independiente explican fundamentos, símbolos, derivaciones y código.

## Resultados de este avance

| Inciso | Resultado disponible | Límite |
|---|---|---|
| P4(a) | Error absoluto/relativo de la potencia, umbral óptimo inicial, integrales y simulación laplacianas. | El -0.0946 mejora ciertas escalas, no todas. Se conserva la fórmula del laboratorio. |
| P4(d) | Prueba por intercambio/fusión, ejemplo H=1.846439 y L=1.9 bits/símbolo. | No hay tablas ni conteos del códec del grupo. |
| P4(f) | Conservación de bytes y ubicación de cinco unidades lógicas. | Demanda artificial declarada; PE real pendiente. |
| P5(a) | Longitud, acumulador y patrones de 49 tramas para cuatro tasas. | No se implementó aquí el formateador ni CRC. |
| P5(d) | Ejemplo de error Huffman, dependencia por reserva y memoria de síntesis. | No hay audio alterado ni observaciones de escucha. |
| P6(b) | Dos errores de igual SNR=30.0432 dB con NMR máxima -10/+20 dB. | Energías y máscaras ilustrativas; las curvas reales faltan. |
| P7(a) | Datos del INMP441 y cálculos de tasas, relojes y banda. | La banda digital a 32 kHz llega a 13.536 kHz; P7(b–d) no está medido. |

## Verificación

El script Python completó 38 controles: integrales contrastadas con cuadratura independiente, diferencias Monte Carlo con un millón de muestras y semilla 41722, optimalidad del ejemplo de Huffman, presupuesto de relleno, balance de reserva, contraejemplo perceptual y cálculos de reloj. Las figuras son PDF vectoriales.

P4(a) usa Delta=1 y beta=b/Delta. Para beta=0.2 el ECM baja 11.631178%; para beta=2 sube 2.483239%. Comparar escalas y dominio reconstruido es parte esencial de la conclusión. No confundir la cota de probabilidad de cola con una cota demostrada del error de integración.

La versión MATLAB se proporciona, pero no se ejecutó en este entorno. Las 57 verificaciones del miércoles se conservan como evidencia histórica; no se presentan como una nueva ejecución del jueves. Los archivos del contrato y código de verificación del miércoles se mantienen íntegros.

## Qué hacer con Braulio

1. Leer el cuaderno del jueves antes del informe.
2. Resolver a mano el primer umbral, una fusión de Huffman, la tercera fila de la reserva y el relleno de 128 kbit/s.
3. Ejecutar MATLAB en el entorno del curso y contrastar las conclusiones, no la identidad de muestras entre generadores distintos.
4. Revisar la versión compacta y preparar preguntas concretas para los resultados de Manuel/Erick.
5. Incorporar los datos reales cuando lleguen; sostener cada conclusión experimental con su archivo y condiciones.

No se ha accedido a Prism ni al repositorio. El ZIP contiene el proyecto compilable para importarlo; no se enviaron mensajes a compañeros.
