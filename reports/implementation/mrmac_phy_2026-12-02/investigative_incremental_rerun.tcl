# Investigative incremental rerun of C26 same native model/project, updated ports.
set base /home/a7048/ualink-c26-20261202
set project $base/native-r3/project/ualink_phy_cosim.xpr
set out $base/native-r5
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
set old_log $base/native-r3/project/ualink_phy_cosim.sim/sim_1/behav/xsim/simulate.log
file copy $old_log $out/before_core_reset_fix.log
open_project $project
set source /home/a7048/ualink-full-system-20261202-c23-r4/optical-example/mrmac_100g_gtm_ex/imports/mrmac_100g_gtm_exdes.sv
set tb /home/a7048/ualink-full-system-20261202-c23-r4/optical-example/mrmac_100g_gtm_ex/imports/mrmac_100g_gtm_exdes_tb.v
exec python3 $base/scripts/prepare_mrmac_phy.py $source $out/generated_phy
exec python3 $base/scripts/prepare_mrmac_phy_cosim.py $tb $out/ualink_mrmac_phy_tb.sv
remove_files [get_files -all -quiet *ualink_mrmac_phy.sv]
remove_files [get_files -all -quiet *ualink_mrmac_phy_tb.sv]
add_files -norecurse $out/generated_phy/ualink_mrmac_phy.sv
add_files -fileset sim_1 $out/ualink_mrmac_phy_tb.sv
set_property top ualink_mrmac_phy_tb [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
close_sim
file copy $old_log $out/simulate.log
set f [open $out/simulate.log];set data [read $f];close $f
if {[regexp {Input port 'wr_en' has unknown|Fatal:|Error:|ERROR:|Test FAILED|AXI4 (read|write) error} $data]} {error "native port rerun failed"}
if {![regexp {PASS MRMAC_PHY_PORTS tx=52 tx_good=51 rx=52 rx_good=51 checked_bytes=5629 crc_errors=([0-9]+)} $data match errors] || $errors<1} {error "native port byte/MAC evidence incomplete"}
close_project
puts MRMAC_PHY_NATIVE_PORT_COSIM_VERIFIED_INCREMENTAL_FAST_NOT_BOARD
