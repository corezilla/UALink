# Actual donor Clocking Wizard, no config/model patches. Minimal warning/period reproduction.
if {$argc!=2} {error "usage: <real-axis-clock.xci> <fresh-output>"}
lassign $argv donor out
set out [file normalize $out]
set root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $out]} {error "fresh output required"}
create_project axis_clock_check $out/project -part xcvp1502-vsva2785-2MHP-e-S
import_ip -files $donor
set ip [get_ips mrmac_100g_gtm_axis_clk_wiz_0]
set ipfile [file normalize [get_property IP_FILE $ip]]
if {[string first "${out}/" $ipfile]!=0} {error "donor was not copied; refuse to mutate it"}
if {[get_property CONFIG.BANDWIDTH $ip] ne "LOW"} {error "expected unchanged LOW donor profile"}
generate_target all $ip
add_files -fileset sim_1 $root/verification/tb/ualink_axis_clock_tb.sv
set_property top ualink_axis_clock_tb [get_filesets sim_1]
set_property xsim.simulate.runtime {100 us} [get_filesets sim_1]
launch_simulation -mode behavioral
close_sim
set log $out/project/axis_clock_check.sim/sim_1/behav/xsim/simulate.log
file copy $log $out/simulate.log
set f [open $log];set data [read $f];close $f
if {[regexp {Fatal:|Error:|ERROR:} $data]} {error "actual clock reproduction failed"}
if {![string match {*PASS AXIS_CLOCK bandwidth=LOW fraction_model_warning_reproduced cycles=100 period_ps=2560 no_model_patch*} $data]} {error "actual clock period/state not verified"}
set f [open $out/source_receipt.txt w]
puts $f [exec sha256sum $donor $ipfile $root/verification/tb/ualink_axis_clock_tb.sv]
puts $f [exec sha256sum $::env(XILINX_VIVADO)/data/verilog/src/unisims/MMCME5.v]
close $f
close_project
puts ACTUAL_AXIS_CLOCK_PERIOD_AND_MODEL_WARNING_REPRODUCED
