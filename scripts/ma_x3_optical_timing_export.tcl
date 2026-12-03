# Read-only C43 full-DCP export. Timing method remains owned by HIFM;
# this file freezes only the actual optical PL cut and its clock source.
if {$argc!=3} {error "usage: <final-C39-DCP> <candidate-tag> <fresh-output>"}
lassign $argv dcp tag out
set root [file normalize [file join [file dirname [info script]] ..]]
set out [file normalize $out]
set sha 8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8
if {[file exists $out] || [lindex [exec sha256sum $dcp] 0] ne $sha} {error "fresh output and exact final DCP required"}
set commit [exec python3 -c {import sys;sys.path.insert(0,sys.argv[1]);from check_optical_build_inputs import verify_release;print(verify_release(sys.argv[2],sys.argv[3]))} $root/scripts $root $tag]
file mkdir $out
set_param general.maxThreads 4
open_checkpoint $dcp
if {![report_route_status -boolean_check ROUTED_FULLY]} {error "fully routed DCP required"}
set cut ualink_hifm_optical_i/optical_dma
set c [get_cells $cut]
if {[llength $c]!=1} {error "unique parent cut required"}
set nets [get_nets -segments -of_objects [get_pins $cut/clk]]
set drivers [get_pins -leaf -of_objects $nets -filter {DIRECTION == OUT}]
set expected ualink_hifm_optical_i/pl_clocks/inst/clock_primitive_inst/BUFG_clkout2_inst/O
if {[llength $drivers]!=1 || "$drivers" ne $expected} {error "actual APP clock driver changed: $drivers"}
set clocks [get_clocks -of_objects [get_pins $cut/clk]]
if {[llength $clocks]!=1 || abs([get_property PERIOD $clocks]-10.0)>0.0001} {error "actual APP clock profile changed"}
set f [open $out/identity.txt w]
puts $f "DCP_SHA256=$sha BENCH_TAG=$tag BENCH_COMMIT=$commit"
puts $f "CUT=$cut CLOCK_SOURCE=$drivers CLOCK=$clocks PERIOD=[get_property PERIOD $clocks] WAVEFORM=[get_property WAVEFORM $clocks]"
puts $f "SCOPE=FINAL_OPTICAL_PL_EXTERNAL_PROTOCOL_MODELS_NOT_NOC_PCIE_DDRMC_NATIVE_MAC_OR_BOARD"
close $f
foreach corner {fast slow} {
 write_sdf -filter_cell $c -process_corner $corner -mode timesim $out/$corner-filter.sdf
}
close_design
puts "OPTICAL_FILTER_EXPORT_COMPLETE_NO_TIMING_SIMULATION_CLAIM"
