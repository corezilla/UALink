# Post-synthesis actual HIFM constraints with explicit UALink hierarchy/port extension.
# Caller sets hifm to the frozen 0.1.4 root; original file is never modified.
set original $hifm/firmware/acu-fpga/tools/vivado/fc4_noc_context_constraints.tcl
if {[lindex [exec sha256sum $original] 0] ne "17dd8e7af458b94690d8f4de5847e310d9fd48ff91af7e78c8d97eb24d5c0f86"} {error "unreviewed HIFM constraint source"}
set f [open $original];set text [read $f];close $f
# Exactly two source adaptations; package mapping, clock generation/uncertainty unchanged.
set old {fc4_noc_context_i/pl_clocks/inst/clock_primitive_inst}
set new {ualink_hifm_optical_i/pl_clocks/inst/clock_primitive_inst}
if {[llength [regexp -all -inline $old $text]]!=1} {error "HIFM hierarchy shape changed"}
set text [string map [list $old $new] $text]
set old {^(PCIE[01]_GT_|gt_refclk[01]_|c[23]_(ddr4_|sys_clk_))}
set new {^(PCIE[01]_GT_|gt_refclk[01]_|c[23]_(ddr4_|sys_clk_)|fiber100_(refclk_|rx[ pn]|tx[ pn])|PRESENT\[|LOS\[|LPMODE\[|Fiber_RST\[)}
# Remove readability spaces inside p/n alternatives; regexp matches only these actual port names.
set new [string map {{[ pn]} {[pn]}} $new]
if {[string first $old $text]<0} {error "HIFM external-port whitelist shape changed"}
set text [string map [list $old $new] $text]
# [info script] in the reused source must resolve its existing DDR-pin file.
set text [string map [list {[file dirname [file normalize [info script]]]} [list [file dirname $original]]] $text]
eval $text
set optical_seen {}
foreach {name package} {
 fiber100_rxn[0] C5 fiber100_rxp[0] D5 fiber100_rxn[1] A6 fiber100_rxp[1] B6
 fiber100_rxn[2] C7 fiber100_rxp[2] D7 fiber100_rxn[3] A8 fiber100_rxp[3] B8
 fiber100_txn[0] F6 fiber100_txp[0] G6 fiber100_txn[1] F8 fiber100_txp[1] G8
 fiber100_txn[2] D9 fiber100_txp[2] E9 fiber100_txn[3] F10 fiber100_txp[3] G10
 fiber100_refclk_clk_n M8 fiber100_refclk_clk_p M9
 PRESENT[1] N32 LOS[1] M32 PRESENT[0] M36 LOS[0] L35
 Fiber_RST[0] N37 LPMODE[0] M38 Fiber_RST[1] M33 LPMODE[1] L33
} {
 set p [get_ports -quiet $name]
 if {[llength $p]!=1} {error "optical port missing/ambiguous $name"}
 set_property PACKAGE_PIN $package $p
 dict set optical_seen $name $package
 if {[regexp {^(PRESENT|LOS|Fiber_RST|LPMODE)\[} $name]} {set_property IOSTANDARD LVCMOS12 $p}
}
if {[dict size $optical_seen]!=26} {error "expected all 26 optical pins"}
puts "UALINK_OPTICAL_PIN_BINDINGS=26 original_HIFM_DDR_pins=260 no_added_user_DRC_CDC_waivers"
# This is the real board reference clock (profile assumption 156.25 MHz), not a
# substitute primary PL clock. The native example likewise defines it on its input.
set ref [get_ports fiber100_refclk_clk_p]
set existing [get_clocks -quiet -of_objects $ref]
if {[llength $existing]==0} {
 create_clock -name fiber100_refclk -period 6.400 -waveform {0 3.200} $ref
} elseif {[llength $existing]!=1 || abs([get_property PERIOD $existing]-6.4)>0.001} {error "conflicting real optical reference clock"}
set quad [get_cells -hier -filter {NAME =~ */phy/i_mrmac_100g_gtm_gtwiz_versal/inst/intf_quad_map_inst/quad_top_inst/gt_quad_base_0_inst/inst/quad_inst}]
set buffer [get_cells -hier -filter {NAME =~ */phy/mrmac_100g_gtm_IBUFDS_GTE5_REFCLK0}]
if {[llength $quad]!=1 || [llength $buffer]!=1} {error "unique actual native GT quad/reference primitive required"}
set_property LOC GTM_QUAD_X0Y9 $quad
set_property LOC GTM_REFCLK_X0Y18 $buffer
puts "UALINK_REAL_REFCLK_NS=6.400 GTM_QUAD=X0Y9 GTM_REFCLK=X0Y18"

source [file join [file dirname [file normalize [info script]]] ma_x3_optical_async_io.tcl]
