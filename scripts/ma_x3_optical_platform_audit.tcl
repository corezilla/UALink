# Read-only actual BD and native-IP audit, never infer connectivity from a draft diagram.
if {$argc!=2} {error "usage: <project.xpr> <fresh-receipt>"}
lassign $argv project receipt
if {[file exists $receipt]} {error "fresh receipt required"}
open_project $project
open_bd_design [get_files */ualink_hifm_optical.bd]
proc op_one {objects what} {if {[llength $objects]!=1} {error "unique $what required"};return [lindex $objects 0]}
set clk [get_property CONFIG.FREQ_HZ [get_bd_pins pl_clocks/clk_out2]]
foreach p {control/clk optical/clk c2/aclk1 host_access/aclk} {if {[get_property CONFIG.FREQ_HZ [get_bd_pins $p]]!=$clk} {error "clock mismatch $p"}}
if {abs($clk-100000000)>10000} {error "unreviewed management frequency"}
set count 0
foreach {from to} {cpm_noc/M00_AXI host_access/S00_AXI host_access/M00_AXI control/csr host_access/M01_AXI optical/uopt host_access/M02_AXI optical/mac host_access/M03_AXI optical/gt control/mem c2/S00_AXI} {
 set n1 [op_one [get_bd_intf_nets -of_objects [get_bd_intf_pins $from]] $from]
 set n2 [op_one [get_bd_intf_nets -of_objects [get_bd_intf_pins $to]] $to]
 if {$n1 ne $n2} {error "disconnected interfaces $from $to"};incr count
}
set cpm [get_property CONFIG.CPM_CONFIG [get_bd_cells cips]]
foreach i {0 1} {
 foreach {key value} {PF0_BAR2_QDMA_SIZE 1 PF0_BAR2_QDMA_SCALE Megabytes PF0_PCIEBAR2AXIBAR_QDMA_2 0x0000020100000000} {if {[dict get $cpm CPM_PCIE${i}_$key] ne $value} {error "CPM BAR2 mismatch"}}

}
set hi [get_property CONFIG.BUILD_ID_HI [get_bd_cells optical]]
set lo [get_property CONFIG.BUILD_ID_LO [get_bd_cells optical]]
foreach key {BUILD_ID_HI BUILD_ID_LO} {if {[get_property CONFIG.$key [get_bd_cells optical]] != [get_property CONFIG.$key [get_bd_cells control]]} {error "image fingerprint mismatch"}}
if {$hi==0 && $lo==0} {error "zero image fingerprint"}
set mac [get_ips mrmac_100g_gtm]
foreach {p v} {CONFIG.MRMAC_PRESET_C0 {1x100GE CAUI-4 Narrow} CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MRMAC_DATA_PATH_INTERFACE_PORT0_C0 {Independent 384b Non-Segmented}} {if {[get_property $p $mac] ne $v} {error "unreviewed native MAC profile $p"}}
set axis [get_ips mrmac_100g_gtm_axis_clk_wiz_0]
if {![get_property CONFIG.USE_LOCKED $axis] || [get_property CONFIG.BANDWIDTH $axis] ne "LOW" || abs([get_property CONFIG.PRIM_IN_FREQ $axis]-100.0)>0.001 || abs([lindex [split [get_property CONFIG.CLKOUT_REQUESTED_OUT_FREQUENCY $axis] ,] 0]-390.625)>0.001} {error "unreviewed axis Clock Wizard configuration"}
foreach p {fiber100_rxp fiber100_rxn fiber100_txp fiber100_txn PRESENT LOS LPMODE Fiber_RST} {op_one [get_bd_ports -quiet $p] $p}
op_one [get_bd_intf_ports fiber100_refclk] fiber100_refclk
set root [file normalize [file join [file dirname [info script]] ..]]
set mapping [exec python3 $root/scripts/check_optical_bd.py [get_files */ualink_hifm_optical.bd]]
set f [open $receipt w]
puts $f $mapping
puts $f "ACTUAL_BD_OPTICAL_MANAGEMENT_AUDIT=PASS AXI_CONNECTIONS=$count CLK_M_HZ=$clk"
puts $f [format "BUILD_ID=%08x%08x" $hi $lo]
puts $f "BOTH_CPM_BAR2=1MiB UDBG=0x4000 UOPT=0x5000 MAC=0x10000 GT=0x40000"
puts $f "NATIVE=actual_MAC_GTM_ClockWizard APP=QUIESCENT NOT_DDR_LOOP_CORE_BOARD_OR_STA"
close $f
close_project
