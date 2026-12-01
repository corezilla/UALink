# Run from a fresh build directory. Never creates a PDI or programs a board.
# vivado -mode batch -source <repo>/scripts/ma_x3_p0_ooc.tcl
set root [file normalize [file join [file dirname [info script]] ..]]
set part xcvp1502-vsva2785-2MHP-e-S
set_param general.maxThreads 1
if {[llength [get_parts -quiet $part]] != 1} { error "Exact MA-X3 part not available: $part" }
puts "P0_PART $part"
read_verilog -sv [file join $root fpga/targets/ma_x3/p0/ma_x3_smoke.sv]
synth_design -top ma_x3_smoke -part $part -mode out_of_context
create_clock -name smoke_clk -period 10.000 [get_ports clk]
opt_design
place_design
route_design
report_utilization -file utilization.rpt
report_timing_summary -report_unconstrained -file timing.rpt
report_route_status -file route.rpt
report_drc -file drc.rpt
write_checkpoint smoke_ooc.dcp
foreach delay_type {min max} {
    set paths [get_timing_paths -delay_type $delay_type -max_paths 1]
    if {![llength $paths]} { error "No internal timing paths for $delay_type" }
    set slack [get_property SLACK $paths]
    puts "P0_INTERNAL_SLACK $delay_type $slack"
    if {$slack < 0} { error "Negative internal timing slack" }
}
set fd [open ooc.complete w]
puts $fd "PASS OOC only; unconstrained external boundary, no board image, no programming"
close $fd
puts "P0_OOC_PASS"
