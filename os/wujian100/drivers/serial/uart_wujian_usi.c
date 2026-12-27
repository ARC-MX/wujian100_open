/*
 * Copyright (c) 2026 Wujian100 Open Zephyr port contributors
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#define DT_DRV_COMPAT xuantie_wujian_usi_uart

#include <zephyr/device.h>
#include <zephyr/drivers/uart.h>
#include <zephyr/init.h>
#include <zephyr/kernel.h>
#include <zephyr/sys/sys_io.h>

#define USI_EN_REG        0x00U
#define USI_MODE_SEL_REG  0x04U
#define USI_TX_RX_FIFO    0x08U
#define USI_FIFO_STA_REG  0x0CU
#define USI_CLK_DIV0_REG  0x10U
#define USI_UART_CTRL_REG 0x18U
#define USI_UART_STA_REG  0x1CU
#define USI_INTR_EN_REG   0x50U

#define USI_MODE_UART     0x0U
#define USI_ENABLE_ALL    0xFU

#define USI_FIFO_TX_EMPTY BIT(0)
#define USI_FIFO_RX_EMPTY BIT(2)
#define USI_UART_TX_BUSY  BIT(0)

/* 8 data bits, 1 stop bit, no parity. */
#define USI_UART_CTRL_8N1 0x3U

struct usi_uart_config {
	uintptr_t base;
	uint32_t clock_freq;
	uint32_t baud_rate;
};

static inline uint32_t usi_uart_read(const struct device *dev, uint32_t offset)
{
	const struct usi_uart_config *config = dev->config;

	return sys_read32(config->base + offset);
}

static inline void usi_uart_write(const struct device *dev, uint32_t offset, uint32_t value)
{
	const struct usi_uart_config *config = dev->config;

	sys_write32(value, config->base + offset);
}

static int usi_uart_poll_in(const struct device *dev, unsigned char *p_char)
{
	if ((usi_uart_read(dev, USI_FIFO_STA_REG) & USI_FIFO_RX_EMPTY) != 0U) {
		return -1;
	}

	*p_char = (unsigned char)usi_uart_read(dev, USI_TX_RX_FIFO);

	return 0;
}

static void usi_uart_poll_out(const struct device *dev, unsigned char out_char)
{
	usi_uart_write(dev, USI_TX_RX_FIFO, (uint32_t)out_char);

	while ((usi_uart_read(dev, USI_FIFO_STA_REG) & USI_FIFO_TX_EMPTY) == 0U) {
	}

	while ((usi_uart_read(dev, USI_UART_STA_REG) & USI_UART_TX_BUSY) != 0U) {
	}
}

static DEVICE_API(uart, usi_uart_api) = {
	.poll_in = usi_uart_poll_in,
	.poll_out = usi_uart_poll_out,
	.err_check = NULL,
};

static int usi_uart_init(const struct device *dev)
{
	const struct usi_uart_config *config = dev->config;
	uint32_t divisor;

	/*
	 * Same rounding as the Wujian100 SDK:
	 * baud = freq / (16 * (divisor + 1)).
	 */
	divisor = ((config->clock_freq * 10U) / config->baud_rate) >> 4;
	if ((divisor % 10U) >= 5U) {
		divisor /= 10U;
	} else {
		divisor = (divisor / 10U) - 1U;
	}

	usi_uart_write(dev, USI_EN_REG, 0U);
	usi_uart_write(dev, USI_MODE_SEL_REG, USI_MODE_UART);
	usi_uart_write(dev, USI_INTR_EN_REG, 0U);
	usi_uart_write(dev, USI_CLK_DIV0_REG, divisor);
	usi_uart_write(dev, USI_UART_CTRL_REG, USI_UART_CTRL_8N1);
	usi_uart_write(dev, USI_EN_REG, USI_ENABLE_ALL);

	return 0;
}

#define USI_UART_INIT(inst)                                                         \
	static const struct usi_uart_config usi_uart_config_##inst = {              \
		.base = DT_INST_REG_ADDR(inst),                                     \
		.clock_freq = DT_INST_PROP(inst, clock_frequency),                  \
		.baud_rate = DT_INST_PROP(inst, current_speed),                     \
	};                                                                          \
                                                                                    \
	DEVICE_DT_INST_DEFINE(inst, usi_uart_init, NULL, NULL,                      \
			      &usi_uart_config_##inst, PRE_KERNEL_1,                \
			      CONFIG_SERIAL_INIT_PRIORITY, &usi_uart_api);

DT_INST_FOREACH_STATUS_OKAY(USI_UART_INIT)
