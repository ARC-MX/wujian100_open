# SPDX-License-Identifier: Apache-2.0

set(SOC_LINKER_SCRIPT ${ZEPHYR_BASE}/include/zephyr/arch/riscv/common/linker.ld CACHE INTERNAL "")

zephyr_include_directories(.)
zephyr_sources(soc.c)

# gp is not initialized by the startup code (CONFIG_RISCV_GP is disabled).
zephyr_compile_options(-msmall-data-limit=0)
