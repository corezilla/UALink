# Isolated 16-slot production-width storage/STA probe. No HIFM or board access.
if {$argc!=2} {error "usage: <fresh-output-directory> rx|tx"}
set out [file normalize [lindex $argv 0]]
set direction [lindex $argv 1]
if {$direction ni {rx tx} || [file exists $out]} {error "invalid direction or existing output directory"}
set root [file normalize [file join [file dirname [info script]] ..]]
file mkdir $out
cd $out
set_param general.maxThreads 1
set part xcvp1502-vsva2785-2MHP-e-S
create_project -in_memory -part $part
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
read_verilog -sv [file join $root rtl/platform/ualink_frame_cdc.sv]
read_verilog -sv [file join $root verification/physical/frame_cdc_probe.sv]
synth_design -top frame_cdc_probe -part $part -mode out_of_context -generic RX=[expr {$direction eq "rx"}]
if {$direction eq "rx"} {set wp 2.560;set rp 3.333333} else {set wp 3.333333;set rp 2.560}
create_clock -name frame_write -period $wp [get_ports wr_clk]
create_clock -name frame_read -period $rp [get_ports rd_clk]
# No blanket asynchronous clock groups. XPM supplies its own crossing constraints.
opt_design
place_design
route_design
report_utilization -hierarchical -file utilization.rpt
report_timing_summary -report_unconstrained -file timing.rpt
report_cdc -details -file cdc.rpt
report_exceptions -coverage -file exceptions.rpt
report_clock_interaction -file clocks.rpt
report_route_status -file route.rpt
report_drc -file drc.rpt
report_timing -delay_type max -max_paths 10 -file setup_paths.rpt
report_timing -delay_type min -max_paths 10 -file hold_paths.rpt
write_checkpoint frame_cdc_routed.dcp
set fd [open result.txt w]
puts $fd "TOOL=[version -short] PART=$part DIRECTION=$direction WR_PERIOD_NS=$wp RD_PERIOD_NS=$rp"
puts $fd "ACTUAL_WR_PERIOD_NS=[get_property PERIOD [get_clocks frame_write]] ACTUAL_RD_PERIOD_NS=[get_property PERIOD [get_clocks frame_read]]"
set timing_ok 1
foreach type {max min} {
    set paths [get_timing_paths -delay_type $type -max_paths 1]
    if {![llength $paths]} {puts $fd "NO_PATH $type";set timing_ok 0;continue}
    set slack [get_property SLACK [lindex $paths 0]]
    puts $fd "$type SLACK=$slack"
    if {$slack<0} {set timing_ok 0}
}
puts $fd "SCOPE=internal registered fixture only; external IO/reset and full integration NOT_SIGNED_OFF"
puts $fd "INTERNAL_SETUP_HOLD=[expr {$timing_ok ? {PASS} : {FAIL}}] CDC_WARNINGS_REQUIRE_REVIEW"
close $fd
close_project
if {!$timing_ok} {error "internal timing probe failed; reports retained"}
puts "FRAME_CDC_OOC_REPORTED $direction"
