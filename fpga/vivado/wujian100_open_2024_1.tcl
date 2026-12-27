#Copyright (c) 2019 Alibaba Group Holding Limited
#
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

#====================================================================
# wujian100_open FPGA build script for Vivado 2024.1
# Pure Vivado flow: RTL synthesis + P&R + bitstream.
#
# Usage:
#   cd fpga/vivado
#   vivado -mode batch -source wujian100_open_2024_1.tcl
#   (or: make bit)
#====================================================================

set script_dir [file dirname [file normalize [info script]]]
set fpga_dir   [file dirname $script_dir]        ;# .../wujian100_open/fpga
set soc_dir    [file join [file dirname $fpga_dir] soc]

set part_name  xc7a200tfbg484-2
set prj_name   wujian100_open_2024_1
set top_name   wujian100_open_top
set num_jobs   8

# ---- project ------------------------------------------------------
if {[current_project -quiet] ne ""} { close_project }
create_project -force $prj_name $script_dir/$prj_name -part $part_name

# ---- RTL sources
set verilog_files [list \
    $fpga_dir/wujian100_open_fpga_top.v \
    $soc_dir/ahb_matrix_top.v \
    $soc_dir/smu_top.v \
    $soc_dir/sms.v \
    $soc_dir/ls_sub_top.v \
    $soc_dir/retu_top.v \
    $soc_dir/tim5.v \
    $soc_dir/tim.v \
    $soc_dir/dmac.v \
    $soc_dir/pdu_top.v \
    $soc_dir/tim2.v \
    $soc_dir/usi1.v \
    $soc_dir/aou_top.v \
    $soc_dir/matrix.v \
    $soc_dir/dummy.v \
    $soc_dir/pwm.v \
    $soc_dir/usi0.v \
    $soc_dir/apb0_sub_top.v \
    $soc_dir/common.v \
    $soc_dir/wdt.v \
    $soc_dir/tim1.v \
    $soc_dir/rtc.v \
    $soc_dir/E902_20191018.v \
    $soc_dir/tim7.v \
    $soc_dir/apb0.v \
    $soc_dir/apb1_sub_top.v \
    $soc_dir/gpio0.v \
    $soc_dir/gpio_pad_wrapper.v \
    $soc_dir/pad_wrapper.v \
    $soc_dir/tim4.v \
    $soc_dir/tim3.v \
    $soc_dir/clkgen.v \
    $soc_dir/core_top.v \
    $soc_dir/tim6.v \
    $soc_dir/apb1.v \
    $soc_dir/sim_lib/PAD_DIG_IO.v \
    $soc_dir/sim_lib/PAD_OSC_IO.v \
    $soc_dir/sim_lib/fpga_byte_spram.v \
    $soc_dir/sim_lib/fpga_spram.v \
]
add_files -norecurse $verilog_files

# `include "xxx_params.v" in soc/*.v
set_property include_dirs [file join $soc_dir params] [current_fileset]
# Global define: fpga/wujian100_open_fpga_top.v also defines FPGA, but
# Vivado compiles files separately, so define it here as well.
# It selects the FPGA branches in soc/common.v (bypass standard-cell
# clock gate / clock mux).
set_property verilog_define {FPGA} [current_fileset]
set_property top $top_name [current_fileset]
update_compile_order -fileset sources_1

# ---- constraints --------------------------------------------------
# XC7A200T3B_rtl.xdc = pin constraints + timing constraints (RTL net names)
add_files -fileset constrs_1 -norecurse [list \
    $fpga_dir/xdc/XC7A200T3B_rtl.xdc \
]

# ---- run: synthesis -> implementation -> bitstream ----------------
set_property strategy Flow_PerfOptimized_high [get_runs synth_1]
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]

launch_runs synth_1 -jobs $num_jobs
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
    error "ERROR: synth_1 failed, see $script_dir/$prj_name/$prj_name.runs/synth_1/runme.log"
}

launch_runs impl_1 -to_step write_bitstream -jobs $num_jobs
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
    error "ERROR: impl_1 failed, see $script_dir/$prj_name/$prj_name.runs/impl_1/runme.log"
}

# ---- outputs ------------------------------------------------------
set impl_dir $script_dir/$prj_name/$prj_name.runs/impl_1
puts "INFO: bitstream : $impl_dir/$top_name.bit"
file copy -force $impl_dir/$top_name.bit $script_dir/wujian100_open.bit
open_run impl_1
report_utilization -file $script_dir/wujian100_open_utilization.rpt
report_timing_summary -file $script_dir/wujian100_open_timing.rpt
puts "INFO: done. bit copied to $script_dir/wujian100_open.bit"
