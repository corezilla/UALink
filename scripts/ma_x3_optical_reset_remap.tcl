# C44 physical scope only, original remap algorithm loaded from frozen HIFM.
if {$argc!=7} {error "usage: <HIFM> <C39-final-DCP> <C39-chosen.tsv> <C37-board> <native-IP> <fresh-output> <candidate-tag>"}
lassign $argv hifm dcp chosen board donor out tag
set root [file normalize [file join [file dirname [info script]] ..]]
set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
foreach {path sha} [list $dcp 8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8 $chosen c407ff44de87e9477c925aa2b09707c14ec7c5b9eead2c6656003bea7f28977e] {
 if {[lindex [exec sha256sum $path] 0] ne $sha} {error "physical input changed $path"}
}
set commit [exec python3 -c {import sys;sys.path.insert(0,sys.argv[1]);from check_optical_build_inputs import verify_release,verify_hifm;from pathlib import Path;print(verify_release(sys.argv[2],sys.argv[3]));verify_hifm(Path(sys.argv[4]),Path(sys.argv[2])/'fpga/targets/ma_x3/hifm_optical_sources.sha256')} $root/scripts $root $tag $hifm]
set method_file $hifm/firmware/acu-fpga/tools/vivado/fc4_acc_alignment_opt.tcl
set body [exec python3 $root/scripts/optical_reset_method.py $method_file]
set equivalence [exec python3 $root/scripts/check_optical_build_inputs.py --hifm $hifm --tag $tag --board $board --native-ip $donor]
file mkdir $out
set f [open $out/source-equivalence.json w];puts $f $equivalence;close $f
set_param general.maxThreads 8
open_checkpoint $dcp
proc optical_capture_check {path} {
 set f [open $path];set seen {}
 while {[gets $f row]>=0} {
  lassign [split $row \t] name expected
  set c [get_cells -quiet [list $name]]
  if {[llength [split $row \t]]!=2 || [dict exists $seen $name] || [llength $c]!=1 ||
      ![get_property IS_LOC_FIXED $c] || ![get_property IS_BEL_FIXED $c] ||
      "[get_property LOC $c]/[lindex [split [get_property BEL $c] .] end]" ne $expected} {error "capture assignment changed $name"}
  dict set seen $name 1
 }
 close $f
 if {[dict size $seen]!=4468} {error "capture census changed"}
}
proc optical_boundary_snapshot {} {
 set rows {}
 foreach p [lsort [get_ports]] {lappend rows [list $p [get_property PACKAGE_PIN $p] [get_property IOSTANDARD $p]]}
 foreach c [lsort [get_clocks]] {lappend rows [list CLOCK $c [get_property PERIOD $c] [get_property WAVEFORM $c]]}
 foreach c [lsort [get_cells -hier -filter {REF_NAME == MRMAC || REF_NAME == GTM_QUAD || REF_NAME == IBUFDS_GTE5 || REF_NAME == CPM5}]] {
  lappend rows [list HARD_IP $c [get_property LOC $c]]
 }
 return $rows
}
proc optical_native_sites {} {
 foreach {pattern expected} {
  */phy/i_mrmac_100g_gtm_gtwiz_versal/inst/intf_quad_map_inst/quad_top_inst/gt_quad_base_0_inst/inst/quad_inst GTM_QUAD_X0Y9
  */phy/mrmac_100g_gtm_IBUFDS_GTE5_REFCLK0 GTM_REFCLK_X0Y18
 } {
  set c [get_cells -hier -filter "NAME =~ $pattern"]
  if {[llength $c]!=1 || [get_property LOC $c] ne $expected} {error "native GT/refclk site changed"}
 }
 set c [get_cells -hier -filter {REF_NAME == MRMAC}]
 if {[llength $c]!=1 || [get_property LOC $c] ne "MRMAC_X0Y3"} {error "native MRMAC site changed"}
}
optical_capture_check $chosen
optical_native_sites
set boundary [optical_boundary_snapshot]
set targets {}
foreach {prefix driver kind init} {
 ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch/reader/state[2]_i_1__0/O LUT5 32'hAAAAFFFB
 ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch/reader/state[2]_i_1/O LUT2 4'hE
} {
 for {set bit 0} {$bit<3} {incr bit} {
  set name [format {%s/state_reg[%d]} $prefix $bit]
  set c [get_cells -quiet [list $name]]
  if {[llength $c]!=1 || [get_property REF_NAME $c] ne "FDRE"} {error "reset target changed $name"}
  set d [get_pins -leaf -of_objects [get_nets -segments -of_objects [get_pins [list $name/R]]] -filter {DIRECTION == OUT}]
  set dc [get_cells -of_objects $d]
  if {[llength $d]!=1 || "$d" ne $driver || [get_property REF_NAME $dc] ne $kind || [get_property INIT $dc] ne $init} {error "reset driver differs $name $d"}
  lappend targets $c
 }
}
if {[llength $targets]!=6} {error "exact six new UALink FFs required"}
set f [open $out/method.txt w]
puts $f "TAG=$tag COMMIT=$commit INPUT_DCP_SHA256=8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8"
puts $f "METHOD=$method_file SHA256=cbfa2edfbab1e2bbb2d46efc679af13d843768f3210ac5ac018b4897a3088e74"
puts $f "TARGETS=$targets ORIGINAL_ALGORITHM_LOADED_FROM_HIFM=1 NO_RTL_CLOCK_OR_UNCERTAINTY_CHANGE=1"
close $f
route_design -unroute
place_design -unplace
namespace eval ::ualink_optical_reset [list set fc4_reset_cells $targets]
namespace eval ::ualink_optical_reset $body
optical_capture_check $chosen
place_design
write_checkpoint $out/placed.dcp
route_design
write_checkpoint $out/route.dcp
optical_capture_check $chosen
optical_native_sites
if {[optical_boundary_snapshot] ne $boundary} {error "board/clock/hard-IP properties changed"}
foreach c $targets {
 set d [get_pins -leaf -of_objects [get_nets -segments -of_objects [get_pins [list $c/R]]] -filter {DIRECTION == OUT}]
 if {[llength $d]!=1 || [get_property REF_NAME [get_cells -of_objects $d]] ne "GND"} {error "remapped R is not GND $c"}
}
if {![report_route_status -boolean_check ROUTED_FULLY]} {error "not fully routed"}
report_route_status -file $out/route_status.rpt
report_timing_summary -report_unconstrained -file $out/timing.rpt
report_timing -delay_type min -max_paths 20 -file $out/hold.rpt
report_timing -delay_type max -max_paths 20 -file $out/setup.rpt
report_bus_skew -file $out/bus_skew.rpt
report_drc -file $out/drc.rpt
report_cdc -file $out/cdc.rpt
check_timing -verbose -file $out/check_timing.rpt
set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
set f [open $out/result.txt w]
puts $f "TAG=$tag COMMIT=$commit RESET_R_GND=6 CAPTURE_LOC_BEL_VERIFIED=4468 BOARD_CLOCK_UNCHANGED=1 FULLY_ROUTED=1 SETUP=$setup HOLD=$hold"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum $out/route.dcp] 0]"
puts $f "SDF_SIMULATION=NOT_RUN CDC_RDC_BOARD_STANDARD_CORE=NOT_CLOSED"
close $f
if {$setup<0 || $hold<0} {error "full system setup/hold did not pass"}
close_design
puts OPTICAL_RESET_REMAP_PHYSICAL_FINISHED_REQUIRES_REPORT_AND_NEW_SDF_REVIEW
