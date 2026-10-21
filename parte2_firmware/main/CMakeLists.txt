idf_component_register(SRCS "main.c" "audio_io.c" "comandos.c" "dsp_cadena.c" "potenciometros.c" "ima_adpcm.c" "dwt.c"
                       INCLUDE_DIRS "."
                       REQUIRES driver esp_timer esp_psram esp_adc)
