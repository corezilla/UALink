set sha 8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8
set dcp /home/a7048/ualink-c39-20261203-r1/physical/route.dcp
if {[lindex [exec sha256sum $dcp] 0] ne $sha} {error "DCP changed"}
open_checkpoint $dcp
set f [open /home/a7048/ualink-c43-20261203-r1/reset-probe.tsv w]
foreach prefix {ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch} {
 set cells [get_cells -hier -filter "NAME =~ $prefix/state_reg* && REF_NAME == FDRE"]
 foreach c [lsort $cells] {
  set pin [get_pins [list $c/R]]
  set nets [get_nets -segments -of_objects $pin]
  set d [get_pins -leaf -of_objects $nets -filter {DIRECTION == OUT}]
  set dc [get_cells -of_objects $d]
  puts $f "$c\t$d\t[get_property REF_NAME $dc]\t[get_property INIT $dc]"
  puts $f "FANIN\t$c\t[lsort [all_fanin -flat -startpoints_only -to $pin]]"
 }
}
close $f
close_design
puts RESET_SCOPE_READ_ONLY_COMPLETE
exit
