open_checkpoint /home/a7048/ualink-c39-20261203-r1/physical/route.dcp
set base ualink_hifm_optical_i/optical_dma
foreach path [list $base $base/inst] {
 set cell [get_cells -quiet [list $path]]
 if {[llength $cell]!=1} {error "missing actual boundary $path"}
 puts "BOUNDARY=$path REF=[get_property REF_NAME $cell] PINS=[llength [get_pins -of_objects $cell]]"
 foreach p [get_pins -of_objects $cell] {
  set n [get_property REF_PIN_NAME $p]
  if {[regexp {^(D\[(0|1|32|58)\]|tx_remaining_reg|app_tx_last|txmem_araddr\[0\]|clk|rst_n)$} $n]} {
   set net [get_nets -of_objects $p]
   puts "PIN=$p DIRECTION=[get_property DIRECTION $p] NET=$net"
   puts "LEAF_DRIVERS=[get_pins -leaf -of_objects $net -filter {DIRECTION == OUT}]"
  }
 }
}
set out /home/a7048/ualink-c39-20261203-r1/parent-cut-r1
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
write_verilog -cell [get_cells -quiet [list $base]] -mode funcsim -rename_top ualink_optical_dma_parent $out/functional.v
set f [open $out/ports.tsv w]
foreach p [lsort [get_pins -of_objects [get_cells -quiet [list $base]]]] {puts $f "$p\t[get_property DIRECTION $p]"}
close $f
close_design
puts READ_ONLY_PARENT_CUT_EXPORTED_NOT_SIMULATED
exit
