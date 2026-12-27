# Zephyr port for Wujian100 Open

本目录包含 Wujian100 Open SoC 的 out-of-tree Zephyr 移植（Zephyr v4.5.1），
目标 CPU 为 XuanTie E902 (RV32EMC, ilp32e)，运行频率 20 MHz。

## 目录结构

```
os/
├── build.sh                 # 一键构建 / 转 test.pat / VCS 仿真
├── scripts/elf2pat.py       # 将 Zephyr ELF32 转成 tb/tb.v 需要的 test.pat
├── sim/uart_monitor.v       # 独立 monitor：解码 PAD_USI0_SD0 上的 UART 输出
├── wujian100/               # Zephyr module（out-of-tree）
│   ├── zephyr/module.yml
│   ├── Kconfig
│   ├── CMakeLists.txt
│   ├── soc/xuantie/wujian100/
│   │   ├── soc.yml
│   │   ├── Kconfig / Kconfig.soc / Kconfig.defconfig
│   │   ├── CMakeLists.txt
│   │   ├── soc.c            # E902 CLIC 操作
│   │   └── wujian100_open/
│   ├── boards/xuantie/wujian100_open_evb/
│   │   ├── board.yml
│   │   ├── wujian100_open_evb.dts
│   │   ├── wujian100_open_evb_defconfig
│   │   ├── wujian100_open_evb.yaml
│   │   └── ...
│   ├── dts/bindings/        # xuantie,e902 / xuantie,clic / xuantie,coret / usi uart
│   ├── drivers/timer/xuantie_coret_timer.c
│   ├── drivers/serial/uart_wujian_usi.c
│   └── apps/hello_world/
└── zephyr/                  # Zephyr v4.5.1 源码（本地克隆，不提交）
```

## 硬件参数

| 项目 | 取值 |
| --- | --- |
| CPU | XuanTie E902，RV32EMC (`-march=rv32emc_zicsr_zifencei -mabi=ilp32e`) |
| 主频 | 20 MHz |
| ISRAM (XIP flash) | `0x00000000`，64 KiB |
| DSRAM (RAM) | `0x20000000`，192 KiB |
| 系统定时器 | E902 CORET @ `0xE000E010`，IRQ 7，24-bit 递减计数 |
| 中断控制器 | E902 CLIC @ `0xE000E100`，48 个中断源，全电平触发 |
| 串口控制台 | USI0 UART @ `0x50028000`，IRQ 28，115200 8N1 |
| 仿真结束约定 | 向 `0x20007c50` 连续写两次 `0x2002` → Test Pass |

## 已实现内容

- SoC/Board 均按 Zephyr Hardware Model v2 组织，板级设备树定义内存、
  `xuantie,e902` CPU、`xuantie,clic` 中断控制器、`xuantie,coret` 定时器和
  `xuantie,wujian-usi-uart` 串口。
- **时钟/定时器**：`CONFIG_XUANTIE_CORET_TIMER` 使用 CORET 产生 100 Hz
  tick（每 tick 200000 周期），并通过 CLIC IRQ 7 触发；实现
  `sys_clock_cycle_get_32()`、`sys_clock_elapsed()`、`sys_clock_announce()`。
- **串口**：USI0 工作在 UART 模式，实现 polled `poll_in/poll_out`，
  分频系数沿用 SDK 的 `freq / (16 * (divisor + 1))` 计算方式（20 MHz /
  115200 → `CLK_DIV0 = 10`）。
- **CLIC**：因 E902 的 mcause 在 CLIC 模式下包含 `mpil`，`RISCV_MCAUSE_EXCEPTION_MASK`
  配置为 `0x3FF`；所有中断经由 `_irq_vector_table`（256 字节对齐，表项指向
  `_isr_wrapper`）分发。`soc.c` 实现 `riscv_clic_irq_*`，并初始化
  `CLICCFG = 0x4`（`nlbits=2`，与 SDK 一致）。
- **XIP 链接**：通用 RISC-V linker script 将 ISRAM 作为 ROM、DSRAM 作为
  RAM；`.data` 的 LMA 位于 ISRAM，由启动代码拷贝到 DSRAM。
- 关闭 `CONFIG_RISCV_PMP`，不启用 `CONFIG_RISCV_GP`，并加
  `-msmall-data-limit=0` 避免 gp-relative 重定位。

## 依赖

- Zephyr v4.5.1：`os/zephyr`
- Python venv：`os/.venv`
  （`python3 -m venv os/.venv && os/.venv/bin/pip install -r os/zephyr/scripts/requirements-base.txt`）
- Zephyr SDK RISC-V 工具链（GCC 14.3.0）：
  默认 `ZEPHYR_SDK_DIR=/data/mxwang/Project/FPGA/C-SKY/zephyr-sdk-1.0.1`，
  使用其中的 `riscv64-zephyr-elf/bin/riscv64-zephyr-elf-` 前缀，通过
  `ZEPHYR_TOOLCHAIN_VARIANT=cross-compile` 被 CMake 发现。
- VCS：`vcs` 在 PATH 中（当前实验环境需要先运行 `lmg_synopsys` 启动本地
  license daemon，并保证 `VCS_ARCH_OVERRIDE` / `VCS_CC` 未被设置为不可用路径；
  `build.sh` 已在调用 VCS 时自动 unset 这两个变量）。

## 构建与仿真

```bash
# 构建 + 生成 test.pat + VCS 仿真（一步完成）
./os/build.sh

# 或分步执行
./os/build.sh build       # CMake configure + ninja
./os/build.sh pat         # ELF -> os/build/sim/test.pat
./os/build.sh sim         # VCS 编译 tb 并运行
./os/build.sh clean       # 删除 os/build
```

可通过环境变量覆盖默认路径：`ZEPHYR_DIR`、`APP_DIR`、`BUILD_DIR`、`SIM_DIR`、
`ZEPHYR_SDK_DIR`、`CROSS_COMPILE`、`BOARD`、`VCS`。

预期仿真输出（节选）：

```
*** Booting Zephyr OS build v4.5.1 ***
Hello World! wujian100_open_evb/wujian100_open
Wujian100 Open Zephyr tick ok
***************************************
*              Test Pass              *
***************************************
```

## elf2pat 说明

`tb/tb.v` 通过 `$readmemh("test.pat", temp_mem)` 加载 64 KiB ISRAM，
只认 `@<word_index> <32-bit word>` 格式，且 word 按目标地址从低到高依次放在
`[31:24]..[7:0]`。`os/scripts/elf2pat.py` 直接解析 ELF32 program headers，
按 `p_paddr`（XIP LMA）把所有落在 ISRAM 内的 `PT_LOAD` 段填入 64 KiB 镜像，
其余空间补 0，然后输出 16384 个 word，与原有 `tools/Srec2vmem.py` 的字节序
保持一致。

## 已知限制

- 仅移植了 CORET 系统定时器与 USI0 polled 控制台；尚无 UART 中断/RX、
  GPIO、PWM、DMA、WDT、RTC 等驱动。
- 未提供 `west flash`/`west debug` runner，仿真验证走 `tb/tb.v` + VCS。
- `os/zephyr`、`os/.venv`、`os/build` 为本地依赖/构建产物，已加入根目录
  `.gitignore`。
