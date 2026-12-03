# Physical scope adapter only; placement algorithm remains in frozen HIFM.
# BEGIN_MAP_VALIDATOR
proc optical_pair_map {mapping} {
 set f [open $mapping];set names {};set classes {};set groups {}
 while {[gets $f row]>=0} {
  lassign [split $row \t] name src bel
  set kind INVALID
  if {[regexp {/qdma_[01]_wrapper_i/} $name]} {set kind CPM}
  foreach {prefix label} {
   ualink_hifm_optical_i/control/inst/control/prefetch CONTROL
   ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch OPTICAL_DMA
  } {
   if {[regexp [format {^%s/read_word_reg\[([0-9]+)\]$} $prefix] $name -> bit] && $bit<577} {set kind ${label}_PAYLOAD}
   if {[regexp [format {^%s/reader/m_axis_read_data_tkeep_reg_reg\[([0-9]+)\]$} $prefix] $name -> bit] && $bit<64} {set kind ${label}_KEEP}
  }
  foreach direction {tx rx} {
   set prefix ualink_hifm_optical_i/optical/inst/platform/session/${direction}_queue
   if {[regexp [format {^%s/m_axis_pipe_reg_reg\[0\]\[([0-9]+)\]$} $prefix] $name -> bit] && $bit<433} {set kind [string toupper $direction]_QUEUE}
  }
  if {$kind eq "INVALID" || [dict exists $names $name] || ![regexp {^SLICE_X[0-9]+Y[0-9]+$} $src] || ![regexp {^[A-H]FF2?$} $bel] || [llength [split $row \t]]!=3} {error "unreviewed map row $row"}
  dict set names $name 1;dict incr classes $kind;dict set groups $src 1
 }
 close $f
 foreach {kind count} {CPM 2320 CONTROL_PAYLOAD 577 CONTROL_KEEP 64 OPTICAL_DMA_PAYLOAD 577 OPTICAL_DMA_KEEP 64 TX_QUEUE 433 RX_QUEUE 433} {
  if {![dict exists $classes $kind] || [dict get $classes $kind]!=$count} {error "incomplete capture class $kind"}
 }
 if {[dict size $names]!=4468 || [dict size $groups]!=324 || [dict size $classes]!=7} {error "actual capture census differs"}
 return $names
}
# END_MAP_VALIDATOR
if {$argc!=6} {error "usage: <HIFM> <C37-placed-DCP> <R2-map> <native-IP-dir> <fresh-output> <candidate-tag>"}
lassign $argv hifm placed mapping donor out tag
foreach n {hifm placed mapping donor out} {set $n [file normalize [set $n]]}
set root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $out] || $out eq $root || [string first "${root}/" $out]==0} {error "fresh output outside tagged tree required"}
set tools $hifm/firmware/acu-fpga/tools/vivado
set method_file $tools/timing/fc4_r11_qdma_pair_route.tcl
set census_file [file join [file dirname $mapping] census.dict]
foreach {p sha} [list \
 $placed 36cb0b8dca3c95fa77a015d2a3698d82b6f0803ce55475591379731e32e92d91 \
 $mapping 9135edece2be15dfbe8c7c9703132dcbe6bf1b413cfe6247a2ce990db43a6cbc \
 $census_file a4ed3a42a23af2a8b1d484fc8164ce2a6284091f04264c691fdcf525f5645d2b \
 $method_file 399ceb19356dc1b1f18385f478c6f2f90688b528be8d6356be8882608c5bf0f6 \
 $tools/fc4_static_shift_opt.tcl ee71e5c6e93c01625ee1d04adb72a071a8e3bf10a61109bbc7640bd22a9e4fca \
 $tools/fc4_acc_alignment_opt.tcl cbfa2edfbab1e2bbb2d46efc679af13d843768f3210ac5ac018b4897a3088e74] {
 if {[lindex [exec sha256sum $p] 0] ne $sha} {error "unreviewed physical input $p"}
}
set f [open $census_file];set census [string trim [read $f]];close $f
if {[dict get $census eligible]!=4468 || [dict get $census groups]!=324 || [dict get $census rejected]!=1 ||
 [dict get $census routed_sha256] ne "a8f2f088a42c3f0101b7650b8305d30c073633fc44db0b699b6b4a66cc778d3c" ||
 abs([dict get $census target_input_setup]-0.836)>0.001 || abs([dict get $census target_output_setup]-0.990)>0.001} {error "frozen census/budgets differ"}
set confirmed_names [optical_pair_map $mapping]
# Verify source equivalence before consuming the cached C37 implementation input.
set board [file normalize [file join [file dirname $placed] ../board]]
set source_receipt [exec python3 $root/scripts/check_optical_build_inputs.py --hifm $hifm --tag $tag --board $board --native-ip $donor]
file mkdir $out
set f [open $out/source-equivalence.json w];puts $f $source_receipt;close $f
set_param general.maxThreads 8
open_checkpoint $placed
place_design -unplace
source $tools/fc4_static_shift_opt.tcl
place_design
write_checkpoint $out/prepared_placed.dcp
close_design
set f [open $method_file];set method [read $f];close $f
foreach {old new} {
 {![regexp {/qdma_[01]_wrapper_i/} $name]} {![dict exists $confirmed_names $name]}
 {$n!=2320 || [dict size $groups]!=168} {$n!=4468 || [dict size $groups]!=324}
} {
 set at [string first $old $method]
 if {$at<0 || [string first $old $method [expr {$at+[string length $old]}]]>=0} {error "HIFM method shape changed"}
 set method [string replace $method $at [expr {$at+[string length $old]-1}] $new]
}
set f [open $out/method-receipt.txt w]
puts $f "SOURCE=HIFM/timing/fc4_r11_qdma_pair_route.tcl SHA256=399ceb19356dc1b1f18385f478c6f2f90688b528be8d6356be8882608c5bf0f6"
puts $f "ALGORITHM_UNCHANGED=1 ADAPTATION=endpoint_whitelist_and_actual_4468_324_census_only"
puts $f "METHOD_TAG=$tag DCP_SOURCE_TAG=ualink-optical-full-c37-20261202 CLOCK_RTL_UNCERTAINTY_UNCHANGED=1"
puts $f "INSTANTIATED_METHOD_SHA256=[lindex [exec sha256sum << $method] 0]"
puts $f "BASELINE=$census";close $f
set argv [list $out/prepared_placed.dcp $mapping];set argc 2
cd $out
eval $method
set f [open $out/chosen.tsv];set checked {};set capture_cells {}
while {[gets $f row]>=0} {
 lassign [split $row \t] name expected
 set c [get_cells -quiet [list $name]]
 if {![dict exists $confirmed_names $name] || [dict exists $checked $name] || [llength $c]!=1 ||
 ![get_property IS_LOC_FIXED $c] || ![get_property IS_BEL_FIXED $c] ||
 "[get_property LOC $c]/[lindex [split [get_property BEL $c] .] end]" ne $expected} {error "capture assignment lost $name"}
 dict set checked $name 1;lappend capture_cells $c
}
close $f
if {[dict size $checked]!=4468 || ![report_route_status -boolean_check ROUTED_FULLY]} {error "incomplete capture/route"}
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

report_timing -to [get_pins -of_objects $capture_cells -filter {REF_PIN_NAME == D}] -delay_type max -max_paths 10 -file $out/capture_input_setup.rpt
report_timing -from [get_pins -of_objects $capture_cells -filter {REF_PIN_NAME == Q}] -delay_type max -max_paths 10 -file $out/capture_output_setup.rpt
report_timing -delay_type min -max_paths 20 -file $out/hold.rpt
report_timing -delay_type max -max_paths 20 -file $out/setup.rpt
report_bus_skew -file $out/bus_skew.rpt
report_clocks -file $out/clocks.rpt
report_exceptions -file $out/exceptions.rpt
report_utilization -hierarchical -file $out/utilization.rpt
set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
set f [open $out/result.txt w]
puts $f "SCOPE=WHOLE_HIFM_NATIVE_OPTICAL_ACTIVE_ENGINEERING_DMA_NOT_STANDARD_CORE"
puts $f "METHOD_TAG=$tag DCP_SOURCE_TAG=ualink-optical-full-c37-20261202"
puts $f "CAPTURE_ASSIGNMENTS_VERIFIED=4468 FULLY_ROUTED=1 OPTICAL_PACKAGE_PINS_VERIFIED=26 GTM=X0Y9 REFCLK=X0Y18 MRMAC=X0Y3"
puts $f "SETUP=$setup HOLD=$hold"
puts $f "TIMING_ACCEPTANCE=[expr {$setup>=0 && $hold>=0 ? {SETUP_HOLD_PASS_NOT_FULL_SIGNOFF} : {FAIL}}]"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum $out/route.dcp] 0]"
puts $f "BUS_SKEW_CDC_RDC_POSTSIM_BOARD=REQUIRES_SEPARATE_REPORT_REVIEW NO_NEW_USER_WAIVERS=1"
close $f
close_design
puts "WHOLE_ACTIVE_PHYSICAL_REPAIR_FINISHED setup=$setup hold=$hold REQUIRES_REVIEW"
