# Exact-device evidence before board GT/MRMAC integration; no synthesis/signoff.
if {$argc!=1} {error "usage: <fresh-output-directory>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
create_project -in_memory -part xcvp1502-vsva2785-2MHP-e-S
set seed [open [file join $out pin_probe.v] w]
puts $seed {module pin_probe(input clk,d,output reg q);always @(posedge clk)q<=d;endmodule}
close $seed
read_verilog [file join $out pin_probe.v]
synth_design -top pin_probe -part xcvp1502-vsva2785-2MHP-e-S -mode out_of_context
set fd [open [file join $out pins.tsv] w]
puts $fd "pin\tpin_func\tbank\tsite"
foreach name {M8 M9 C5 D5 A6 B6 C7 D7 A8 B8 F6 G6 F8 G8 D9 E9 F10 G10 M37 M38 M33 L33 M32 M31 M36 L35 L32} {
 set p [get_package_pins -quiet $name]
 if {[llength $p]!=1} {error "missing package pin $name"}
 set values [list $name]
 foreach prop {PIN_FUNC BANK} {lappend values [get_property $prop $p]}
 lappend values [get_sites -quiet -of_objects $p]
 puts $fd [join $values \t]
}
close $fd
set fd [open [file join $out sites.tsv] w]
puts $fd "site\ttype\tclock_region"
foreach site [lsort [get_sites -filter {SITE_TYPE =~ *MRMAC* || SITE_TYPE =~ *GTM* || SITE_TYPE =~ *DCMAC*}]] {
 puts $fd [join [list $site [get_property SITE_TYPE $site] [get_clock_regions -of_objects $site]] \t]
}
close $fd
close_project
puts FULL_SYSTEM_PIN_PROBE_COMPLETE_NOT_SIGNOFF
