#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
#
# Build the Wujian100 Open Zephyr port, convert the ELF to test.pat, and run
# the RTL testbench with VCS.
#
# Usage: ./os/build.sh [all|build|pat|sim|clean]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

ZEPHYR_DIR="${ZEPHYR_DIR:-${SCRIPT_DIR}/zephyr}"
MODULE_DIR="${MODULE_DIR:-${SCRIPT_DIR}/wujian100}"
APP_DIR="${APP_DIR:-${MODULE_DIR}/apps/hello_world}"
BUILD_DIR="${BUILD_DIR:-${SCRIPT_DIR}/build/hello_world}"
SIM_DIR="${SIM_DIR:-${SCRIPT_DIR}/build/sim}"
VENV_DIR="${VENV_DIR:-${SCRIPT_DIR}/.venv}"
SDK_DIR="${ZEPHYR_SDK_DIR:-/data/mxwang/Project/FPGA/C-SKY/zephyr-sdk-1.0.1}"
CROSS_COMPILE="${CROSS_COMPILE:-${SDK_DIR}/riscv64-zephyr-elf/bin/riscv64-zephyr-elf-}"
BOARD="${BOARD:-wujian100_open_evb}"
VCS="${VCS:-vcs}"
PYTHON="${PYTHON:-${VENV_DIR}/bin/python}"
if [ ! -x "${PYTHON}" ]; then
	PYTHON="$(command -v python3)"
fi

log() {
	echo "==> $*"
}

check_workspace() {
	if [ ! -d "${ZEPHYR_DIR}" ]; then
		echo "error: Zephyr tree not found at ${ZEPHYR_DIR}" >&2
		echo "       Set ZEPHYR_DIR or clone Zephyr into os/zephyr." >&2
		exit 1
	fi
	if [ ! -x "${CROSS_COMPILE}gcc" ]; then
		echo "error: toolchain not found: ${CROSS_COMPILE}gcc" >&2
		echo "       Set ZEPHYR_SDK_DIR or CROSS_COMPILE." >&2
		exit 1
	fi
}

do_build() {
	check_workspace

	export ZEPHYR_BASE="${ZEPHYR_DIR}"
	export PATH="${VENV_DIR}/bin:${PATH}"
	export ZEPHYR_TOOLCHAIN_VARIANT="cross-compile"
	export CROSS_COMPILE
	unset ZEPHYR_SDK_INSTALL_DIR || true

	log "Configuring ${APP_DIR} for ${BOARD}"
	cmake -B "${BUILD_DIR}" -GNinja \
		-DBOARD="${BOARD}" \
		-DZEPHYR_MODULES="${MODULE_DIR}" \
		-DPython3_EXECUTABLE="${VENV_DIR}/bin/python" \
		"${APP_DIR}"

	log "Building ${APP_DIR}"
	ninja -C "${BUILD_DIR}"
}

do_pat() {
	local elf="${BUILD_DIR}/zephyr/zephyr.elf"

	if [ ! -f "${elf}" ]; then
		echo "error: ${elf} not found; run '$0 build' first" >&2
		exit 1
	fi

	mkdir -p "${SIM_DIR}"
	log "Converting ${elf} to ${SIM_DIR}/test.pat"
	"${PYTHON}" "${SCRIPT_DIR}/scripts/elf2pat.py" "${elf}" -o "${SIM_DIR}/test.pat"
}

do_sim() {
	local simv="${SIM_DIR}/simv"

	if [ ! -f "${SIM_DIR}/test.pat" ]; then
		echo "error: ${SIM_DIR}/test.pat not found; run '$0 pat' first" >&2
		exit 1
	fi
	if ! command -v "${VCS}" >/dev/null 2>&1; then
		echo "error: VCS ('${VCS}') not found in PATH" >&2
		exit 1
	fi

	local soc_lib=("${REPO_ROOT}"/soc/sim_lib/*.v)
	local soc_srcs=("${REPO_ROOT}"/soc/*.v)

	pushd "${SIM_DIR}" >/dev/null

	log "Compiling RTL testbench with VCS"
	# VCS_ARCH_OVERRIDE/VCS_CC in some lab shells point at a 32-bit or
	# missing compiler; let VCS pick the 64-bit toolchain and host gcc.
	if ! env -u VCS_ARCH_OVERRIDE -u VCS_CC "${VCS}" -full64 +v2k -Mupdate \
		-sverilog +define+NO_DUMP +nospecify +notimingchecks \
		-timescale=1ns/100ps \
		"${REPO_ROOT}/tb/tb.v" \
		-v "${REPO_ROOT}/tb/busmnt.v" \
		-v "${REPO_ROOT}/tb/virtual_counter.v" \
		"${soc_lib[@]}" "${soc_srcs[@]}" \
		"${SCRIPT_DIR}/sim/uart_monitor.v" \
		"+incdir+${REPO_ROOT}/soc/params+${REPO_ROOT}/tb+${REPO_ROOT}/soc+${REPO_ROOT}" \
		> vcs_compile.log 2>&1; then
		tail -40 vcs_compile.log >&2
		popd >/dev/null
		exit 1
	fi

	log "Running simulation"
	rm -f run_case.report
	env -u VCS_ARCH_OVERRIDE -u VCS_CC "${simv}" -l sim.log

	if [ ! -f run_case.report ] || [ "$(cat run_case.report)" != "TEST PASS" ]; then
		echo "error: simulation did not pass" >&2
		popd >/dev/null
		exit 1
	fi

	log "Simulation result: $(cat run_case.report)"
	popd >/dev/null
}

cmd="${1:-all}"
case "${cmd}" in
all)
	do_build
	do_pat
	do_sim
	;;
build)
	do_build
	;;
pat)
	do_pat
	;;
sim)
	do_sim
	;;
clean)
	rm -rf "${SCRIPT_DIR}/build"
	;;
*)
	echo "Usage: $0 [all|build|pat|sim|clean]" >&2
	exit 1
	;;
esac
