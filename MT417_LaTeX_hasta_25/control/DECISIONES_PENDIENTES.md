# Decisiones pendientes — estado al domingo 25

El contrato original sigue intacto. Se describen implementaciones observadas, sin atribuir acuerdos no recibidos.

| Punto | Situación comprobada | Pendiente |
|---|---|---|
| SEL | Código y CSV usan GPIO16; contrato remite a GPIO0 | Registro de comunicación/acuerdo del grupo y correspondencia con ambos aparatos |
| EQ a 16 kHz | Flag recibido desplaza agudos a 0.4 fs = 6.4 kHz | Documentar excepción al contrato y rotulado del control |
| P7(d) | Script usa tramos a 48 kHz y vuelve a 32 kHz | Captura útil suficiente; preferir 10 s continuos, describir método si se usan tramos |
| Versiones | Manifiesto exige IDF >=5.1 y esp-dsp ^1.4.0; Helix incluido | sdkconfig, lock y log que acrediten versión ensayada |
| ADC | Ajuste cúbico fuera de línea; firmware usa calibración de fábrica | Elegir y validar calibración aplicada, por canal, sin atribuir 19 mV al firmware |
| I2S | Contador conectado a evento de desbordamiento de cola TX | Validar métrica de continuidad antes de certificar reproducción |
| Comparación RD | Distintas convenciones de tasa/duración | Uniformar con archivos y tabla fuente, preservando valores anteriores |
| Montaje | Diseños de placa perforada y gabinete recibidos | Confirmar aparato final y geometría 46×64/65; STL antiguos obsoletos. Inventario y manual preliminares ya escritos; faltan costos, fotos y validación |

La teoría, formas de filtro, frecuencias y costos ya se incorporaron. Los pendientes anteriores no se mantienen como si esos datos siguieran ausentes. Lista completa: ARCHIVOS_FALTANTES_MT417.md.

La guía de montaje y perfboard difieren en C1 (10/16 V) y ubicación de condensadores de 10 µF. Conciliar con esquema final y fotografías. La revisión editorial no aprueba cambios eléctricos.
