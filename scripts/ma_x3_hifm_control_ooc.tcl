# Registered management/read AXI boundary at the real selected 100MHz bringup rate.
if {$argc!=2} {error "usage: <HIFM-root> <fresh-output>"}
lassign $argv hifm out
set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
set root [file normalize [file join [file dirname [info script]] ..]]
set vendor [file normalize [file join $hifm firmware acu-fpga src rtl vendor verilog-axi]]
file mkdir $out;cd $out
set_param general.maxThreads 4
set part xcvp1502-vsva2785-2MHP-e-S
create_project -in_memory -part $part
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
foreach f {axil_register.v axil_register_rd.v axil_register_wr.v axi_dma_rd.v} {read_verilog $vendor/$f}
foreach f {rtl/platform/ualink_hifm_prefetch.sv rtl/platform/ualink_hifm_control.sv verification/physical/hifm_control_probe.sv} {read_verilog -sv $root/$f}
synth_design -top hifm_control_probe -part $part -mode out_of_context
create_clock -name management -period 10.000 [get_ports clk]
opt_design
place_design
route_design
report_timing_summary -report_unconstrained -file timing.rpt
report_timing -delay_type max -max_paths 10 -file setup.rpt
report_timing -delay_type min -max_paths 10 -file hold.rpt
report_utilization -hierarchical -file utilization.rpt
report_drc -file drc.rpt
report_route_status -file route.rpt
write_checkpoint control_routed.dcp
set f [open result.txt w];set ok 1
puts $f "TOOL=[version -short] CLOCK_NS=10.000 SCOPE=registered_control_leaf_not_full_HIFM_system"
foreach type {max min} {
 set p [get_timing_paths -delay_type $type -max_paths 1]
 if {![llength $p]} {set ok 0;puts $f "NO_PATH=$type";continue}
 set slack [get_property SLACK [lindex $p 0]];puts $f "$type SLACK=$slack"
 if {$slack<0} {set ok 0}
}
close $f;close_project
if {!$ok} {error "control internal timing failed; preserve reports"}
puts HIFM_CONTROL_INTERNAL_TIMING_PASS_NOT_SYSTEM
