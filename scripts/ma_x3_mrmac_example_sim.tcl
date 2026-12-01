# Run the generated AMD loopback testbench only; no hardware access.
proc validate_loopback_log {data} {
    if {[regexp -nocase {Test FAILED|RX ALIGN FAILED|Counters not matched|AXI4 (read|write) error|Fatal:} $data]} {
        error "vendor loopback reported failure"
    }
    set counters [dict create]
    foreach metric {PACKETS GOOD_PACKETS BYTES GOOD_BYTES} {
        set pattern [format {STAT_TX_TOTAL_%s[ \t]*=[ \t]*([0-9]+),[ \t]*STAT_RX_TOTAL_%s[ \t]*=[ \t]*([0-9]+)} $metric $metric]
        if {![regexp $pattern $data match tx rx] || $tx<=0 || $rx<=0 || $tx!=$rx} {
            error "missing, zero or mismatched loopback counters: $metric"
        }
        dict set counters $metric $tx
    }
    # All traffic in this smoke must be good, not merely equal at both ends.
    if {[dict get $counters PACKETS] != [dict get $counters GOOD_PACKETS] || [dict get $counters BYTES] != [dict get $counters GOOD_BYTES]} {
        error "loopback contains non-good traffic"
    }
    foreach marker {{INFO  : Test PASS} {INFO : Test Completed Successfully}} {
        if {[string first $marker $data]<0} {error "vendor loopback completion missing: $marker"}
    }
}
if {$argc<1 || $argc>2} {error "usage: <generated-example-xpr> ?full|fast?"}
set mode full
if {$argc==2} {set mode [lindex $argv 1]}
if {$mode ni {full fast}} {error "mode must be full or fast"}
set project [file normalize [lindex $argv 0]]
if {![file isfile $project]} {error "example project does not exist"}
open_project $project
set_param general.maxThreads 1
set simset [get_filesets sim_1]
if {[get_property PART [current_project]] ne "xcvp1502-vsva2785-2MHP-e-S" || [get_property TOP $simset] ne "mrmac_100g_gtm_exdes_tb"} {
    error "expected exact VP1502 MRMAC example simulation project"
}
set simlog [file join [get_property DIRECTORY [current_project]] [get_property NAME [current_project]].sim sim_1 behav xsim simulate.log]
set_property xsim.elaborate.mt_level 8 $simset
if {[get_property xsim.elaborate.mt_level $simset] ne "8"} {error "xelab thread limit not applied"}
set defines {}
foreach value [get_property verilog_define $simset] {
    if {![string match SIM_SPEED_UP* $value]} {lappend defines $value}
}
if {$mode eq "fast"} {lappend defines SIM_SPEED_UP}
set_property verilog_define $defines $simset
puts "MRMAC_LOOPBACK_MODE=$mode DEFINES=[get_property verilog_define $simset]"
if {$mode eq "fast"} {
    set_property xsim.simulate.runtime {1 ms} $simset
} else {
    set_property xsim.simulate.runtime {3 ms} $simset
}
if {[file exists $simlog]} {file delete $simlog}
launch_simulation -simset sim_1 -mode behavioral
close_sim
set fd [open $simlog r]
set data [read $fd]
close $fd
validate_loopback_log $data
close_project
puts "MRMAC_EXAMPLE_LOOPBACK_PASS mode=$mode"
