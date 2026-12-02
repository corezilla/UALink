# Same read-only census as C30; explicitly adapt only the fixture's root hierarchy.
if {$argc!=2} {error "usage: <routed-C33.dcp> <fresh-output>"}
set helper [file join [file dirname [file normalize [info script]]] ma_x3_cpm_hold_audit.tcl]
if {[lindex [exec sha256sum $helper] 0] ne "aa428c487068fb63bc8662c5655b0e38b87087b5bd6c782da203da7752a4d1e0"} {error "unreviewed C30 census helper"}
set f [open $helper];set audit [read $f];close $f
set old ualink_hifm_optical_i/control/inst/control/prefetch/
if {[regexp -all $old $audit]!=4} {error "census scope source changed"}
set audit [string map [list $old dut/tx_engine/prefetch/] $audit]
eval $audit
