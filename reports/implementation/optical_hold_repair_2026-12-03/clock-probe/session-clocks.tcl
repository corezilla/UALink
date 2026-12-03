open_checkpoint /home/a7048/ualink-c37-20261202-r1/build/physical/routed.dcp
set root ualink_hifm_optical_i/optical/inst/platform/session
foreach name {app_clk mac_tx_clk mac_rx_clk} {
 set pin [get_pins [list $root/$name]]
 puts "SESSION_CLOCK_PIN=$name NET=[get_nets -of_objects $pin]"
 foreach c [get_clocks -of_objects $pin] {puts "CLOCK=$c PERIOD=[get_property PERIOD $c] WAVEFORM=[get_property WAVEFORM $c]"}
}
close_design
exit
