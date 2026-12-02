# Actual C12+C27+HIFM FIFO, independent registered clock-domain boundaries.
if {$argc!=2} {error "usage: <HIFM-root> <fresh-output>"}
lassign $argv hifm out
set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
set root [file normalize [file join [file dirname [info script]] ..]]
set hifm [file normalize $hifm]
file mkdir $out
cd $out
set_param general.maxThreads 4
set part xcvp1502-vsva2785-2MHP-e-S
create_project -in_memory -part $part
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
read_verilog [file join $hifm firmware/acu-fpga/src/rtl/vendor/verilog-axis/axis_fifo.v]
foreach f {rtl/platform/ualink_frame_cdc.sv rtl/platform/ualink_mrmac_keep_codec.sv rtl/platform/ualink_mrmac_debug_datapath.sv rtl/platform/ualink_optical_session.sv verification/physical/optical_session_probe.sv} {read_verilog -sv [file join $root $f]}
synth_design -top optical_session_probe -part $part -mode out_of_context
foreach {name port period} {app app_clk 4.000 tx mac_tx_clk 2.560 rx mac_rx_clk 2.560 ctrl ctrl_clk 10.000} {
 create_clock -name $name -period $period [get_ports $port]
}
# Use only the native XPM CDC constraints, no blanket clock group/false path.
opt_design
place_design
route_design
report_utilization -hierarchical -file utilization.rpt
report_timing_summary -report_unconstrained -file timing.rpt
report_timing -delay_type max -max_paths 10 -file setup.rpt
report_timing -delay_type min -max_paths 10 -file hold.rpt
report_cdc -details -file cdc.rpt
report_drc -file drc.rpt
report_route_status -file route.rpt
write_checkpoint optical_session_routed.dcp
set f [open result.txt w]
puts $f "TOOL=[version -short] SLOTS=16 APP_NS=4.000 TX_NS=2.560 RX_NS=2.560 CTRL_NS=10.000 SCOPE=registered_session_leaf_not_board"
set ok 1
foreach type {max min} {
 set p [get_timing_paths -delay_type $type -max_paths 1]
 if {![llength $p]} {set ok 0;puts $f "NO_PATH=$type";continue}
 set slack [get_property SLACK [lindex $p 0]]
 puts $f "$type SLACK=$slack"
 if {$slack<0} {set ok 0}
}
close $f
close_project
if {!$ok} {error "session internal timing failed; reports retained"}
puts OPTICAL_SESSION_INTERNAL_TIMING_REPORTED_NOT_BOARD
