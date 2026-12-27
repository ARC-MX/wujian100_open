Wujian100 Open EVB
#################

The Wujian100 Open EVB is the simulation/FPGA platform for the open-source
wujian100 SoC built around the Xuantie E902 RV32EMC core.

It provides 64 KB of instruction SRAM (ISRAM) at ``0x00000000``, 192 KB of
data SRAM (DSRAM) at ``0x20000000``, the E902 core-local timer (CORET), the
CLIC interrupt controller and three USI blocks. USI0 is used as the console
UART.
