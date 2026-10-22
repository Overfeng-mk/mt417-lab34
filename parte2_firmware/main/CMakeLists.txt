idf_component_register(SRCS "main.c" "audio_io.c" "comandos.c" "dsp_cadena.c" "potenciometros.c"
                            "ima_adpcm.c" "dwt.c" "lector_audio.c" "grabador.c" "sd_io.c"
                            "tarea_dsp.c" "interfaz.c" "wavelet_rt.c" "dac_tono.c" "pantalla.c"
                       INCLUDE_DIRS "."
                       REQUIRES driver esp_timer esp_psram esp_adc fatfs sdmmc libhelix-mp3)
