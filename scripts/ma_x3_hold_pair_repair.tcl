# C30 physical-only experiment. The algorithm remains in frozen HIFM; no old LOC list is reused.
# Scope and budgets are reviewed against the actual C30 r7 routed census.
if {$argc<4 || $argc>5} {error "usage: <r7-placed.dcp> <r7-capture-map.tsv> <frozen-HIFM> <fresh-output> ?reviewed-prepared.dcp?"}
lassign $argv original_placed mapping hifm out resume_prepared
set out [file normalize $out];set hifm [file normalize $hifm]
set mapping [file normalize $mapping];set original_placed [file normalize $original_placed]
set root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $out]} {error "fresh output required"}
foreach {p sha} [list $original_placed db69d09687ad5404de2608788e5bbe0ebe9c8d3d6a1f3a47cf5768c2e73a80ab $mapping 47ce9881d1011ed509d6f6b66ea07a384cc53b3e5b9dd7c303f3016afdaaea53] {
 if {[lindex [exec sha256sum $p] 0] ne $sha} {error "unreviewed baseline/map: $p"}
}
set tools $hifm/firmware/acu-fpga/tools/vivado
foreach {p sha} [list $tools/timing/fc4_r11_qdma_pair_route.tcl 399ceb19356dc1b1f18385f478c6f2f90688b528be8d6356be8882608c5bf0f6 $tools/fc4_static_shift_opt.tcl ee71e5c6e93c01625ee1d04adb72a071a8e3bf10a61109bbc7640bd22a9e4fca $tools/fc4_acc_alignment_opt.tcl cbfa2edfbab1e2bbb2d46efc679af13d843768f3210ac5ac018b4897a3088e74] {
 if {[lindex [exec sha256sum $p] 0] ne $sha} {error "unreviewed HIFM method: $p"}
}
set f [open [file join [file dirname $mapping] census.dict]];set census [string trim [read $f]];close $f
if {[dict get $census routed_sha256] ne "73da824520526c6c84bce553e1de8d17cf2e5a7c90936bbd84e066674b5ccae1" ||
    [dict get $census eligible]!=2961 || [dict get $census rejected]!=1 || [dict get $census groups]!=215 ||
    [dict get $census classes] ne {CPM 2320 PREFETCH_PAYLOAD 577 DMA_KEEP 64} ||
    abs([dict get $census target_input_setup]-0.325)>0.001 || abs([dict get $census target_output_setup]-1.397)>0.001} {error "unreviewed census/budgets"}
set f [open $mapping];set ualink_confirmed_names {};set classes {}
while {[gets $f line]>=0} {
 lassign [split $line \t] name src bel
 set kind INVALID
 if {[regexp {/qdma_[01]_wrapper_i/} $name]} {set kind CPM}
 if {[regexp {^ualink_hifm_optical_i/control/inst/control/prefetch/read_word_reg\[([0-9]+)\]$} $name -> bit] && $bit<577} {set kind PREFETCH_PAYLOAD}
 if {[regexp {^ualink_hifm_optical_i/control/inst/control/prefetch/reader/m_axis_read_data_tkeep_reg_reg\[([0-9]+)\]$} $name -> bit] && $bit<64} {set kind DMA_KEEP}
 if {$kind eq "INVALID" || [dict exists $ualink_confirmed_names $name] || ![regexp {^SLICE_X[0-9]+Y[0-9]+$} $src] || ![regexp {^[A-H]FF2?$} $bel]} {error "unexpected capture row $line"}
 dict set ualink_confirmed_names $name 1;dict incr classes $kind
}
close $f
if {[dict size $ualink_confirmed_names]!=2961 || $classes ne {CPM 2320 PREFETCH_PAYLOAD 577 DMA_KEEP 64}} {error "capture scope mismatch"}
file mkdir $out
set_param general.maxThreads 8
if {$resume_prepared ne ""} {
 set resume_prepared [file normalize $resume_prepared]
 if {[lindex [exec sha256sum $resume_prepared] 0] ne "c6ab56a85b5adab4e482c1129168d2e82ae0a1f1c4e2ce9fa2c70a9b76f5df45"} {error "unreviewed prepared checkpoint"}
 file copy $resume_prepared $out/prepared_placed.dcp
} else {
open_checkpoint $original_placed
source $root/scripts/ma_x3_optical_constraints.tcl
place_design -unplace
source $tools/fc4_static_shift_opt.tcl
# Produce a real placed starting point after the static-only conversion. The HIFM
# algorithm performs its own unplace/place after choosing current-case targets.
place_design
write_checkpoint $out/prepared_placed.dcp
close_design
}
set f [open $tools/timing/fc4_r11_qdma_pair_route.tcl];set method [read $f];close $f
proc replace_once {text old new} {
 set at [string first $old $text]
 if {$at<0 || [string first $old $text [expr {$at+[string length $old]}]]>=0} {error "HIFM adapter source shape changed"}
 return [string replace $text $at [expr {$at+[string length $old]-1}] $new]
}
# Input validation only: whitelist freshly audited captures and use this case's
# frozen census. Placement selection, legal checks, clocks and route are unchanged.
set method [replace_once $method {![regexp {/qdma_[01]_wrapper_i/} $name]} {![dict exists $ualink_confirmed_names $name]}]
set method [replace_once $method {$n!=2320 || [dict size $groups]!=168} {$n!=2961 || [dict size $groups]!=215}]
set f [open $out/method-receipt.txt w]
puts $f "SOURCE=HIFM/firmware/acu-fpga/tools/vivado/timing/fc4_r11_qdma_pair_route.tcl SHA256=399ceb19356dc1b1f18385f478c6f2f90688b528be8d6356be8882608c5bf0f6"
puts $f "ADAPTATION=endpoint_validation_and_actual_census_only ALGORITHM=UNCHANGED CLOCKS=UNCHANGED RTL=UNCHANGED"
puts $f "INSTANTIATED_METHOD_SHA256=[lindex [exec sha256sum << $method] 0]"
puts $f "BASELINE=$census"
close $f
set argv [list $out/prepared_placed.dcp $mapping];set argc 2
cd $out
eval $method
# Verify all targeted assignments after physical optimization and route as well.
set f [open $out/chosen.tsv];set checked 0
while {[gets $f line]>=0} {
 lassign [split $line \t] name expected
 set c [get_cells -quiet [list $name]]
 if {[llength $c]!=1 || "[get_property LOC $c]/[lindex [split [get_property BEL $c] .] end]" ne $expected} {error "lost post-route capture assignment $name"}
 incr checked
}
close $f
if {$checked!=2961 || ![report_route_status -boolean_check ROUTED_FULLY]} {error "post-route assignment/routing check failed"}
report_timing -delay_type min -max_paths 20 -file $out/hold.rpt
report_timing -delay_type max -max_paths 20 -file $out/setup.rpt
set wns [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set whs [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
set f [open $out/result.txt w]
puts $f "SCOPE=whole_control_APP_QUIESCENT_not_full_Core_DDR_loop_or_board"
puts $f "CAPTURE_ASSIGNMENTS_VERIFIED=$checked FULLY_ROUTED=1"
puts $f "SETUP=$wns HOLD=$whs"
puts $f "TIMING_ACCEPTANCE=[expr {$wns>=0 && $whs>=0 ? {SETUP_HOLD_PASS_NOT_FULL_SIGNOFF} : {FAIL}}]"
puts $f "NO_NEW_USER_DRC_CDC_WAIVERS=1 EXTERNAL_ASYNC_GPIO_FIRST_STAGE_EXCEPTIONS=4"
close $f
close_design
puts "UALINK_HIFM_METHOD_PAIR_REPAIR_COMPLETE setup=$wns hold=$whs"
