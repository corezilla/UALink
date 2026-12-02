# C33 physical-scope adapter; actual placement algorithm stays in frozen HIFM.
if {$argc!=4} {error "usage: <frozen-HIFM> <r1-placed.dcp> <audited-map.tsv> <fresh-output>"}
lassign $argv hifm placed mapping out
set hifm [file normalize $hifm];set placed [file normalize $placed]
set mapping [file normalize $mapping];set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
set method_file $hifm/firmware/acu-fpga/tools/vivado/timing/fc4_r11_qdma_pair_route.tcl
foreach {p sha} [list $placed 9a1e6c54c60324227d1ffb929f96e61f64bdfde2fde35483b0a10e023f02f062 $mapping f44e8d1e090574de53dc102bc9a2cf9fb3d9455d7d53e0b7952b539d0a8a1497 $method_file 399ceb19356dc1b1f18385f478c6f2f90688b528be8d6356be8882608c5bf0f6] {
 if {[lindex [exec sha256sum $p] 0] ne $sha} {error "unreviewed C33 physical input $p"}
}
set f [open [file join [file dirname $mapping] census.dict]];set census [string trim [read $f]];close $f
if {[dict get $census routed_sha256] ne "52bb3d591d9dac9045840ac720d1186a9f1b938759bd5e64f2f62a451fa3059e" ||
    [dict get $census eligible]!=641 || [dict get $census rejected]!=0 || [dict get $census groups]!=47 ||
    [dict get $census classes] ne {PREFETCH_PAYLOAD 577 DMA_KEEP 64} ||
    abs([dict get $census target_input_setup]-5.910)>0.001 || abs([dict get $census target_output_setup]-3.986)>0.001} {error "unreviewed C33 census"}
set f [open $mapping];set c33_names {};set classes {}
while {[gets $f line]>=0} {
 lassign [split $line \t] name src bel
 set kind INVALID
 if {[regexp {^dut/tx_engine/prefetch/read_word_reg\[([0-9]+)\]$} $name -> bit] && $bit<577} {set kind PREFETCH_PAYLOAD}
 if {[regexp {^dut/tx_engine/prefetch/reader/m_axis_read_data_tkeep_reg_reg\[([0-9]+)\]$} $name -> bit] && $bit<64} {set kind DMA_KEEP}
 if {$kind eq "INVALID" || [dict exists $c33_names $name] || ![regexp {^SLICE_X[0-9]+Y[0-9]+$} $src] || ![regexp {^[A-H]FF2?$} $bel]} {error "unexpected C33 row $line"}
 dict set c33_names $name 1;dict incr classes $kind
}
close $f
if {[dict size $c33_names]!=641 || $classes ne {PREFETCH_PAYLOAD 577 DMA_KEEP 64}} {error "incomplete C33 scope"}
set f [open $method_file];set method [read $f];close $f
foreach {old new} {
 {![regexp {/qdma_[01]_wrapper_i/} $name]} {![dict exists $c33_names $name]}
 {$n!=2320 || [dict size $groups]!=168} {$n!=641 || [dict size $groups]!=47}
} {
 set at [string first $old $method]
 if {$at<0 || [string first $old $method [expr {$at+[string length $old]}]]>=0} {error "HIFM method shape changed"}
 set method [string replace $method $at [expr {$at+[string length $old]-1}] $new]
}
file mkdir $out
set f [open $out/method-receipt.txt w]
puts $f "HIFM_METHOD_SHA256=399ceb19356dc1b1f18385f478c6f2f90688b528be8d6356be8882608c5bf0f6 ALGORITHM_UNCHANGED=1"
puts $f "INSTANTIATED_METHOD_SHA256=[lindex [exec sha256sum << $method] 0]"
puts $f "ADAPTED=actual_endpoint_whitelist_and_census_only RTL_CLOCK_UNCERTAINTY=UNCHANGED"
puts $f "BASELINE=$census";close $f
set argv [list $placed $mapping];set argc 2
cd $out
eval $method
set f [open chosen.tsv];set checked 0;set captures {}
while {[gets $f row]>=0} {
 lassign [split $row \t] name expected
 set c [get_cells -quiet [list $name]]
 if {[llength $c]!=1 || ![get_property IS_LOC_FIXED $c] || ![get_property IS_BEL_FIXED $c] ||
     "[get_property LOC $c]/[lindex [split [get_property BEL $c] .] end]" ne $expected} {error "C33 lost capture placement $name"}
 lappend captures $c;incr checked
}
close $f
if {$checked!=641 || ![report_route_status -boolean_check ROUTED_FULLY]} {error "C33 route/assignment failed"}
report_timing -to [get_pins -of_objects $captures -filter {REF_PIN_NAME == D}] -delay_type max -max_paths 10 -file capture_input_setup.rpt
report_timing -from [get_pins -of_objects $captures -filter {REF_PIN_NAME == Q}] -delay_type max -max_paths 10 -file capture_output_setup.rpt
report_timing -delay_type min -max_paths 20 -file hold.rpt
report_timing -delay_type max -max_paths 20 -file setup.rpt
set f [open result.txt w]
puts $f "SCOPE=registered_DMA_bank_not_actual_NoC_MAC_CDC_board"
puts $f "CLOCK_NS=10.000 SETUP_HOLD_UNCERTAINTY_NS=0.100"
foreach type {max min} {puts $f "$type SLACK=[get_property SLACK [get_timing_paths -delay_type $type -max_paths 1]]"}
puts $f "CAPTURE_ASSIGNMENTS_VERIFIED=$checked FULLY_ROUTED=1"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum route.dcp] 0]"
close $f
close_design
puts C33_HIFM_PAIR_METHOD_COMPLETE_REQUIRES_REVIEW
