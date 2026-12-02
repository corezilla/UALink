# Actual HIFM platform reuse + UALink diagnostic CSR/read-DMA. No optical/Core yet.
# Usage: <frozen HIFM root> <fresh output>. Generates/validates BD, no implementation.
if {$argc!=2} {error "usage: <HIFM-root> <fresh-output>"}
lassign $argv hifm out
set hifm [file normalize $hifm];set out [file normalize $out]
set root [file normalize [file join [file dirname [info script]] ..]]
set fw [file join $hifm firmware acu-fpga]
if {[file exists $out] || [string trim [read [set fd [open [file join $hifm VERSION]]]]] ne "0.1.4"} {error "fresh output and reviewed HIFM 0.1.4 required"}
close $fd
set_param general.maxThreads 4
source $fw/constraints/fc4/ma_x3_provisional.tcl
source $fw/tools/vivado/fc4_core_noc.tcl
create_project ualink_hifm_control $out/project -part [dict get $fc4_board ordering_code]
set_property target_language Verilog [current_project]
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
set sources [list $fw/src/rtl/platform/vp1502/fc4_channel_init.v]
foreach f {axil_register.v axil_register_rd.v axil_register_wr.v axi_dma_rd.v} {lappend sources $fw/src/rtl/vendor/verilog-axi/$f}
lappend sources $root/rtl/platform/ualink_hifm_prefetch.sv $root/rtl/platform/ualink_hifm_control.sv $root/rtl/platform/ualink_hifm_control_bd.v
foreach f $sources {if {[file extension $f] eq ".sv"} {read_verilog -sv $f} else {read_verilog $f}}
set manifest [open $out/sources.sha256 w]
foreach f [concat $sources [list [info script]] [glob $fw/tools/vivado/fc4_*noc.tcl] [list $fw/constraints/fc4/ma_x3_provisional.tcl]] {
 set key $f
 if {[string first "${hifm}/" $f]==0} {set key HIFM/[string range $f [expr {[string length $hifm]+1}] end]}
 if {[string first "${root}/" $f]==0} {set key UALink/[string range $f [expr {[string length $root]+1}] end]}
 puts $manifest "[lindex [exec sha256sum $f] 0] $key"
}
close $manifest
set digest [lindex [exec sha256sum $out/sources.sha256] 0]
set build [string range $digest 0 15]
if {$build eq "0000000000000000"} {error "zero build fingerprint"}
create_bd_design ualink_hifm_control
fc4_add_cips cips $fc4_board
# Isolated UALink variant configuration. Preserve original conversion and bypass capability.
set cpm [get_property CONFIG.CPM_CONFIG [get_bd_cells cips]]
foreach i {0 1} {
 dict set cpm CPM_PCIE${i}_PF0_BAR2_QDMA_SIZE 1
 dict set cpm CPM_PCIE${i}_PF0_BAR2_QDMA_SCALE Megabytes
}
set_property CONFIG.CPM_CONFIG $cpm [get_bd_cells cips]
set actual [get_property CONFIG.CPM_CONFIG [get_bd_cells cips]]
foreach i {0 1} {
 foreach {key value} {PF0_BAR2_QDMA_SIZE 1 PF0_BAR2_QDMA_SCALE Megabytes PF0_PCIEBAR2AXIBAR_QDMA_2 0x0000020100000000} {
  if {[dict get $actual CPM_PCIE${i}_$key] ne $value} {error "BAR2 mismatch $i $key"}
 }
}
set boundary [fc4_add_cpm_memory_noc cips $fc4_board]
set_property -dict {CONFIG.NUM_SI 1 CONFIG.NUM_CLKS 2} [get_bd_cells c2]
set_property -dict {CONFIG.CATEGORY pl CONFIG.DATA_WIDTH 512 CONFIG.CONNECTIONS {MC_0 {read_bw {500} write_bw {0}}}} [fc4_bd_one interface c2/S00_AXI]
set_property CONFIG.ASSOCIATED_BUSIF {} [fc4_bd_one pin c2/aclk0]
set_property CONFIG.ASSOCIATED_BUSIF S00_AXI [fc4_bd_one pin c2/aclk1]
set clocks [fc4_connect_pl_clocks cips $boundary $fc4_board]
connect_bd_net [fc4_bd_one pin [dict get $clocks clk_m]] [fc4_bd_one pin c2/aclk1]
create_bd_cell -type module -reference ualink_hifm_control_bd control
set_property -dict [list CONFIG.BUILD_ID_HI [scan [string range $build 0 7] %x] CONFIG.BUILD_ID_LO [scan [string range $build 8 15] %x]] [get_bd_cells control]
connect_bd_net [fc4_bd_one pin [dict get $clocks clk_m]] [fc4_bd_one pin control/clk]
connect_bd_net [fc4_bd_one pin [dict get $clocks mgmt_reset_n]] [fc4_bd_one pin control/rst_n]
create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 host_access
set_property -dict {CONFIG.NUM_SI 1 CONFIG.NUM_MI 1} [get_bd_cells host_access]
connect_bd_net [fc4_bd_one pin [dict get $clocks clk_m]] [fc4_bd_one pin host_access/aclk]
connect_bd_net [fc4_bd_one pin [dict get $clocks mgmt_reset_n]] [fc4_bd_one pin host_access/aresetn]
foreach {from to} {cpm_noc/M00_AXI host_access/S00_AXI host_access/M00_AXI control/csr control/mem c2/S00_AXI} {
 connect_bd_intf_net [fc4_bd_one interface $from] [fc4_bd_one interface $to]
}
# Normal MM queues only. Unused bypass queues stall, never receive fabricated completion.
foreach {width value pins} {
 1 1 {dma0_qsts_out_rdy dma1_qsts_out_rdy dma0_tm_dsc_sts_rdy dma1_tm_dsc_sts_rdy dma0_mgmt_cpl_rdy dma1_mgmt_cpl_rdy dma0_st_rx_msg_tready dma1_st_rx_msg_tready}
 1 0 {dma0_c2h_byp_out_ready dma0_c2h_byp_in_mm_0_valid dma0_c2h_byp_in_mm_1_valid dma0_dsc_crdt_in_valid dma1_dsc_crdt_in_valid dma0_usr_irq_valid dma1_usr_irq_valid dma0_mgmt_req_vld dma1_mgmt_req_vld dma0_c2h_byp_in_mm_0_error dma0_c2h_byp_in_mm_0_no_dma dma0_c2h_byp_in_mm_0_mrkr_req dma0_c2h_byp_in_mm_0_sdi}
 3 0 {dma0_c2h_byp_in_mm_0_port_id}
 12 0 {dma0_c2h_byp_in_mm_0_qid dma0_c2h_byp_in_mm_0_func}
} {
 set cell [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant:1.1 dma_const_${width}_${value}]
 set_property -dict [list CONFIG.CONST_WIDTH $width CONFIG.CONST_VAL $value] $cell
 foreach pin $pins {connect_bd_net [fc4_bd_one pin $cell/dout] [fc4_bd_one pin cips/$pin]}
}
assign_bd_address -offset 0x800000000 -range 8G -target_address_space [get_bd_addr_spaces control/mem] [get_bd_addr_segs c2/DDR_MC_PORTS/DDR_LOW1] -force
foreach i {0 1} {
 set space [get_bd_addr_spaces cips/CPM_PCIE_NOC_$i]
 foreach {segment offset range} {c2/DDR_MC_PORTS/DDR_LOW1 0 8G c3/DDR_MC_PORTS/DDR_CH1 0x200000000 8G control/csr/reg0 0x20100004000 4K} {
  assign_bd_address -offset $offset -range $range -target_address_space $space [get_bd_addr_segs $segment] -force
 }
}
fc4_export_ddr_ports
foreach name {PCIE0_GT PCIE1_GT gt_refclk0 gt_refclk1} {fc4_external_interface cips/$name $name}
save_bd_design
validate_bd_design -force
set mhz_actual [get_property CONFIG.FREQ_HZ [get_bd_pins pl_clocks/clk_out2]]
if {abs($mhz_actual-100000000)>10000 || [get_property CONFIG.FREQ_HZ [get_bd_pins control/clk]]!=$mhz_actual || [get_property CONFIG.FREQ_HZ [get_bd_pins c2/aclk1]]!=$mhz_actual} {error "diagnostic/NoC PL read clock must inherit the real management clock"}
set f [open $out/binding.txt w]
puts $f "BUILD_ID=$build"
puts $f "BAR2_BYTES=1048576 BAR2_AXI=0x20100000000 CSR_OFFSET=0x4000 CSR_BYTES=4096"
puts $f "TX_HOST=0x1fc000000 TX_PL=0x9fc000000 TX_BYTES=33554432 RX_RESERVED_BYTES=33554432"
puts $f "CLK_M_HZ=[get_property CONFIG.FREQ_HZ [get_bd_pins control/clk]] NOC_PL_HZ=[get_property CONFIG.FREQ_HZ [get_bd_pins c2/aclk1]]"
foreach space [get_bd_addr_spaces] {foreach seg [get_bd_addr_segs -of_objects $space] {puts $f "$space $seg OFFSET=[get_property OFFSET $seg] RANGE=[get_property RANGE $seg]"}}
puts $f "SCOPE=HIFM_PLATFORM_PLUS_DIAGNOSTIC_CONTROL_AND_READ_DMA NOT_OPTICAL_OR_CORE SYNTH=NOT_RUN ROUTE=NOT_RUN"
close $f
set bd [get_files */ualink_hifm_control.bd]
set_property SYNTH_CHECKPOINT_MODE None $bd
generate_target all $bd
add_files -norecurse [make_wrapper -files $bd -top]
set_property top ualink_hifm_control_wrapper [current_fileset]
close_project
puts UALINK_HIFM_CONTROL_BD_VALIDATED_GENERATED_NOT_IMPLEMENTED
