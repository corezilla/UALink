open_project /home/a7048/ualink-c34-20261202-r1/board-r1/base/base/project/ualink_hifm_control.xpr
open_bd_design [get_files */ualink_hifm_optical.bd]
foreach {port rb wb} {S00_AXI 500 0 S01_AXI 500 0 S02_AXI 10 500} {
 set_property CONFIG.CONNECTIONS [format {MC_0 {read_bw {%d} write_bw {%d}}} $rb $wb] [get_bd_intf_pins c2/$port]
 puts "CANONICAL_$port=[get_property CONFIG.CONNECTIONS [get_bd_intf_pins c2/$port]]"
}
foreach n {txmem rxmem} {
 puts "CANONICAL_ADDRESSABLE_$n=[get_bd_addr_segs -addressables -of_objects [get_bd_intf_pins optical_dma/$n]]"
 assign_bd_address -offset 0x800000000 -range 8G -target_address_space [get_bd_addr_spaces optical_dma/$n] [get_bd_addr_segs c2/DDR_MC_PORTS/DDR_LOW1] -force
 puts "CANONICAL_MAPPED_$n=[get_bd_addr_segs -of_objects [get_bd_addr_spaces optical_dma/$n]]"
}
close_project
