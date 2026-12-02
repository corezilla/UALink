# Increment C28 actual HIFM BD with native optical management/session. No DDR engine/Core.
if {$argc!=4} {error "usage: <frozen-HIFM> <native-IP-directory> <vendor-exdes.sv> <fresh-output>"}
lassign $argv c30_hifm c30_ipdir c30_vendor c30_out
foreach name {c30_hifm c30_ipdir c30_vendor c30_out} {set $name [file normalize [set $name]]}
set c30_root [file normalize [file join [file dirname [info script]] ..]]
if {![file isfile $c30_vendor] || ![file isdirectory $c30_ipdir]} {error "existing original vendor source and native IP directory required before generation"}
if {[file exists $c30_out]} {error "fresh output required"}
set argc 2;set argv [list $c30_hifm $c30_out/base]
source $c30_root/scripts/ma_x3_hifm_control_bd.tcl
set out $c30_out;set root $c30_root;set hifm $c30_hifm
open_project $out/base/project/ualink_hifm_control.xpr
set old_bd [get_files */ualink_hifm_control.bd];open_bd_design $old_bd
# C28's BD name collides with its diagnostic RTL module during top synthesis.
# Recreate only the UALink integration design under a unique name, not the sources.
write_bd_tcl -force $out/exported_base_bd.tcl
set f [open $out/exported_base_bd.tcl];set bd_text [read $f];close $f
set needle {set design_name ualink_hifm_control}
if {[regexp -all -line {^set design_name ualink_hifm_control$} $bd_text]!=1} {error "unexpected exported C28 design name"}
set bd_text [string map [list $needle {set design_name ualink_hifm_optical}] $bd_text]
set f [open $out/renamed_base_bd.tcl w];puts -nonewline $f $bd_text;close $f
close_bd_design [current_bd_design]
remove_files [get_files */hdl/ualink_hifm_control_wrapper.v]
remove_files $old_bd
source $out/renamed_base_bd.tcl
set bd [get_files */ualink_hifm_optical.bd]
exec python3 $root/scripts/prepare_optical_phy.py $c30_vendor $out/generated_phy
set new_sources [list $out/generated_phy/ualink_mrmac_phy.sv $fw/src/rtl/vendor/verilog-axis/axis_fifo.v]
foreach f {ualink_frame_cdc.sv ualink_mrmac_keep_codec.sv ualink_mrmac_debug_datapath.sv ualink_optical_session.sv ualink_axil_fullword.sv ualink_optical_control.sv ualink_optical_platform.sv ualink_optical_platform_bd.v} {lappend new_sources $root/rtl/platform/$f}
foreach f $new_sources {if {[file extension $f] eq ".sv"} {read_verilog -sv $f} else {read_verilog $f}}
set original_xcis {}
foreach {name sha} {
 mrmac_100g_gtm 2ea123218af3c06fe10eac288eb32eaa757192a8d19658175eb8a91c16087b37
 mrmac_100g_gtm_gtwiz_versal 35282ab535dc15ed65503744b99984d4b9a8499188abc84836967320b27e3b6e
 mrmac_100g_gtm_axis_clk_wiz_0 b8a0cc865dbd04567ac8228a17760a02335feea8a86e37df47aa56475a12b3db
} {
 set donor $c30_ipdir/$name/$name.xci
 if {[lindex [exec sha256sum $donor] 0] ne $sha} {error "native donor fingerprint mismatch $name"}
 import_ip -files $donor
 if {[string first "${out}/" [file normalize [get_property IP_FILE [get_ips $name]]]]!=0} {error "native donor was not copied"}
 lappend original_xcis $donor
}
set_property CONFIG.USE_LOCKED true [get_ips mrmac_100g_gtm_axis_clk_wiz_0]
set f [open $out/optical_sources.sha256 w]
puts $f [exec cat $out/base/sources.sha256]
foreach p [concat $new_sources $original_xcis [list [info script] $root/scripts/prepare_mrmac_phy.py $root/scripts/prepare_optical_phy.py $out/renamed_base_bd.tcl]] {
 set key $p
 foreach {prefix label} [list $out BUILD $root UALink $hifm HIFM $c30_ipdir DONOR_IP] {if {[string first "${prefix}/" $p]==0} {set key $label/[string range $p [expr {[string length $prefix]+1}] end];break}}
 puts $f "[lindex [exec sha256sum $p] 0] $key"
}
close $f
set build [string range [lindex [exec sha256sum $out/optical_sources.sha256] 0] 0 15]
set ids [list CONFIG.BUILD_ID_HI [scan [string range $build 0 7] %x] CONFIG.BUILD_ID_LO [scan [string range $build 8 15] %x]]
create_bd_cell -type module -reference ualink_optical_platform_bd optical
set_property -dict $ids [get_bd_cells optical]
set_property -dict $ids [get_bd_cells control]
set_property CONFIG.NUM_MI 4 [get_bd_cells host_access]
foreach {from to} {host_access/M01_AXI optical/uopt host_access/M02_AXI optical/mac host_access/M03_AXI optical/gt} {connect_bd_intf_net [fc4_bd_one interface $from] [fc4_bd_one interface $to]}
connect_bd_net [fc4_bd_one pin pl_clocks/clk_out2] [fc4_bd_one pin optical/clk]
connect_bd_net [fc4_bd_one pin [dict get $clocks mgmt_reset_n]] [fc4_bd_one pin optical/rst_n]
# Until the subsequent real DDR engine batch, explicitly quiescent, not a fake flow.
foreach {name width pins} {
 optical_zero1 1 {app_tx_valid app_tx_last app_rx_ready}
 optical_zero384 384 {app_tx_data}
 optical_zero48 48 {app_tx_keep}
} {
 create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 $name
 set_property -dict [list CONFIG.CONST_WIDTH $width CONFIG.CONST_VAL 0] [get_bd_cells $name]
 foreach p $pins {connect_bd_net [fc4_bd_one pin $name/dout] [fc4_bd_one pin optical/$p]}
}
fc4_external_interface optical/fiber100_refclk fiber100_refclk
foreach p {fiber100_rxp fiber100_rxn fiber100_txp fiber100_txn PRESENT LOS LPMODE Fiber_RST} {fc4_external_pin optical/$p $p}
foreach i {0 1} {
 set space [get_bd_addr_spaces cips/CPM_PCIE_NOC_$i]
 foreach {segment offset range} {optical/uopt/reg0 0x20100005000 4K optical/mac/reg0 0x20100010000 64K optical/gt/reg0 0x20100040000 256K} {
  assign_bd_address -offset $offset -range $range -target_address_space $space [get_bd_addr_segs $segment] -force
 }
}
save_bd_design
validate_bd_design -force
set hz [get_property CONFIG.FREQ_HZ [get_bd_pins pl_clocks/clk_out2]]
foreach p {optical/clk control/clk c2/aclk1} {if {[get_property CONFIG.FREQ_HZ [get_bd_pins $p]]!=$hz} {error "optical/HIFM management frequency mismatch $p"}}
set f [open $out/binding.txt w]
puts $f "BUILD_ID=$build CLK_M_HZ=$hz"
puts $f "BAR2_BYTES=1048576 UDBG=0x4000 UOPT=0x5000 MAC=0x10000 GT=0x40000"
puts $f "NATIVE_PROFILE=100G_4x25_NRZ_FEC_OFF GT_LR0=25.78125 REF_MHZ=156.25 MRMAC_SITE=X0Y3 GT_TARGET=X0Y9"
foreach space [get_bd_addr_spaces] {foreach seg [get_bd_addr_segs -of_objects $space] {puts $f "$space $seg OFFSET=[get_property OFFSET $seg] RANGE=[get_property RANGE $seg]"}}
puts $f "SCOPE=HIFM_PLATFORM_PLUS_DIAGNOSTIC_AND_OPTICAL_CONTROL APP_QUIESCENT NOT_DDR_LOOP_OR_STANDARD_CORE SYNTH=NOT_RUN ROUTE=NOT_RUN"
close $f
set_property SYNTH_CHECKPOINT_MODE None $bd
generate_target all [get_ips {mrmac_100g_gtm mrmac_100g_gtm_gtwiz_versal mrmac_100g_gtm_axis_clk_wiz_0}]
generate_target all $bd
# Original wrapper is updated in place by make_wrapper.
set wrappers [make_wrapper -files $bd -top];add_files -norecurse $wrappers
set_property top ualink_hifm_optical_wrapper [current_fileset]
update_compile_order -fileset sources_1
close_project
puts OPTICAL_PLATFORM_ACTUAL_HIFM_BD_GENERATED_NOT_IMPLEMENTED
