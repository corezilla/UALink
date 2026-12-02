# Read-only necessary integration checks. Passing is not physical sign-off.
if {$argc != 2} {error "usage: <prepared-project.xpr> <fresh-report-directory>"}
lassign $argv input out
set input [file normalize $input]
set out [file normalize $out]
if {![file isfile $input] || [file exists $out]} {error "existing project and fresh report directory required"}
file mkdir $out
open_project $input
set bd [get_files -quiet */fc4_noc_context.bd]
if {[llength $bd] != 1} {error "expected unique full platform BD"}
open_bd_design $bd
set fd [open [file join $out preflight.txt] w]
puts $fd "TOOL=[version -short] PROJECT=$input TOP=[get_property TOP [current_fileset]]"
puts $fd "SCOPE=necessary_integration_checks_only; SYNTH=NOT_STARTED ROUTE=NOT_STARTED"
set failures {}
foreach cell [lsort [get_bd_cells -hierarchical]] {
 puts $fd "CELL=$cell TYPE=[get_property TYPE $cell]"
}
# A source file/IP inventory alone cannot establish instantiated connectivity.
set ua_cells {}
foreach cell [get_bd_cells -quiet -hierarchical -filter {VLNV =~ *:module_ref:*}] {
 set ref [lindex [split [get_property VLNV $cell] :] 2]
 puts $fd "MODULE=$cell REF=$ref"
 if {[string match -nocase *ualink* $ref]} {lappend ua_cells $cell}
}
if {![llength $ua_cells]} {lappend failures "NO_UALINK_MODULE_IN_FULL_PLATFORM_BD"}
foreach {label pattern} {MRMAC *:mrmac:* GTM *:gtwiz_versal:*} {
 set cells [get_bd_cells -quiet -hierarchical -filter "VLNV =~ $pattern"]
 if {![llength $cells]} {lappend failures "NO_INSTANTIATED_$label"}
 foreach cell $cells {
  set connected 0
  foreach pin [get_bd_pins -quiet $cell/*] {
   if {[llength [get_bd_nets -quiet -of_objects $pin]]} {incr connected}
  }
  foreach pin [get_bd_intf_pins -quiet $cell/*] {
   if {[llength [get_bd_intf_nets -quiet -of_objects $pin]]} {incr connected}
  }
  puts $fd "$label=$cell CONNECTED_PINS_OR_INTERFACES=$connected"
  if {!$connected} {lappend failures "UNCONNECTED_$label"}
 }
}
puts $fd "FAILURES=$failures"
puts $fd "RESULT=[expr {[llength $failures] ? {BLOCKED_INCOMPLETE_TOP} : {NECESSARY_CHECKS_ONLY_REVIEW_REQUIRED}}]"
close $fd
close_project
if {[llength $failures]} {error "Full UALink implementation not launched: $failures"}
puts FULL_PLATFORM_PREFLIGHT_REQUIRES_BINDING_REVIEW
