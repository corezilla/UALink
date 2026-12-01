# Read-only reset topology audit of a routed C11 probe checkpoint.
if {$argc!=2} {error "usage: <routed-dcp> <fresh-report-directory>"}
set dcp [file normalize [lindex $argv 0]]
set out [file normalize [lindex $argv 1]]
if {[file exists $out]} {error "audit output already exists"}
file mkdir $out
open_checkpoint $dcp
set fd [open [file join $out reset_topology.txt] w]
foreach {prefix clock} {
    dut/wr_reset frame_write dut/rd_reset frame_read
    dut/fifo_wr_reset_sync frame_write dut/fifo_rd_reset_sync frame_read
} {
    set regs [get_cells -hier -filter [format {NAME =~ %s/* && ASYNC_REG == TRUE} $prefix]]
    if {[llength $regs]!=3} {error "expected three ASYNC_REG stages in $prefix, found $regs"}
    foreach cell [lsort $regs] {
        set clocks [get_clocks -of_objects [get_pins -of_objects $cell -filter {REF_PIN_NAME == C}]]
        puts $fd "REG $cell ASYNC_REG=[get_property ASYNC_REG $cell] CLOCK=$clocks LOC=[get_property LOC $cell]"
        if {[llength $clocks]!=1 || [lindex $clocks 0] ne $clock} {error "wrong reset clock in $cell"}
    }
}
foreach {pin prefix} {
    dut/descriptors/rst dut/fifo_wr_reset_sync/
    dut/releases/rst dut/fifo_rd_reset_sync/
} {
    set target [get_pins -quiet $pin]
    if {[llength $target]!=1} {error "missing expected FIFO reset pin $pin"}
    set starts [all_fanin -flat -startpoints_only -to $target]
    set drivers [get_cells -of_objects $starts]
    puts $fd "FIFO_RESET $pin STARTPOINTS=$starts CELLS=$drivers"
    set expected [format {%ssyncstages_ff_reg[2]} $prefix]
    if {[llength $starts]!=1 || [llength $drivers]!=1 || [lindex $drivers 0] ne $expected} {error "FIFO reset is not driven by its synchronous reset chain: $pin"}
}
puts $fd "RESET_TOPOLOGY_PASS: local XPM chains only; no whole-system RDC signoff"
close $fd
close_design
puts "FRAME_CDC_RESET_AUDIT_PASS"
