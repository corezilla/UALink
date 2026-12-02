# C16 actual MRMAC+GTM serial loopback with the C12 user datapath and byte oracle.
proc validate_native_log {data} {
    if {[regexp {Fatal:|Error:|ERROR:|Test FAILED|AXI4 (read|write) error} $data]} {error "native simulation reported failure"}
    if {![regexp {PASS NATIVE_MRMAC_C12_BYTE_ORACLE tx=52 rx=50 checked_bytes=5629 bad=1 warmup=1 crc_errors=([0-9]+)} $data match crc] || $crc<1} {
        error "native payload oracle completion/counters missing"
    }
    if {[string first {NATIVE_MAC_COUNTERS tx=52 tx_good=51 rx=52 rx_good=51} $data]<0} {error "native MAC statistics missing"}
    foreach marker {{NATIVE configured} {NATIVE PCS aligned}} {
        if {[string first $marker $data]<0} {error "native initialization evidence missing"}
    }
}
if {$argc<1 || $argc>2} {error "usage: <fresh-output-directory> ?full|fast?"}
set out [file normalize [lindex $argv 0]]
set mode full
if {$argc==2} {set mode [lindex $argv 1]}
if {$mode ni {full fast} || [file exists $out]} {error "invalid mode or existing output"}
set root [file normalize [file join [file dirname [info script]] ..]]
file mkdir $out
set native_source_root $root
set saved_argv [lreplace $argv 0 0 $out]
set saved_argc $argc
set argv [list [file join $out generated]]
set argc 1
source [file join $root scripts/ma_x3_mrmac_example.tcl]
set argv $saved_argv
set argc $saved_argc
# The sourced generator uses global Tcl variables; restore the outer paths.
set out [file normalize [lindex $argv 0]]
set root $native_source_root
set project [file join $out generated example mrmac_100g_gtm_ex mrmac_100g_gtm_ex.xpr]
set vendor_tb [file join $out generated example mrmac_100g_gtm_ex imports mrmac_100g_gtm_exdes_tb.v]
exec python3 [file join $root scripts/prepare_native_gt_cosim.py] $vendor_tb [file join $out vendor_tb_changes.json]
open_project $project
set_param general.maxThreads 1
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
foreach source {rtl/platform/ualink_frame_cdc.sv rtl/platform/ualink_mrmac_keep_codec.sv rtl/platform/ualink_mrmac_debug_datapath.sv verification/tb/ualink_native_mrmac_client.sv verification/tb/ualink_native_mrmac_gt_tb.sv} {
    add_files -fileset sim_1 [file join $root $source]
}
set simset [get_filesets sim_1]
set_property top ualink_native_mrmac_gt_tb $simset
set_property xsim.elaborate.mt_level 8 $simset
if {[get_property xsim.elaborate.mt_level $simset] ne "8"} {error "xelab thread limit failed"}
set defines {}
foreach value [get_property verilog_define $simset] {
    if {![string match SIM_SPEED_UP* $value]} {lappend defines $value}
}
if {$mode eq "fast"} {lappend defines SIM_SPEED_UP}
set_property verilog_define $defines $simset
puts "NATIVE_MRMAC_MODE=$mode DEFINES=[get_property verilog_define $simset]"
set_property xsim.simulate.runtime {3 ms} $simset
launch_simulation -simset sim_1 -mode behavioral
close_sim
set log [file join $out generated example mrmac_100g_gtm_ex mrmac_100g_gtm_ex.sim sim_1 behav xsim simulate.log]
set fd [open $log r];set data [read $fd];close $fd
validate_native_log $data
close_project
puts "NATIVE_MRMAC_C12_VERIFIED mode=$mode scope=AMD_MAC_GTM_serial_loopback_not_board"
