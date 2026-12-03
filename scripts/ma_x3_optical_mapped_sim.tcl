# BEGIN_LOG_CHECK
proc mapped_log_check {data variant} {
 if {[regexp {Error:|ERROR:|Error!|Timing Violation} $data]} {error "unexpected simulation error"}
 if {$variant eq "positive"} {
  if {[regexp {Fatal:} $data] || ![string match {*PASS OPTICAL_MAPPED_FUNCTIONAL*6116_checked_bytes NOT_SDF*} $data]} {error "mapped functional test failed"}
 } elseif {$variant eq "negative"} {
  if {[regexp -all {Fatal:} $data]!=1 || ![string match {*Fatal: RX independent byte/padding mismatch*} $data] || [string match {*PASS OPTICAL_MAPPED_FUNCTIONAL*} $data]} {error "golden-reference negative did not fail exactly as expected"}
 } else {error "invalid variant"}
}
# END_LOG_CHECK
# Final complete-design parent PL functional simulation; explicitly no SDF.
if {$argc!=7} {error "usage: <final-DCP> <expected-sha> <export-dir> <frozen-HIFM> <fresh-output> <candidate-tag> <positive|negative>"}
lassign $argv dcp sha export_dir hifm out tag variant
set dcp [file normalize $dcp];set out [file normalize $out]
set root [file normalize [file join [file dirname [info script]] ..]]
if {$variant ni {positive negative} || [file exists $out]} {error "explicit variant and fresh output required"}
if {$sha ne "8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8"} {error "only reviewed final C39 DCP accepted"}
# Tag/source identity is also checked by the invoking shell; the original DCP is immutable.
set identity [exec python3 -c {import sys;sys.path.insert(0,sys.argv[1]);from check_optical_build_inputs import verify_release;print(verify_release(sys.argv[2],sys.argv[3]))} $root/scripts $root $tag]
if {[lindex [exec sha256sum $dcp] 0] ne $sha} {error "DCP changed"}
set export_dir [file normalize $export_dir]
set f [open $export_dir/scope.txt];set scope [read $f];close $f
if {![string match "*SHA256=$sha STAGE=route*" $scope] ||
 ![string match {*CUT=ualink_hifm_optical_i/optical_dma PRIMITIVE_COUNT=*} $scope]} {error "closed parent cut from exact routed DCP required"}
set f [open $export_dir/artifacts.sha256];set hashes [split [read $f] \n];close $f
set netlist_sha ""
foreach row $hashes {
 if {[string trim $row] eq ""} {continue}
 lassign $row digest filename
 if {$filename ni {functional.v timing.v fast.sdf slow.sdf} || [lindex [exec sha256sum $export_dir/$filename] 0] ne $digest} {error "export artifact changed"}
 if {$filename eq "functional.v"} {set netlist_sha $digest}
}
if {$netlist_sha eq ""} {error "no functional artifact receipt"}
file mkdir $out
file copy $export_dir/functional.v $out/functional.v
file copy $export_dir/scope.txt $out/source-scope.txt
file copy $export_dir/artifacts.sha256 $out/source-artifacts.sha256
set args [list python3 $root/scripts/prepare_optical_mapped_tb.py $out/tb.sv --build-id 88a641249468923e --hifm-root $hifm]
if {$variant eq "negative"} {lappend args --negative}
set derived [exec {*}$args]
set f [open $out/fixture.json w];puts $f $derived;close $f
create_project optical_mapped $out/project -part xcvp1502-vsva2785-2MHP-e-S
read_verilog $out/functional.v
add_files -fileset sim_1 $out/tb.sv
set_property top ualink_optical_dma_mapped_tb [get_filesets sim_1]
set_property xsim.elaborate.mt_level 4 [get_filesets sim_1]
set_property xsim.simulate.runtime {1 ms} [get_filesets sim_1]
launch_simulation -mode behavioral
close_sim
set logs [glob $out/project/*.sim/sim_1/behav/xsim/simulate.log]
if {[llength $logs]!=1} {error "unique XSim log required"}
file copy [lindex $logs 0] $out/simulation.log
set f [open $out/simulation.log];set data [read $f];close $f
mapped_log_check $data $variant
set f [open $out/result.txt w]
puts $f "SOURCE_DCP_SHA256=$sha SOURCE_METHOD_TAG=ualink-optical-hold-c39-20261203 BENCH_TAG=$tag BENCH_COMMIT=$identity"
puts $f "NETLIST_SHA256=$netlist_sha VARIANT=$variant FUNCTIONAL_ACCEPTANCE=EXPECTED_RESULT_OBSERVED SDF_ANNOTATION=NOT_RUN"
puts $f "SCOPE=ACTUAL_FINAL_PARENT_PL_EXPLICIT_DDR_APP_MODEL_NOT_NATIVE_MAC_NOC_HOST_BOARD_OR_STANDARD_CORE"
close $f
close_project
puts "MAPPED_FUNCTIONAL_EXPECTED_RESULT variant=$variant NO_SDF_TIMING_PASS_CLAIM"
