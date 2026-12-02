# Test the production native-port wrapper using actual prepared Narrow MAC/GTM.
if {$argc<2 || $argc>3} {error "usage: <prepared-example.xpr> <fresh-output> ?full|fast?"}
lassign $argv original out mode
if {$mode eq ""} {set mode full}
set out [file normalize $out]
if {$mode ni {full fast} || [file exists $out]} {error "fresh output and full|fast mode required"}
set root [file normalize [file join [file dirname [info script]] ..]]
file mkdir $out
open_project $original
set ip [get_ips mrmac_100g_gtm]
foreach {property value} {CONFIG.MRMAC_PRESET_C0 {1x100GE CAUI-4 Narrow} CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MRMAC_DATA_PATH_INTERFACE_PORT0_C0 {Independent 384b Non-Segmented}} {
 if {[get_property $property $ip] ne $value} {error "unexpected native profile $property"}
}
set vendor_source [get_files -all -quiet */imports/mrmac_100g_gtm_exdes.sv]
set vendor_tb [get_files -all -quiet */imports/mrmac_100g_gtm_exdes_tb.v]
if {[llength $vendor_source]!=1 || [llength $vendor_tb]!=1} {error "unique original vendor source/testbench required"}
save_project_as ualink_phy_cosim [file join $out project]
exec python3 [file join $root scripts/prepare_mrmac_phy.py] $vendor_source [file join $out generated_phy]
exec python3 [file join $root scripts/prepare_mrmac_phy_cosim.py] $vendor_tb [file join $out ualink_mrmac_phy_tb.sv]
add_files -norecurse [file join $out generated_phy ualink_mrmac_phy.sv]
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
foreach source {rtl/platform/ualink_frame_cdc.sv rtl/platform/ualink_mrmac_keep_codec.sv rtl/platform/ualink_mrmac_debug_datapath.sv verification/tb/ualink_native_mrmac_client.sv} {
 add_files -fileset sim_1 [file join $root $source]
}
add_files -fileset sim_1 [file join $out ualink_mrmac_phy_tb.sv]
set simset [get_filesets sim_1]
set_property top ualink_mrmac_phy_tb $simset
set_property xsim.elaborate.mt_level 8 $simset
set defs {}
foreach d [get_property verilog_define $simset] {if {![string match SIM_SPEED_UP* $d]} {lappend defs $d}}
if {$mode eq "fast"} {lappend defs SIM_SPEED_UP}
set_property verilog_define $defs $simset
set_property xsim.simulate.runtime {3 ms} $simset
launch_simulation -simset sim_1 -mode behavioral
close_sim
set logs [glob -nocomplain [file join $out project *.sim sim_1 behav xsim simulate.log]]
if {[llength $logs]!=1} {error "unique native simulation log required"}
set f [open [lindex $logs 0]];set data [read $f];close $f
if {[regexp {Input port 'wr_en' has unknown|Fatal:|Error:|ERROR:|Test FAILED|AXI4 (read|write) error} $data]} {error "native production port cosim failed"}
if {![regexp {PASS MRMAC_PHY_PORTS tx=52 tx_good=51 rx=52 rx_good=51 checked_bytes=5629 crc_errors=([0-9]+)} $data match errors] || $errors<1} {error "native port byte/MAC evidence incomplete"}
close_project
puts "MRMAC_PHY_NATIVE_PORT_COSIM_VERIFIED mode=$mode board_and_ULINK_codec_NOT_SIGNED_OFF"
