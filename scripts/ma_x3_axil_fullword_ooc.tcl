# Two real HIFM-registered fullword guards, nominal 100MHz internal fixture only.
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
foreach f {axil_register.v axil_register_rd.v axil_register_wr.v} {read_verilog $vendor/$f}
read_verilog -sv $root/rtl/platform/ualink_axil_fullword.sv
read_verilog -sv $root/verification/physical/axil_fullword_probe.sv
synth_design -top axil_fullword_probe -part $part -mode out_of_context
create_clock -name management -period 10.000 [get_ports clk]
opt_design
place_design
route_design
report_timing_summary -report_unconstrained -file timing.rpt
report_timing -delay_type max -max_paths 10 -file setup.rpt
report_timing -delay_type min -max_paths 10 -file hold.rpt
report_utilization -hierarchical -file utilization.rpt
report_drc -file drc.rpt
write_checkpoint fullword_routed.dcp
set f [open result.txt w];set ok 1
puts $f "TOOL=[version -short] WIDTHS=16,18 CLOCK_NS=10.000 SCOPE=registered_fullword_leaf_not_native_IP_or_board"
foreach type {max min} {
 set p [get_timing_paths -delay_type $type -max_paths 1]
 if {![llength $p]} {set ok 0;puts $f "NO_PATH=$type";continue}
 set slack [get_property SLACK [lindex $p 0]];puts $f "$type SLACK=$slack"
 if {$slack<0} {set ok 0}
}
close $f;close_project
if {!$ok} {error "fullword internal timing failed; preserve reports"}
puts FULLWORD_INTERNAL_TIMING_PASS_NOT_NATIVE_IP_OR_BOARD
