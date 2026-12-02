# Whole actual control design (CPM/NoC/DDR/native optical); app streams quiescent.
# No fabricated standard Core and no claim of DDR loop/postsim/board acceptance.
if {$argc!=3} {error "usage: <control-project.xpr> <frozen-HIFM> <fresh-output>"}
lassign $argv project hifm out
set hifm [file normalize $hifm];set out [file normalize $out]
set root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
set board_root [file normalize [file join [file dirname $project] ../..]]
set manifest $board_root/optical_sources.sha256
set f [open $manifest];set rows [split [read $f] \n];close $f
foreach row $rows {
 if {[string trim $row] eq ""} {continue}
 if {![regexp {^([a-f0-9]{64}) (.+)$} $row -> sha key]} {error "invalid source receipt"}
 foreach {prefix base} [list UALink $root HIFM $hifm BUILD $board_root] {
  if {[string first "${prefix}/" $key]==0} {
   set p [file join $base [string range $key [expr {[string length $prefix]+1}] end]]
   if {[lindex [exec sha256sum $p] 0] ne $sha} {error "source changed after BD generation: $key"}
  }
 }
}
file copy $manifest $out/optical_sources.sha256
file copy $board_root/binding.txt $out/binding.txt
open_project $project
set_param general.maxThreads 8
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "whole control synthesis failed"}
open_run synth_1
source $root/scripts/ma_x3_optical_constraints.tcl
write_checkpoint $out/synth_constrained.dcp
report_drc -file $out/synth_drc.rpt
report_utilization -hierarchical -file $out/synth_utilization.rpt
opt_design
place_design
write_checkpoint $out/placed.dcp
report_timing_summary -delay_type min_max -report_unconstrained -file $out/placed_timing.rpt
route_design
write_checkpoint $out/routed.dcp
report_route_status -file $out/route_status.rpt
report_timing_summary -delay_type min_max -report_unconstrained -file $out/timing.rpt
report_clock_interaction -file $out/clock_interaction.rpt
report_cdc -details -file $out/cdc.rpt
report_drc -file $out/drc.rpt
report_utilization -hierarchical -file $out/utilization.rpt
set f [open $out/scope.txt w]
puts $f "SCOPE=whole_HIFM_control_plus_native_optical_APP_QUIESCENT not_DDR_loop_or_standard_Core"
set git_commit UNAVAILABLE_SOURCE_SNAPSHOT_ONLY
catch {set git_commit [exec git -C $root rev-parse HEAD]}
puts $f "GIT_REV_AT_RUN=$git_commit SOURCE_SNAPSHOT=optical_sources.sha256 INVESTIGATIVE_CONTROL_INCREMENT_NOT_RELEASE"
puts $f "POSTSIM=NOT_RUN BOARD=NOT_RUN STA_ACCEPTANCE=REVIEW_REPORTS_NOT_AUTOMATIC"
close $f
close_project
puts WHOLE_OPTICAL_CONTROL_IMPLEMENTATION_FINISHED_REQUIRES_REPORT_REVIEW
