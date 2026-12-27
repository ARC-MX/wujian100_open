# Makefile for wujian100_open FPGA build (Vivado 2024.1, pure Vivado flow)
#
#   make bit     : RTL synthesis + P&R + bitstream
#   make clean   : remove build outputs

VIVADO ?= vivado
TCL    ?= wujian100_open_2024_1.tcl
PRJ    := wujian100_open_2024_1

bit:
	$(VIVADO) -mode batch -nojournal -log vivado_build.log -source $(TCL)

clean:
	rm -rf $(PRJ) .Xil vivado_build.log vivado.log vivado.jou \
	       wujian100_open.bit \
	       wujian100_open_utilization.rpt wujian100_open_timing.rpt

.PHONY: bit clean
