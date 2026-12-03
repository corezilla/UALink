open_checkpoint /home/a7048/ualink-c37-20261202-r1/build/physical/routed.dcp
set root ualink_hifm_optical_i/optical/inst/platform/session
set parent [get_cells -quiet [list $root]]
if {[llength $parent]!=1} {error "no unique rebuilt session hierarchy"}
puts "SESSION_REBUILT_REF=[get_property REF_NAME $parent] PORT_COUNT=[llength [get_pins -of_objects $parent]]"
foreach scope {tx_reset rx_reset} {
 set cells [get_cells -hier -filter "NAME =~ ${root}/${scope}/* && IS_PRIMITIVE == 1"]
 set pins [get_pins -of_objects $cells -filter {REF_PIN_NAME == C}]
 set clocks [get_clocks -of_objects $pins]
 if {![llength $pins] || [llength $clocks]!=1} {error "cannot resolve actual reset clock $scope"}
 foreach c $clocks {puts "SESSION_SCOPE=$scope CLOCK=$c PERIOD=[get_property PERIOD $c] WAVEFORM=[get_property WAVEFORM $c]"}
}
set ff [get_cells -quiet [list $root/fault_reg]]
set pins [get_pins -of_objects $ff -filter {REF_PIN_NAME == C}]
set clocks [get_clocks -of_objects $pins]
if {![llength $pins] || [llength $clocks]!=1} {error "cannot resolve actual management clock"}
foreach c $clocks {puts "SESSION_SCOPE=APP CLOCK=$c PERIOD=[get_property PERIOD $c] WAVEFORM=[get_property WAVEFORM $c]"}
close_design
puts ACTUAL_SESSION_CLOCKS_RESOLVED_NOT_POSTSIM
exit
