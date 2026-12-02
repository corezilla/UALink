# Asynchronous board levels, only the first XPM capture is excluded from timing.
# Never exclude a data bus or the second/third synchronizer stage.
set optical_async_count 0
foreach p {PRESENT[0] PRESENT[1] LOS[0] LOS[1]} {
 set port [get_ports -quiet $p]
 if {[llength $port]!=1} {error "missing asynchronous board port $p"}
 set sinks [all_fanout -flat -endpoints_only -from $port]
 if {[llength $sinks]!=1} {error "raw board level must feed exactly one first-stage D: $p -> $sinks"}
 set pin [lindex $sinks 0];set cell [get_cells -of_objects $pin]
 if {[get_property REF_PIN_NAME $pin] ne "D" || ![get_property ASYNC_REG $cell] ||
     ![regexp {/(present_sync|los_sync)/syncstages_ff_reg\[0\]\[[01]\]$} $cell]} {error "unexpected asynchronous capture: $p -> $pin"}
 set_false_path -from $port -to $pin
 incr optical_async_count
 puts "UALINK_ASYNC_GPIO_FIRST_STAGE_ONLY $p $pin"
}
if {$optical_async_count!=4} {error "expected four raw asynchronous inputs"}
