# C15 default-width duplex probe. No board access or blanket CDC waiver.
if {$argc!=1} {error "usage: <fresh-output-directory>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "output directory already exists"}
set root [file normalize [file join [file dirname [info script]] ..]]
file mkdir $out
cd $out
set_param general.maxThreads 1
set part xcvp1502-vsva2785-2MHP-e-S
create_project -in_memory -part $part
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
foreach source {rtl/platform/ualink_frame_cdc.sv rtl/platform/ualink_mrmac_keep_codec.sv rtl/platform/ualink_mrmac_debug_datapath.sv verification/physical/mrmac_datapath_probe.sv} {
    read_verilog -sv [file join $root $source]
}
synth_design -top mrmac_datapath_probe -part $part -mode out_of_context
create_clock -name app -period 3.333333 [get_ports app_clk]
create_clock -name mac_tx -period 2.560 [get_ports mac_tx_clk]
create_clock -name mac_rx -period 2.560 [get_ports mac_rx_clk]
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
write_checkpoint mrmac_datapath_routed.dcp
set fd [open reset_topology.txt w]
foreach {prefix clock} {
    dut/tx_frames/wr_reset app dut/tx_frames/rd_reset mac_tx
    dut/tx_frames/fifo_wr_reset_sync app dut/tx_frames/fifo_rd_reset_sync mac_tx
    dut/rx_frames/wr_reset mac_rx dut/rx_frames/rd_reset app
    dut/rx_frames/fifo_wr_reset_sync mac_rx dut/rx_frames/fifo_rd_reset_sync app
    dut/rx_boundary_reset mac_rx
} {
    set regs [get_cells -hier -filter [format {NAME =~ %s/* && ASYNC_REG == TRUE} $prefix]]
    if {[llength $regs]!=3} {error "expected three ASYNC_REG stages in $prefix"}
    foreach cell [lsort $regs] {
        set clock_found [get_clocks -of_objects [get_pins -of_objects $cell -filter {REF_PIN_NAME == C}]]
        puts $fd "REG $cell ASYNC_REG=[get_property ASYNC_REG $cell] CLOCK=$clock_found LOC=[get_property LOC $cell]"
        if {[llength $clock_found]!=1 || [lindex $clock_found 0] ne $clock} {error "reset clock mismatch $cell"}
    }
}
foreach leaf {tx_frames rx_frames} {
    foreach {fifo chain} {descriptors fifo_wr_reset_sync releases fifo_rd_reset_sync} {
        set target [get_pins dut/$leaf/$fifo/rst]
        set starts [all_fanin -flat -startpoints_only -to $target]
        set cells [get_cells -of_objects $starts]
        set expected [format {dut/%s/%s/syncstages_ff_reg[2]} $leaf $chain]
        puts $fd "FIFO_RESET $target STARTPOINTS=$starts CELLS=$cells"
        if {[llength $starts]!=1 || [llength $cells]!=1 || [lindex $cells 0] ne $expected} {error "wrong FIFO reset source: $target"}
    }
}
puts $fd "RESET_TOPOLOGY_PASS: local chains only; no whole-system RDC signoff"
close $fd
set fd [open result.txt w]
puts $fd "TOOL=[version -short] PART=$part SLOT_COUNT=16 BOTH_DIRECTIONS"
foreach clock {app mac_tx mac_rx} {puts $fd "$clock PERIOD_NS=[get_property PERIOD [get_clocks $clock]]"}
set ok 1
foreach type {max min} {
    set paths [get_timing_paths -delay_type $type -max_paths 1]
    if {![llength $paths]} {set ok 0;puts $fd "NO_PATH $type";continue}
    set slack [get_property SLACK [lindex $paths 0]]
    puts $fd "$type SLACK=$slack"
    if {$slack<0} {set ok 0}
}
puts $fd "SCOPE=registered_fixture_internal_only; external IO/reset MAC/GT and board NOT_SIGNED_OFF"
puts $fd "INTERNAL_SETUP_HOLD=[expr {$ok ? {PASS} : {FAIL}}] CDC_WARNINGS_REQUIRE_REVIEW"
close $fd
close_project
if {!$ok} {error "duplex internal timing failed; reports retained"}
puts "MRMAC_DATAPATH_OOC_REPORTED"
