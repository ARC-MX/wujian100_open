/*
 * Copyright (c) 2026 Wujian100 Open Zephyr port contributors
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#include <stdio.h>

#include <zephyr/kernel.h>

/*
 * Wujian100 RTL testbench convention (tb/busmnt.v): two writes of 0x2002
 * to 0x20007c50 mark the test as passed and stop simulation. Writing the
 * same address simply writes into DSRAM on the FPGA.
 */
#define SIM_END_ADDR 0x20007c50UL
#define SIM_PASS     0x2002UL

int main(void)
{
	volatile uint32_t *sim_end = (volatile uint32_t *)SIM_END_ADDR;

	printf("Hello World! %s\n", CONFIG_BOARD_TARGET);

	k_msleep(20);

	printf("Wujian100 Open Zephyr tick ok\n");

	*sim_end = SIM_PASS;
	*sim_end = SIM_PASS;

	return 0;
}
