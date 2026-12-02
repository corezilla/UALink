# C22 registered WRITE/Atomic leaf; no board/IO timing signoff.
if {$argc!=1} {error "usage: <fresh-output-directory>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "output directory already exists"}
set root [file normalize [file join [file dirname [info script]] ..]]
file mkdir $out
cd $out
set_param general.maxThreads 1
set part xcvp1502-vsva2785-2MHP-e-S
create_project -in_memory -part $part
read_verilog -sv [file join $root rtl/endpoint/ualink_upli_connect.sv]
read_verilog -sv [file join $root rtl/endpoint/ualink_upli_tx_credit.sv]
read_verilog -sv [file join $root rtl/endpoint/ualink_upli_write_tx.sv]
read_verilog -sv [file join $root verification/physical/upli_write_probe.sv]
synth_design -top upli_write_probe -part $part -mode out_of_context
create_clock -name credit -period 4.000 [get_ports clk]
opt_design
place_design
route_design
report_utilization -hierarchical -file utilization.rpt
report_timing_summary -report_unconstrained -file timing.rpt
report_timing -delay_type max -max_paths 10 -file setup_paths.rpt
report_timing -delay_type min -max_paths 10 -file hold_paths.rpt
report_route_status -file route.rpt
report_drc -file drc.rpt
write_checkpoint upli_write_routed.dcp
set fd [open result.txt w]
puts $fd "TOOL=[version -short] PART=$part PORTS=1 MAX_CREDITS=255 REQUEST_W=128 BUFFER_WORDS=4 BUFFER_BITS=586 CLOCK_NS=4.000"
set ok 1
foreach type {max min} {
 set paths [get_timing_paths -delay_type $type -max_paths 1]
 if {![llength $paths]} {set ok 0; puts $fd "NO_PATH $type";continue}
 set slack [get_property SLACK [lindex $paths 0]]
 puts $fd "$type SLACK=$slack"
 if {$slack<0} {set ok 0}
}
puts $fd "SCOPE=registered_fixture_internal_only; external IO and board NOT_SIGNED_OFF"
puts $fd "INTERNAL_SETUP_HOLD=[expr {$ok ? {PASS} : {FAIL}}]"
close $fd
close_project
if {!$ok} {error "write internal timing failed; reports retained"}
puts "UPLI_WRITE_OOC_REPORTED"
