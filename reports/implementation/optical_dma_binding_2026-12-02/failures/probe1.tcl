open_project /home/a7048/ualink-c34-20261202-r1/board-r1/base/base/project/ualink_hifm_control.xpr
open_bd_design [get_files */ualink_hifm_optical.bd]
puts "SPACES=[get_bd_addr_spaces optical_dma/*]"
foreach space [get_bd_addr_spaces optical_dma/*] {
 puts "SPACE=$space CURRENT=[get_bd_addr_segs -of_objects $space] ADDRESSABLE=[get_bd_addr_segs -addressables -of_objects $space]"
}
foreach seg [get_bd_addr_segs c2/DDR_MC_PORTS/*] {puts "DDR_SEG=$seg"}
puts "SHARED_PROP=[list_property [get_bd_cells c2] CONFIG.*SHAR*]"
close_project
