# Read-only audit of a routed C30 control candidate. Does not add exceptions.
if {$argc!=3} {error "usage: <routed.dcp> <reviewed-chosen.tsv> <fresh-output>"}
lassign $argv dcp chosen out
if {[lindex [exec sha256sum $chosen] 0] ne "0ee596b030e4c657b19d4950f1dd33adb7f5a93054ec2988a1f0de78927acc6b"} {error "unreviewed C30 capture assignments"}
set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
set_param general.maxThreads 8
open_checkpoint $dcp
if {![report_route_status -boolean_check ROUTED_FULLY]} {error "candidate is not fully routed"}
set f [open $chosen];set checked {};set n 0
while {[gets $f row]>=0} {
 lassign [split $row \t] name expected
 if {[dict exists $checked $name]} {error "duplicate capture $name"}
 set c [get_cells -quiet [list $name]]
 if {[llength $c]!=1 || [get_property REF_NAME $c] ne "FDRE" ||
     ![get_property IS_LOC_FIXED $c] || ![get_property IS_BEL_FIXED $c] ||
     "[get_property LOC $c]/[lindex [split [get_property BEL $c] .] end]" ne $expected} {error "capture assignment changed $name"}
 dict set checked $name 1;incr n
}
close $f
if {$n!=2961} {error "expected 2961 reviewed captures"}
foreach {pattern location} {
 */phy/i_mrmac_100g_gtm_gtwiz_versal/inst/intf_quad_map_inst/quad_top_inst/gt_quad_base_0_inst/inst/quad_inst GTM_QUAD_X0Y9
 */phy/mrmac_100g_gtm_IBUFDS_GTE5_REFCLK0 GTM_REFCLK_X0Y18
} {
 set c [get_cells -hier -filter "NAME =~ $pattern"]
 if {[llength $c]!=1 || [get_property LOC $c] ne $location} {error "optical primitive location differs $pattern"}
}
set mac [get_cells -hier -filter {REF_NAME == MRMAC}]
if {[llength $mac]!=1 || [get_property LOC $mac] ne "MRMAC_X0Y3"} {error "real MRMAC site differs"}
foreach {p package} {
 fiber100_rxn[0] C5 fiber100_rxp[0] D5 fiber100_rxn[1] A6 fiber100_rxp[1] B6
 fiber100_rxn[2] C7 fiber100_rxp[2] D7 fiber100_rxn[3] A8 fiber100_rxp[3] B8
 fiber100_txn[0] F6 fiber100_txp[0] G6 fiber100_txn[1] F8 fiber100_txp[1] G8
 fiber100_txn[2] D9 fiber100_txp[2] E9 fiber100_txn[3] F10 fiber100_txp[3] G10
 fiber100_refclk_clk_n M8 fiber100_refclk_clk_p M9
 PRESENT[1] N32 LOS[1] M32 PRESENT[0] M36 LOS[0] L35
 Fiber_RST[0] N37 LPMODE[0] M38 Fiber_RST[1] M33 LPMODE[1] L33
} {
 set port [get_ports -quiet $p]
 if {[llength $port]!=1 || [get_property PACKAGE_PIN $port] ne $package} {error "board package pin differs $p"}
 if {[regexp {^(PRESENT|LOS|Fiber_RST|LPMODE)\[} $p] && [get_property IOSTANDARD $port] ne "LVCMOS12"} {error "GPIO voltage differs $p"}
}
set eps [get_pins -of_objects [get_cells [dict keys $checked]] -filter {REF_PIN_NAME == D}]
set qs [get_pins -of_objects [get_cells [dict keys $checked]] -filter {REF_PIN_NAME == Q}]
report_timing -to $eps -delay_type max -max_paths 10 -file $out/capture_input_setup.rpt
report_timing -from $qs -delay_type max -max_paths 10 -file $out/capture_output_setup.rpt
report_timing_summary -report_unconstrained -file $out/timing.rpt
report_timing -delay_type max -max_paths 20 -file $out/setup.rpt
report_timing -delay_type min -max_paths 20 -file $out/hold.rpt
report_clocks -file $out/clocks.rpt
report_exceptions -file $out/exceptions.rpt
report_bus_skew -file $out/bus_skew.rpt
check_timing -verbose -file $out/check_timing.rpt
set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
set f [open $out/result.txt w]
puts $f "SCOPE=C30_APP_QUIESCENT_CONTROL_NOT_ACTIVE_DDR_STANDARD_CORE_OR_BOARD"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum $dcp] 0]"
puts $f "CHOSEN_SHA256=[lindex [exec sha256sum $chosen] 0]"
puts $f "CAPTURE_ASSIGNMENTS_VERIFIED=$n FULLY_ROUTED=1 OPTICAL_PACKAGE_PINS_VERIFIED=26"
puts $f "GTM=X0Y9 REFCLK=X0Y18 MRMAC=X0Y3"
puts $f "SETUP=$setup HOLD=$hold"
puts $f "TIMING_ACCEPTANCE=[expr {$setup>=0 && $hold>=0 ? {SETUP_HOLD_PASS_NOT_FULL_SIGNOFF} : {FAIL}}]"
puts $f "ADDED_CONSTRAINTS=0 CDC_RDC_POSTSIM_BOARD_SIGNOFF=NOT_CLAIMED"
close $f
close_design
puts "C30_PHYSICAL_READ_ONLY_AUDIT_COMPLETE setup=$setup hold=$hold"
