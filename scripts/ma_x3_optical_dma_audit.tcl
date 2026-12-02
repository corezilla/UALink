# Read-only audit of the actual generated C34 platform, including NoC/reset facts.
if {$argc!=2} {error "usage: <actual-project.xpr> <fresh-receipt>"}
lassign $argv project receipt
if {[file exists $receipt]} {error "fresh receipt required"}
open_project $project
open_bd_design [get_files */ualink_hifm_optical.bd]
proc dm_one {objects what} {if {[llength $objects]!=1} {error "unique $what required"};return [lindex $objects 0]}
proc dm_same {pins} {
 set net ""
 foreach p $pins {
  set actual [dm_one [get_bd_nets -of_objects [get_bd_pins $p]] $p]
  if {$net ne "" && $net ne $actual} {error "disconnected scalar group $pins"}
  set net $actual
 }
}
foreach c {cips cpm_noc c2 c3 pl_clocks host_reset optical control optical_dma host_access} {dm_one [get_bd_cells -quiet $c] $c}
if {[get_property CONFIG.NUM_SI [get_bd_cells c2]]!=3 || [get_property CONFIG.NUM_MI [get_bd_cells host_access]]!=5} {error "actual NoC/host fanout mismatch"}
set clock [get_property CONFIG.FREQ_HZ [get_bd_pins pl_clocks/clk_out2]]
if {abs($clock-100000000)>10000} {error "unexpected management frequency"}
foreach p {optical_dma/clk optical/clk control/clk c2/aclk1 host_access/aclk} {if {[get_property CONFIG.FREQ_HZ [get_bd_pins $p]]!=$clock} {error "clock metadata mismatch $p"}}
dm_same {pl_clocks/clk_out2 optical_dma/clk optical/clk control/clk c2/aclk1 host_access/aclk}
dm_same {host_reset/initialized optical_dma/rst_n optical/rst_n control/rst_n host_access/aresetn}
dm_same {optical/app_ready optical_dma/optical_ready}
dm_same {optical/app_fault optical_dma/optical_fault}
if {[get_property CONFIG.ASSOCIATED_BUSIF [get_bd_pins c2/aclk1]] ne "S00_AXI:S01_AXI:S02_AXI" || [get_property CONFIG.ASSOCIATED_BUSIF [get_bd_pins c2/aclk0]] ne ""} {error "NoC SI clock association mismatch"}
foreach {port rb wb source mode} {S00_AXI 500 0 control/mem READ_ONLY S01_AXI 500 0 optical_dma/txmem READ_ONLY S02_AXI 10 500 optical_dma/rxmem READ_WRITE} {
 set p [get_bd_intf_pins c2/$port]
 set connection [get_property CONFIG.CONNECTIONS $p]
 if {[get_property CONFIG.CATEGORY $p] ne "pl" || [get_property CONFIG.DATA_WIDTH $p]!=512 ||
     [dict size $connection]!=1 || ![dict exists $connection MC_0] ||
     [dict get $connection MC_0 read_bw]!=$rb || [dict get $connection MC_0 write_bw]!=$wb} {error "NoC source configuration mismatch $port"}
 if {[get_property CONFIG.READ_WRITE_MODE [get_bd_intf_pins $source]] ne $mode} {error "source operation mismatch $source"}
}
set cpm [get_property CONFIG.CPM_CONFIG [get_bd_cells cips]]
foreach i {0 1} {foreach {key value} {PF0_BAR2_QDMA_SIZE 1 PF0_BAR2_QDMA_SCALE Megabytes PF0_PCIEBAR2AXIBAR_QDMA_2 0x0000020100000000} {if {[dict get $cpm CPM_PCIE${i}_$key] ne $value} {error "actual BAR2 mismatch $i $key"}}}
foreach key {BUILD_ID_HI BUILD_ID_LO} {foreach n {optical control} {if {[get_property CONFIG.$key [get_bd_cells $n]] != [get_property CONFIG.$key [get_bd_cells optical_dma]]} {error "image identity mismatch $n"}}}
set root [file normalize [file join [file dirname [info script]] ..]]
set mapping [exec python3 $root/scripts/check_optical_dma_bd.py [get_files */ualink_hifm_optical.bd]]
set f [open $receipt w]
puts $f $mapping
puts $f "ACTUAL_DMA_BD_AUDIT=PASS CLOCK_HZ=$clock SI=3 HOST_MI=5 RESET=HIFM_HOST_INITIALIZED"
puts $f "NOC_CLOCK_ASSOCIATION=S00_AXI:S01_AXI:S02_AXI READ_ONLY=PROBE,TX READ_WRITE=RX_FENCE"
puts $f "SCOPE=BD_CONNECTIVITY_ADDRESS_CLOCK_RESET_ONLY NOT_NATIVE_DATA_HOST_STA_CDC_SDF_BOARD_OR_CORE"
close $f
close_project
puts ACTUAL_DMA_BD_READONLY_AUDIT_PASS
