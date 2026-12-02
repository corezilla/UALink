open_project /home/a7048/ualink-c34-20261202-r1/board-r1/base/base/project/ualink_hifm_control.xpr
open_bd_design [get_files */ualink_hifm_optical.bd]
foreach n {txmem rxmem} {puts "BEFORE_$n=[get_bd_addr_segs -addressables -of_objects [get_bd_intf_pins optical_dma/$n]]"}
validate_bd_design -force
foreach n {txmem rxmem} {
 puts "AFTER_$n=[get_bd_addr_segs -addressables -of_objects [get_bd_intf_pins optical_dma/$n]]"
 set result [assign_bd_address -offset 0x800000000 -range 8G -target_address_space [get_bd_addr_spaces optical_dma/$n] [get_bd_addr_segs c2/DDR_MC_PORTS/DDR_LOW1] -force]
 puts "ASSIGN_$n=$result MAPPED=[get_bd_addr_segs -of_objects [get_bd_addr_spaces optical_dma/$n]]"
}
# Investigative in-memory assignment only. No save or output generation.
close_project
