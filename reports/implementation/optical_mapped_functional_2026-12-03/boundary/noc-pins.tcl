open_checkpoint /home/a7048/ualink-c39-20261203-r1/physical/route.dcp
set c [get_cells -quiet ualink_hifm_optical_i/c2]
if {[llength $c]!=1} {error "actual c2 missing"}
foreach p [get_pins -of_objects $c] {
 set n [get_property REF_PIN_NAME $p]
 if {[regexp {S0[12]_AXI_(araddr|arid|arsize|arburst|arlock|arcache|arprot|awlen|awid|awsize|awburst|awlock|awcache|awprot|wstrb)} $n]} {
  set net [get_nets -of_objects $p]
  set drivers [get_pins -leaf -of_objects $net -filter {DIRECTION == OUT}]
  puts "NOC_PIN=$p NET=$net DRIVERS=$drivers"
  foreach driver $drivers {set dc [get_cells -of_objects $driver];puts "DRIVER_REF=[get_property REF_NAME $dc]"}
 }
}
close_design
exit
