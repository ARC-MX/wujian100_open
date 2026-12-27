/*
 * UART console monitor for the wujian100_open testbench.
 *
 * Decodes the 8N1 UART stream on PAD_USI0_SD0 (USI0 in UART mode) and echoes
 * decoded characters to the simulator stdout. The testbench does not connect
 * a serial terminal, so this module makes the Zephyr console visible.
 *
 * At 20 MHz with CLK_DIV0 = 10 the UART bit period is
 *   16 * (10 + 1) = 176 clock cycles = 176 * 50 ns = 8800 ns.
 */

`timescale 1ns/100ps

module uart_monitor;

parameter integer BIT_TIME_NS = 8800;

wire uart_tx = wujian100_open_tb.PAD_USI0_SD0;

reg [7:0] rx_data;
integer i;

initial begin
	wait (wujian100_open_tb.PI_SOC_RST_B === 1'b1);
	forever begin
		@(negedge uart_tx);
		#(BIT_TIME_NS / 2);
		if (uart_tx !== 1'b0) begin
			/* Glitch, not a start bit. */
		end else begin
			for (i = 0; i < 8; i = i + 1) begin
				#(BIT_TIME_NS);
				rx_data[i] = uart_tx;
			end
			#(BIT_TIME_NS);
			if (uart_tx === 1'b1) begin
				$write("%c", rx_data);
				$fflush();
			end
		end
	end
end

endmodule
