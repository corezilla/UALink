# Actual HIFM CPM/PCIe + NoC/dual DDR + native MAC/GTM + active engineering DMA.
# Formal UALink2.0 DL/PL codec is absent; never manufacture a standard Core.
if {$argc!=5} {error "usage: <frozen-HIFM> <native-IP-dir> <vendor-exdes.sv> <fresh-output> <annotated-candidate-tag>"}
lassign $argv c37_hifm c37_ipdir c37_vendor c37_out c37_tag
foreach name {c37_hifm c37_ipdir c37_vendor c37_out} {set $name [file normalize [set $name]]}
set c37_root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $c37_out]} {error "fresh output required outside tagged checkout"}
if {[string first "${c37_root}/" $c37_out]==0 || $c37_root eq $c37_out} {error "output must not dirty tagged checkout"}
set c37_checker $c37_root/scripts/check_optical_build_inputs.py
set c37_pre [exec python3 $c37_checker --hifm $c37_hifm --tag $c37_tag]
file mkdir $c37_out
set f [open $c37_out/preflight.json w];puts $f $c37_pre;close $f
set argc 4;set argv [list $c37_hifm $c37_ipdir $c37_vendor $c37_out/board]
source $c37_root/scripts/ma_x3_optical_dma_bd.tcl
set hifm $c37_hifm;set root $c37_root;set out $c37_out/physical
file mkdir $out
set receipt [exec python3 $c37_checker --hifm $hifm --tag $c37_tag --board $c37_out/board --native-ip $c37_ipdir]
set f [open $out/verified_inputs.json w];puts $f $receipt;close $f
file copy $c37_out/board/dma_sources.sha256 $out/dma_sources.sha256
file copy $c37_out/board/binding.txt $out/binding.txt
set project $c37_out/board/base/base/project/ualink_hifm_control.xpr
open_project $project
set_param general.maxThreads 8
if {[get_property PART [current_project]] ne "xcvp1502-vsva2785-2MHP-e-S" || [get_property TOP [current_fileset]] ne "ualink_hifm_optical_wrapper"} {error "actual top/part differs"}
set f [open $out/project_sources.txt w]
foreach p [get_files -compile_order sources -used_in synthesis] {puts $f $p}
close $f
launch_runs synth_1 -jobs 4
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {error "whole active DDR synthesis failed"}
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
report_clocks -file $out/clocks.rpt
report_exceptions -file $out/exceptions.rpt
check_timing -verbose -file $out/check_timing.rpt
set f [open $out/result.txt w]
puts $f "SCOPE=WHOLE_HIFM_CPM_NOC_DUAL_DDR_NATIVE_OPTICAL_ACTIVE_ENGINEERING_DMA_NOT_STANDARD_CORE"
puts $f "CANDIDATE_TAG=$c37_tag INPUT_RECEIPT=$receipt"
puts $f "SETUP=[get_property SLACK [get_timing_paths -delay_type max -max_paths 1]] HOLD=[get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]"
puts $f "FULLY_ROUTED=[report_route_status -boolean_check ROUTED_FULLY]"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum $out/routed.dcp] 0]"
puts $f "ACCEPTANCE=REQUIRES_REPORT_REVIEW NO_CDC_RDC_BOARD_SDF_OR_STANDARD_CORE_PASS_CLAIM"
close $f
close_project
puts WHOLE_ACTIVE_OPTICAL_DMA_BUILD_FINISHED_REQUIRES_REVIEW
