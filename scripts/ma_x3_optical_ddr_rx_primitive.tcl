# Read real routed C32 DUT, inspect actual BRAMs and export supported functional model.
# This does not export SDF or claim whole-system/postroute timing simulation.
if {$argc!=2} {error "usage: <routed-C32.dcp> <fresh-output>"}
lassign $argv dcp out
set dcp [file normalize $dcp];set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
if {[lindex [exec sha256sum $dcp] 0] ne "d3b3e44dbcb20615445871f732b2c7f086f96320a393ef4c8fdb483630a41e48"} {error "unreviewed C32 routed checkpoint"}
file mkdir $out
open_checkpoint $dcp
if {![report_route_status -boolean_check ROUTED_FULLY]} {error "fully routed input required"}
set f [open $out/bram-attributes.txt w];set n36 0;set n18 0
foreach c [get_cells -hier -filter {NAME =~ dut/scratch_reg_bram* && (REF_NAME =~ RAMB36E5* || REF_NAME =~ RAMB18E5*)}] {
 set kind [get_property REF_NAME $c]
 if {[string match RAMB36E5* $kind]} {incr n36} elseif {[string match RAMB18E5* $kind]} {incr n18} else {error "unexpected scratch cell $c $kind"}
 if {[string match RAMB36E5* $kind] && [get_property BWE_MODE_B $c] ne "PARITY_INTERLEAVED"} {error "WEBWE8 cannot be ignored for this actual mode"}
 puts $f "CELL=$c REF=$kind LOC=[get_property LOC $c]"
 foreach p {READ_WIDTH_A READ_WIDTH_B WRITE_WIDTH_A WRITE_WIDTH_B BWE_MODE_B WRITE_MODE_A WRITE_MODE_B DOA_REG DOB_REG} {
  if {$p in [list_property $c]} {puts $f "$p=[get_property $p $c]"}
 }
}
close $f
if {$n36!=5 || $n18!=1} {error "actual scratch count changed: $n36/$n18"}
set dut [get_cells -quiet dut]
if {[llength $dut]!=1} {error "original DUT boundary missing"}
write_verilog -cell $dut -mode funcsim -rename_top ualink_optical_ddr_rx_mapped_core $out/ualink_optical_ddr_rx_mapped.v
write_verilog -mode funcsim $out/registered_probe.v
set f [open $out/export.txt w]
puts $f "SCOPE=C32_DUT_CELL_FUNCTIONAL_PRIMITIVES_NOT_SDF_BOARD_OR_SYSTEM"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum $dcp] 0]"
puts $f "NETLIST_SHA256=[lindex [exec sha256sum $out/ualink_optical_ddr_rx_mapped.v] 0]"
puts $f "PARENT_NETLIST_SHA256=[lindex [exec sha256sum $out/registered_probe.v] 0]"
puts $f "BRAM36=$n36 BRAM18=$n18 RTL_ALIAS_INTERNAL_CHECKS=NOT_INCLUDED_IN_MAPPED_MODE"
close $f
close_design
puts C32_REAL_PRIMITIVE_FUNCTIONAL_NETLIST_EXPORTED
