# Read-only export probe from the actual complete-design DCP, never a new layout.
if {$argc!=4} {error "usage: <whole-DCP> <expected-sha256> <synth|route> <fresh-output>"}
lassign $argv input_dcp input_sha stage out
set input_dcp [file normalize $input_dcp];set out [file normalize $out]
if {![regexp {^[a-f0-9]{64}$} $input_sha] || [lindex [exec sha256sum $input_dcp] 0] ne $input_sha} {error "DCP identity mismatch"}
if {$stage ni {synth route} || [file exists $out]} {error "explicit stage and fresh output required"}
file mkdir $out
set_param general.maxThreads 4
open_checkpoint $input_dcp
set name ualink_hifm_optical_i/optical_dma/inst
set cell [get_cells -quiet [list $name]]
if {[llength $cell]!=1} {error "unique actual optical_dma PL boundary missing"}
set primitive_types {};set inside [get_cells -hier -filter "NAME =~ ${name}/*"]
set count 0
foreach c $inside {
 if {[get_property IS_BLACKBOX $c]} {error "unresolved blackbox inside candidate PL cut: $c"}
 if {[get_property IS_PRIMITIVE $c]} {
  set ref [get_property REF_NAME $c]
  if {[regexp {^(NOC_|DDRMC|CPM|PS|MRMAC|GTM|GTP|GTY|AIE)} $ref]} {error "hard IP unexpectedly inside candidate cut: $ref"}
  dict incr primitive_types $ref;incr count
 }
}
if {$count==0} {error "empty candidate cut"}
set f [open $out/ports.tsv w]
foreach pin [lsort [get_pins -of_objects $cell]] {puts $f "$pin\t[get_property DIRECTION $pin]"}
close $f
set f [open $out/scope.txt w]
puts $f "SOURCE_DCP=$input_dcp SHA256=$input_sha STAGE=$stage TOOL=[version -short]"
puts $f "CUT=$name PRIMITIVE_COUNT=$count TYPES=$primitive_types"
puts $f "SCOPE=ACTUAL_WHOLE_DESIGN_PL_SUBTREE_NOT_NOC_DDRMC_PCIE_NATIVE_MAC_OR_BOARD"
puts $f "FUNCTIONAL_SIMULATION=NOT_RUN TIMING_SIMULATION=NOT_RUN NO_TIMING_CHECKS_DISABLED=1"
close $f
write_verilog -cell $cell -mode funcsim -rename_top ualink_optical_dma_routed $out/functional.v
if {$stage eq "route"} {
 if {![report_route_status -boolean_check ROUTED_FULLY]} {error "complete fully-routed parent required for routed export"}
 write_verilog -cell $cell -mode timesim -sdf_anno false -rename_top ualink_optical_dma_routed $out/timing.v
 foreach corner {fast slow} {
  write_sdf -cell $cell -rename_top ualink_optical_dma_routed -process_corner $corner -mode timesim $out/$corner.sdf
 }
}
set f [open $out/artifacts.sha256 w]
foreach p [lsort [glob -nocomplain $out/*.v $out/*.sdf]] {puts $f "[lindex [exec sha256sum $p] 0] [file tail $p]"}
close $f
close_design
puts "PL_EXPORT_PROBE_COMPLETE stage=$stage SIMULATION_NOT_RUN"
