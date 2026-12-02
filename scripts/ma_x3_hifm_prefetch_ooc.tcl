# Measure actual HIFM DMA + UALink prefetch with registered, BUFG-driven boundary.
if {$argc!=2} {error "usage: <HIFM-root> <fresh-output-directory>"}
lassign $argv hifm out
set out [file normalize $out]
set hifm [file normalize $hifm]
if {[file exists $out]} {error "fresh output required"}
set root [file normalize [file join [file dirname [info script]] ..]]
file mkdir $out
cd $out
set_param general.maxThreads 1
set part xcvp1502-vsva2785-2MHP-e-S
create_project -in_memory -part $part
read_verilog [file join $hifm firmware/acu-fpga/src/rtl/vendor/verilog-axi/axi_dma_rd.v]
read_verilog -sv [file join $root rtl/platform/ualink_hifm_prefetch.sv]
read_verilog -sv [file join $root verification/physical/hifm_prefetch_probe.sv]
synth_design -top ualink_hifm_prefetch_probe -part $part -mode out_of_context
create_clock -name prefetch -period 4.000 [get_ports clk]
opt_design
place_design
route_design
report_utilization -hierarchical -file utilization.rpt
report_timing_summary -report_unconstrained -file timing.rpt
report_timing -delay_type max -max_paths 10 -file setup_paths.rpt
report_timing -delay_type min -max_paths 10 -file hold_paths.rpt
report_route_status -file route.rpt
report_drc -file drc.rpt
write_checkpoint prefetch_routed.dcp
set f [open result.txt w]
puts $f "TOOL=[version -short] CLOCK_NS=4.000 SCOPE=registered_DMA_prefetch_leaf_not_full_board"
set ok 1
foreach type {max min} {
 set path [get_timing_paths -delay_type $type -max_paths 1]
 if {![llength $path]} {set ok 0;puts $f "NO_PATH=$type";continue}
 set slack [get_property SLACK [lindex $path 0]]
 puts $f "$type SLACK=$slack"
 if {$slack<0} {set ok 0}
}
close $f
close_project
if {!$ok} {error "prefetch timing failed; reports retained"}
puts HIFM_PREFETCH_INTERNAL_TIMING_REPORTED
