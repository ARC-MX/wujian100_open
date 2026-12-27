# SPDX-License-Identifier: Apache-2.0

zephyr_library()

zephyr_library_sources_ifdef(CONFIG_XUANTIE_CORET_TIMER
  drivers/timer/xuantie_coret_timer.c
)
zephyr_library_sources_ifdef(CONFIG_UART_WUJIAN_USI
  drivers/serial/uart_wujian_usi.c
)
