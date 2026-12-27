/*
 * Copyright (c) 2026 Wujian100 Open Zephyr port contributors
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#define DT_DRV_COMPAT xuantie_coret

#include <zephyr/device.h>
#include <zephyr/drivers/timer/system_timer.h>
#include <zephyr/irq.h>
#include <zephyr/kernel.h>
#include <zephyr/sys/sys_io.h>
#include <zephyr/sys/util.h>

#define CORET_CTRL_OFFSET     0x00UL
#define CORET_LOAD_OFFSET     0x04UL
#define CORET_VAL_OFFSET      0x08UL

#define CORET_CTRL_ENABLE     BIT(0)
#define CORET_CTRL_TICKINT    BIT(1)
#define CORET_CTRL_CLKSOURCE  BIT(2)

#define CORET_LOAD_MASK       GENMASK(23, 0)
#define CORET_CYCLES_PER_TICK (CONFIG_SYS_CLOCK_HW_CYCLES_PER_SEC / CONFIG_SYS_CLOCK_TICKS_PER_SEC)

BUILD_ASSERT(CORET_CYCLES_PER_TICK <= (CORET_LOAD_MASK + 1U),
	     "CORET tick period does not fit in 24 bits");
BUILD_ASSERT(CORET_CYCLES_PER_TICK >= 2U,
	     "CORET tick period too short");

#define CORET_REG(offset) (DT_INST_REG_ADDR(0) + (offset))

static volatile uint32_t coret_cycles;

static void coret_isr(const void *arg)
{
	ARG_UNUSED(arg);

	/* Reading CTRL clears COUNTFLAG, which deasserts the level IRQ. */
	(void)sys_read32(CORET_REG(CORET_CTRL_OFFSET));

	coret_cycles += CORET_CYCLES_PER_TICK;
	sys_clock_announce(1);
}

uint32_t sys_clock_cycle_get_32(void)
{
	uint32_t key = irq_lock();
	uint32_t base = coret_cycles;
	uint32_t val = sys_read32(CORET_REG(CORET_VAL_OFFSET)) & CORET_LOAD_MASK;

	irq_unlock(key);

	return base + ((CORET_CYCLES_PER_TICK - 1U) - val);
}

uint32_t sys_clock_elapsed(void)
{
	return 0U;
}

static int coret_init(void)
{
	sys_write32(0U, CORET_REG(CORET_CTRL_OFFSET));
	sys_write32(CORET_CYCLES_PER_TICK - 1U, CORET_REG(CORET_LOAD_OFFSET));
	sys_write32(0U, CORET_REG(CORET_VAL_OFFSET));

	IRQ_CONNECT(DT_INST_IRQN(0), 0, coret_isr, NULL, 0);

	sys_write32(CORET_CTRL_ENABLE | CORET_CTRL_TICKINT | CORET_CTRL_CLKSOURCE,
		    CORET_REG(CORET_CTRL_OFFSET));
	irq_enable(DT_INST_IRQN(0));

	return 0;
}

SYS_INIT(coret_init, PRE_KERNEL_2, CONFIG_SYSTEM_CLOCK_INIT_PRIORITY);
