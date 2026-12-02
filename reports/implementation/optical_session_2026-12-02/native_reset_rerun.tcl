set base /home/a7048/ualink-c27-20261202-r3
set out $base/native-r4
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
open_project /home/a7048/ualink-c26-20261202/native-r3/project/ualink_phy_cosim.xpr
save_project_as optical_reset_cosim $out/project -force
remove_files [get_files -all -quiet *ualink_frame_cdc.sv]
add_files -norecurse $base/rtl/platform/ualink_frame_cdc.sv
set_property top ualink_mrmac_phy_tb [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
close_sim
set log $out/project/optical_reset_cosim.sim/sim_1/behav/xsim/simulate.log
file copy $log $out/simulate.log
set f [open $log];set data [read $f];close $f
if {[regexp {Input port 'wr_en' has unknown|Fatal:|Error:|ERROR:|Test FAILED|AXI4 (read|write) error} $data]} {error "native regression failed"}
if {![regexp {PASS MRMAC_PHY_PORTS tx=52 tx_good=51 rx=52 rx_good=51 checked_bytes=5629 crc_errors=([0-9]+)} $data match errors] || $errors<1} {error "native byte evidence incomplete"}
close_project
puts C27_FRAME_RESET_NATIVE_MAC_GTM_FAST_REGRESSION_PASS_NOT_SESSION_OR_BOARD
