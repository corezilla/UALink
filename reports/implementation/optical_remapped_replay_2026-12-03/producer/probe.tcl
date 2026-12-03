# Read-only new-DCP producer; original C40 exporter remains unchanged.
set original /home/a7048/ualink-c44-20261203-r1/source/scripts/ma_x3_optical_pl_export_probe.tcl
if {[lindex [exec sha256sum $original] 0] ne "7287fd94eae8097af6d7eff846dd17ce7d22aea44b32a0f3826a5a976697cc8f"} {error "export producer changed"}
set f [open $original];set body [read $f];close $f
set needle "\nclose_design\n"
set at [string first $needle $body]
if {$at<0 || [string first $needle $body [expr {$at+1}]]>=0} {error "export close boundary changed"}
set extra {
foreach corner {fast slow} {
 write_sdf -filter_cell $cell -mode timesim -process_corner $corner $out/$corner-filter.sdf
}
foreach prefix {ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine ualink_hifm_optical_i/optical_dma/inst/engine/tx_engine/prefetch} {
 for {set bit 0} {$bit<3} {incr bit} {
  set c [get_cells [list [format {%s/state_reg[%d]} $prefix $bit]]]
  set d [get_pins -leaf -of_objects [get_nets -segments -of_objects [get_pins [list $c/R]]] -filter {DIRECTION == OUT}]
  if {[llength $d]!=1 || [get_property REF_NAME [get_cells -of_objects $d]] ne "GND"} {error "new physical R not GND"}
 }
}
report_cdc -details -file $out/cdc-details.rpt
set f [open $out/filter-artifacts.sha256 w]
foreach corner {fast slow} {puts $f "[lindex [exec sha256sum $out/$corner-filter.sdf] 0] $corner-filter.sdf"}
close $f
}
set body [string replace $body $at [expr {$at+[string length $needle]-1}] "\n$extra\nclose_design\n"]
set argv [list /home/a7048/ualink-c44-20261203-r1/physical/route.dcp ae8b019fec98c51568687f6259e88499f6bb8f98531a4d06130d2c79751e6668 route /home/a7048/ualink-c45-20261203-r1/producer]
set argc 4
eval $body
