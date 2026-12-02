# Read-only audit of the actual generated C28 BD. No regeneration, programming or implementation.
if {$argc!=2} {error "usage: <generated-project.xpr> <fresh-report>"}
lassign $argv project report
if {[file exists $report]} {error "fresh report required"}
open_project $project
open_bd_design [get_files */ualink_hifm_control.bd]
set f [open $report w]
set cpm [get_property CONFIG.CPM_CONFIG [get_bd_cells cips]]
foreach i {0 1} {
 foreach {suffix expected} {PF0_BAR2_QDMA_SIZE 1 PF0_BAR2_QDMA_SCALE Megabytes PF0_PCIEBAR2AXIBAR_QDMA_2 0x0000020100000000} {
  set actual [dict get $cpm CPM_PCIE${i}_$suffix]
  if {$actual ne $expected} {error "BAR configuration mismatch $i $suffix=$actual"}
  puts $f "CPM$i $suffix=$actual"
 }
 set space cips/CPM_PCIE_NOC_$i
 foreach {suffix offset range} {SEG_c2_DDR_LOW1 0 0x200000000 SEG_c3_DDR_CH1 0x200000000 0x200000000 SEG_control_reg0 0x20100004000 0x1000} {
  set seg [get_bd_addr_segs $space/$suffix]
  if {[llength $seg]!=1 || [get_property OFFSET $seg]!=$offset || [get_property RANGE $seg]!=$range} {error "address mismatch $space/$suffix"}
  puts $f "$space/$suffix OFFSET=[get_property OFFSET $seg] RANGE=[get_property RANGE $seg]"
 }
}
foreach {a b} {cpm_noc/M00_AXI host_access/S00_AXI host_access/M00_AXI control/csr control/mem c2/S00_AXI} {
 set n1 [get_bd_intf_nets -of_objects [get_bd_intf_pins $a]]
 set n2 [get_bd_intf_nets -of_objects [get_bd_intf_pins $b]]
 if {[llength $n1]!=1 || $n1 ne $n2} {error "interface not actually connected $a $b"}
 puts $f "CONNECTED $a $b $n1"
}
set actual [get_property CONFIG.FREQ_HZ [get_bd_pins pl_clocks/clk_out2]]
foreach pin {control/clk c2/aclk1 host_access/aclk} {
 if {[get_property CONFIG.FREQ_HZ [get_bd_pins $pin]]!=$actual} {error "clock mismatch $pin"}
 puts $f "$pin FREQ_HZ=$actual"
}
if {[get_property CONFIG.ASSOCIATED_BUSIF [get_bd_pins c2/aclk1]] ne "S00_AXI"} {error "NoC clock association mismatch"}
foreach suffix {HI LO} {puts $f "BUILD_ID_$suffix=[get_property CONFIG.BUILD_ID_$suffix [get_bd_cells control]]"}
puts $f "READ_DMA_PHYSICAL_BASE=[get_property OFFSET [get_bd_addr_segs control/mem/SEG_c2_DDR_LOW1]]"
if {[get_property OFFSET [get_bd_addr_segs control/mem/SEG_c2_DDR_LOW1]]!=0x800000000} {error "PL address mismatch"}
if {[llength [get_bd_cells -quiet -filter {NAME == core}]]} {error "unexpected original business instance"}
puts $f "SCOPE=REAL_BD_CONNECTIVITY_AND_CONFIGURATION_ONLY NOT_FULL_SYSTEM_STA_OR_BOARD"
close $f
close_project
puts HIFM_CONTROL_REAL_BD_AUDIT_PASS
