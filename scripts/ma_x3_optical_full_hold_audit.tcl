# Read-only C38 active-system census; no placement algorithm or exceptions.
# Extends the C30 census with the actual C34 DMA hierarchy, preserving rejects.
if {$argc!=2} {error "usage: <fully-routed.dcp> <fresh-output>"}
lassign $argv dcp out
set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
set_param general.maxThreads 8
open_checkpoint $dcp
if {![report_route_status -boolean_check ROUTED_FULLY]} {error "fully routed input required"}
set paths [get_timing_paths -delay_type min -slack_lesser_than 0 -max_paths 10000 -nworst 1]
if {[llength $paths]>=10000} {error "hold census hit path limit; cannot claim complete scope"}
set types {};set groups {};set eligible {};set rejected {};set rows {};set classes {}
foreach p $paths {
 set rp [get_pins [get_property STARTPOINT_PIN $p]]
 set ep [get_pins [get_property ENDPOINT_PIN $p]]
 set ram [get_cells -of_objects $rp];set ff [get_cells -of_objects $ep]
 set kind "[get_property REF_NAME $ram]->[get_property REF_NAME $ff]/[get_property REF_PIN_NAME $ep]"
 dict incr types $kind
 set same [expr {[get_property LOC $ram] eq [get_property LOC $ff]}]
 set class OTHER
 if {[regexp {/qdma_[01]_wrapper_i/} $ff]} {set class CPM}
 foreach {prefix label} {
  ualink_hifm_optical_i/control/inst/control/prefetch CONTROL
  ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch OPTICAL_DMA
 } {
  if {[string match "${prefix}/payload_reg_*" $ram] && [string match "${prefix}/read_word_reg*" $ff]} {set class ${label}_PAYLOAD}
  if {[string match "${prefix}/reader/out_fifo_tkeep_reg_*" $ram] && [string match "${prefix}/reader/m_axis_read_data_tkeep_reg_reg*" $ff]} {set class ${label}_KEEP}
 }
 foreach direction {tx rx} {
  set prefix ualink_hifm_optical_i/optical/inst/platform/session/${direction}_queue
  set pattern [format {^%s/m_axis_pipe_reg_reg\[0\]\[([0-9]+)\]$} $prefix]
  if {[string match "${prefix}/mem_reg_*" $ram] && [regexp $pattern $ff -> bit] && $bit<433} {set class [string toupper ${direction}]_QUEUE}
 }
 if {[get_property REF_NAME $ram] eq "RAMD32" && [get_property REF_NAME $ff] eq "FDRE" && [get_property REF_PIN_NAME $ep] eq "D" && $same && $class ne "OTHER"} {
  lappend eligible $p;dict incr classes $class
  dict lappend groups [get_property LOC $ram] [get_property NAME $ff]
  lappend rows "[get_property NAME $ff]\t[get_property LOC $ram]\t[lindex [split [get_property BEL $ff] .] end]"
 } else {lappend rejected [list [get_property NAME $ram] [get_property NAME $ff] $kind $same]}
}
set input_setup NA;set output_setup NA
if {[llength $eligible]} {
 set eps [get_pins [get_property ENDPOINT_PIN $eligible]]
 set input_setup [get_property SLACK [get_timing_paths -to $eps -delay_type max -max_paths 1]]
 set cells [get_cells -of_objects $eps]
 set output_setup [get_property SLACK [get_timing_paths -from [get_pins -of_objects $cells -filter {REF_PIN_NAME == Q}] -delay_type max -max_paths 1]]
}
set census [dict create routed_sha256 [lindex [exec sha256sum $dcp] 0] failed_endpoints [llength $paths] eligible [llength $eligible] rejected [llength $rejected] groups [dict size $groups] classes $classes types $types target_input_setup $input_setup target_output_setup $output_setup]
set f [open $out/census.dict w];puts $f $census;close $f
set f [open $out/capture-map.tsv w];puts $f [join [lsort -ascii $rows] \n];close $f
set f [open $out/rejected.tsv w];foreach p $rejected {puts $f [join $p \t]};close $f
report_timing -delay_type min -max_paths 20 -nworst 1 -file $out/hold.rpt
report_timing -delay_type max -max_paths 10 -file $out/setup.rpt
puts "UALINK_WHOLE_ACTIVE_HOLD_CENSUS=$census"
close_design
