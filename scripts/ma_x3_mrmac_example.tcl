# Isolated AMD 100G example generation, not MA-X3 board pin binding.
# vivado -mode batch -source this.tcl -tclargs <fresh-output-directory>
if {$argc != 1} {error "usage: <fresh-output-directory>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "output already exists"}
file mkdir $out
cd $out
set_param general.maxThreads 1
create_project mrmac_example_seed [file join $out seed] -part xcvp1502-vsva2785-2MHP-e-S
create_ip -name mrmac -vendor xilinx.com -library ip -version 3.2 -module_name mrmac_100g_gtm
set ip [get_ips mrmac_100g_gtm]
set parameters {CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MRMAC_PRESET_C0 {1x100GE CAUI-4 Wide} CONFIG.MRMAC_DATA_PATH_INTERFACE_PORT0_C0 {Independent 384b Non-Segmented}}
set_property -dict $parameters $ip
foreach {key expected} $parameters {
    set actual [get_property $key $ip]
    if {$actual ne $expected} {error "$key requested=$expected actual=$actual"}
}
generate_target all $ip
foreach {key expected} $parameters {
    set actual [get_property $key $ip]
    if {$actual ne $expected} {error "post-generation $key requested=$expected actual=$actual"}
}
set cfg [open [file join $out mrmac_config.txt] w]
foreach key {CONFIG.GT_TYPE_C0 CONFIG.GT_REF_CLK_FREQ_C0 CONFIG.MRMAC_PRESET_C0 CONFIG.MRMAC_DATA_PATH_INTERFACE_PORT0_C0} {
    puts $cfg "$key=[get_property $key $ip]"
}
close $cfg
report_ip_status -file [file join $out seed_ip_status.rpt]
open_example_project -in_process -dir [file join $out example] $ip
set_param general.maxThreads 1
set report [open [file join $out example_inventory.txt] w]
puts $report "TOOL=[version -short] PART=[get_property PART [current_project]]"
puts $report "TOP=[get_property TOP [get_filesets sources_1]]"
foreach object [get_ips -quiet] {
    puts $report "IP $object [get_property IPDEF $object]"
}
foreach path [get_files -all -quiet] {puts $report "FILE $path"}
puts $report "BOARD_PIN_BINDING=NOT_VALIDATED"
puts $report "SIMULATION_SYNTH_IMPLEMENTATION=NOT_RUN"
close $report
close_project
puts "MRMAC_EXAMPLE_GENERATED $out"
