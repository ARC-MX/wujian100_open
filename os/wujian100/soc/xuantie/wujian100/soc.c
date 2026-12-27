/*
 * Copyright (c) 2026 Wujian100 Open Zephyr port contributors
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#include <stdint.h>

#include <zephyr/irq.h>
#include <zephyr/sys/sys_io.h>
#include <zephyr/sys/util.h>
#include <zephyr/drivers/interrupt_controller/riscv_clic.h>

/*
 * E902 Core-Local Interrupt Controller (CLIC) memory map.
 *
 * The CLIC registers are byte-addressable and located at 0xE000E100.
 * Each interrupt source has one byte in each of the INTIP, INTIE and
 * INTCFG regions. On this SoC, core_top.v ties ip_cpu_int_cfg to zero,
 * so every interrupt is level triggered and pending state directly
 * follows the peripheral interrupt line.
 */
#define CLIC_BASE_ADDR      0xE000E100UL
#define CLIC_INTIP_BASE     (CLIC_BASE_ADDR + 0x000UL)
#define CLIC_INTIE_BASE     (CLIC_BASE_ADDR + 0x400UL)
#define CLIC_INTCFG_BASE    (CLIC_BASE_ADDR + 0x800UL)
#define CLIC_CLICCFG_ADDR   (CLIC_BASE_ADDR + 0xB00UL)

/* CLICINTCFG[irq] holds the 3-bit priority in bits [7:5]. */
#define CLIC_PRIO_MASK      0x7U
#define CLIC_PRIO_SHIFT     5U

/*
 * CLICCFG: nvbits = 0, nlbits = 2 (bits [4:1]), nmbits = 0.
 * This matches the SDK SystemInit() value.
 */
#define CLIC_CFG_NLBITS_2   0x4U

void riscv_clic_irq_enable(uint32_t irq)
{
	sys_write8(0x1U, CLIC_INTIE_BASE + irq);
}

void riscv_clic_irq_disable(uint32_t irq)
{
	sys_write8(0x0U, CLIC_INTIE_BASE + irq);
}

int riscv_clic_irq_is_enabled(uint32_t irq)
{
	return (sys_read8(CLIC_INTIE_BASE + irq) & 0x1U) != 0U;
}

void riscv_clic_irq_priority_set(uint32_t irq, uint32_t prio, uint32_t flags)
{
	uint8_t cfg;

	ARG_UNUSED(flags);

	cfg = (uint8_t)((prio & CLIC_PRIO_MASK) << CLIC_PRIO_SHIFT);
	sys_write8(cfg, CLIC_INTCFG_BASE + irq);
}

void soc_interrupt_init(void)
{
	(void)arch_irq_lock();

	sys_write8(CLIC_CFG_NLBITS_2, CLIC_CLICCFG_ADDR);

	for (uint32_t irq = 0U; irq < CONFIG_NUM_IRQS; irq++) {
		sys_write8(0x0U, CLIC_INTIE_BASE + irq);
		sys_write8(0x0U, CLIC_INTCFG_BASE + irq);
	}

	/*
	 * INTIP is not cleared here: on E902 it reflects the level of the
	 * peripheral interrupt source and software writes to INTIP have no
	 * effect in level mode.
	 */
}

/*
 * E902 CLIC interrupts are level triggered; the peripheral ISR clears the
 * source and the CLIC pending bit follows automatically. Return the IRQ
 * number so _isr_wrapper can index _sw_isr_table.
 */
unsigned long __soc_handle_irq(unsigned long cause)
{
	return cause;
}
