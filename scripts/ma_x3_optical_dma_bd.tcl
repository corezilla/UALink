# Increment the actual C30/HIFM platform with C33 active APP/DDR wiring only.
if {$argc!=4} {error "usage: <frozen-HIFM> <native-IP-directory> <vendor-exdes.sv> <fresh-output>"}
lassign $argv c34_hifm c34_ipdir c34_vendor c34_out
foreach name {c34_hifm c34_ipdir c34_vendor c34_out} {set $name [file normalize [set $name]]}
set c34_root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $c34_out]} {error "fresh output required"}
set argc 4;set argv [list $c34_hifm $c34_ipdir $c34_vendor $c34_out/base]
source $c34_root/scripts/ma_x3_optical_platform_bd.tcl
set root $c34_root;set out $c34_out;set hifm $c34_hifm
open_project $out/base/base/project/ualink_hifm_control.xpr
open_bd_design [get_files */ualink_hifm_optical.bd]
set additions {}
foreach n {fc4_fcp_writer.sv fc4_ram_stream.sv fc4_read_queue.sv fc4_axi_fence.sv} {lappend additions $hifm/firmware/acu-fpga/src/rtl/fc4/$n}
foreach n {ualink_optical_ddr_tx.sv ualink_optical_ddr_rx.sv ualink_optical_dma.sv ualink_optical_dma_bd.v} {lappend additions $root/rtl/platform/$n}
foreach p $additions {if {[file extension $p] eq ".sv"} {read_verilog -sv $p} else {read_verilog $p}}
update_compile_order -fileset sources_1
create_bd_cell -type module -reference ualink_optical_dma_bd optical_dma
# Remove only the quiescent-APP constants in this new integration variant.
foreach n {optical_zero1 optical_zero384 optical_zero48} {
 if {[llength [get_bd_cells -quiet $n]]!=1} {error "expected C30 quiescent constant $n"}
 delete_bd_objs [get_bd_cells $n]
}
foreach n {app_tx_valid app_tx_last app_tx_data app_tx_keep app_rx_ready} {
 set p [fc4_bd_one pin optical/$n]
 foreach net [get_bd_nets -quiet -of_objects $p] {disconnect_bd_net $net $p}
}
foreach n {optical_zero1_dout optical_zero384_dout optical_zero48_dout} {
 foreach net [get_bd_nets -quiet $n] {
  if {[llength [get_bd_pins -quiet -of_objects $net]] || [llength [get_bd_ports -quiet -of_objects $net]]} {error "unexpected retained quiescent net $net"}
  delete_bd_objs $net
 }
}
foreach bus {app_tx app_rx} {connect_bd_intf_net [fc4_bd_one interface optical/$bus] [fc4_bd_one interface optical_dma/$bus]}
foreach {from to} {optical/app_ready optical_dma/optical_ready optical/app_fault optical_dma/optical_fault} {connect_bd_net [fc4_bd_one pin $from] [fc4_bd_one pin $to]}
connect_bd_net [fc4_bd_one pin pl_clocks/clk_out2] [fc4_bd_one pin optical_dma/clk]
connect_bd_net [fc4_bd_one pin [dict get $clocks mgmt_reset_n]] [fc4_bd_one pin optical_dma/rst_n]
set_property CONFIG.NUM_MI 5 [get_bd_cells host_access]
connect_bd_intf_net [fc4_bd_one interface host_access/M04_AXI] [fc4_bd_one interface optical_dma/csr]
set_property CONFIG.NUM_SI 3 [get_bd_cells c2]
set_property CONFIG.ASSOCIATED_BUSIF {S00_AXI:S01_AXI:S02_AXI} [fc4_bd_one pin c2/aclk1]
foreach {port read_bw write_bw} {S00_AXI 500 0 S01_AXI 500 0 S02_AXI 10 500} {
 set_property -dict [list CONFIG.CATEGORY pl CONFIG.DATA_WIDTH 512 CONFIG.CONNECTIONS [format {MC_0 {read_bw {%d} write_bw {%d}}} $read_bw $write_bw]] [fc4_bd_one interface c2/$port]
}
foreach {from to} {optical_dma/txmem c2/S01_AXI optical_dma/rxmem c2/S02_AXI} {connect_bd_intf_net [fc4_bd_one interface $from] [fc4_bd_one interface $to]}
foreach n {txmem rxmem} {
 set available [get_bd_addr_segs -addressables -of_objects [get_bd_intf_pins optical_dma/$n]]
 if {[llength $available]!=1 || [lindex $available 0] ne "/c2/DDR_MC_PORTS/DDR_LOW1"} {error "actual DDR service not addressable from optical_dma/$n: $available"}
 assign_bd_address -offset 0x800000000 -range 8G -target_address_space [get_bd_addr_spaces optical_dma/$n] [get_bd_addr_segs c2/DDR_MC_PORTS/DDR_LOW1] -force
 set assigned [get_bd_addr_segs -of_objects [get_bd_addr_spaces optical_dma/$n]]
 if {[llength $assigned]!=1 || [get_property OFFSET $assigned]!=0x800000000 || [get_property RANGE $assigned]!=0x200000000} {error "DDR mapping was not actually created for optical_dma/$n"}
}
foreach i {0 1} {
 assign_bd_address -offset 0x20100006000 -range 4K -target_address_space [get_bd_addr_spaces cips/CPM_PCIE_NOC_$i] [get_bd_addr_segs optical_dma/csr/reg0] -force
}
set f [open $out/dma_sources.sha256 w]
puts $f [exec cat $out/base/optical_sources.sha256]
foreach p [concat $additions [list [info script] $root/scripts/check_optical_dma_bd.py]] {
 set key $p
 foreach {prefix label} [list $root UALink $hifm HIFM] {if {[string first "${prefix}/" $p]==0} {set key $label/[string range $p [expr {[string length $prefix]+1}] end];break}}
 puts $f "[lindex [exec sha256sum $p] 0] $key"
}
close $f
set build [string range [lindex [exec sha256sum $out/dma_sources.sha256] 0] 0 15]
if {$build eq "0000000000000000"} {error "nonzero actual build fingerprint required"}
set ids [list CONFIG.BUILD_ID_HI [scan [string range $build 0 7] %x] CONFIG.BUILD_ID_LO [scan [string range $build 8 15] %x]]
foreach n {control optical optical_dma} {set_property -dict $ids [get_bd_cells $n]}
save_bd_design
validate_bd_design -force
save_bd_design
set hz [get_property CONFIG.FREQ_HZ [get_bd_pins pl_clocks/clk_out2]]
foreach p {optical_dma/clk optical/clk control/clk c2/aclk1 host_access/aclk} {if {[get_property CONFIG.FREQ_HZ [get_bd_pins $p]]!=$hz} {error "actual DMA clock mismatch $p"}}
set bd [get_files */ualink_hifm_optical.bd]
set audit [exec python3 $root/scripts/check_optical_dma_bd.py $bd]
set f [open $out/binding.txt w]
puts $f "BUILD_ID=$build CLK_M_HZ=$hz"
puts $f "UDMA=0x6000 UDBG=0x4000 UOPT=0x5000 MAC=0x10000 GT=0x40000 BOTH_BAR2_BYTES=1048576"
puts $f "DDR_TX_HOST=0x1fc000000 PL=0x9fc000000 DDR_RX_HOST=0x1fe000000 PL=0x9fe000000 EACH_BYTES=33554432"
puts $f $audit
foreach space [get_bd_addr_spaces] {foreach seg [get_bd_addr_segs -of_objects $space] {puts $f "$space $seg OFFSET=[get_property OFFSET $seg] RANGE=[get_property RANGE $seg]"}}
puts $f "SCOPE=ACTUAL_HIFM_OPTICAL_DMA_BD NOT_HOST_NATIVE_DATA_LOOP_STANDARD_CORE_OR_STA"
close $f
set_property SYNTH_CHECKPOINT_MODE None $bd
generate_target all $bd
set wrappers [make_wrapper -files $bd -top];add_files -norecurse $wrappers
set_property top ualink_hifm_optical_wrapper [current_fileset]
update_compile_order -fileset sources_1
close_project
puts ACTUAL_HIFM_OPTICAL_DMA_BD_GENERATED_NOT_IMPLEMENTED
