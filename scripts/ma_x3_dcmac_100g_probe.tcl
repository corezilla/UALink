# Actual single-port 100G DCMAC candidate for bank111. Not a board image.
if {$argc!=1} {error "usage: <fresh output>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
create_project dcmac_seed $out/project -part xcvp1502-vsva2785-2MHP-e-S
set_param general.maxThreads 1
create_ip -name dcmac -vendor xilinx.com -library ip -version 3.1 -module_name dcmac_100g_gtm
set ip [get_ips dcmac_100g_gtm]
set cfg {CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.DCMAC_LOCATION_C0 DCMAC_X0Y2 CONFIG.MAC_PORT0_CONFIG_C0 100CAUI-4 CONFIG.MAC_PORT1_CONFIG_C0 Disabled CONFIG.MAC_PORT2_CONFIG_C0 Disabled CONFIG.MAC_PORT3_CONFIG_C0 Disabled CONFIG.MAC_PORT4_CONFIG_C0 Disabled CONFIG.MAC_PORT5_CONFIG_C0 Disabled}
set_property -dict $cfg $ip
foreach {key value} $cfg {if {[get_property $key $ip] ne $value} {error "DCMAC readback mismatch $key"}}
set fd [open $out/config.txt w]
foreach key [lsort [list_property $ip]] {
 if {[string match CONFIG.* $key] || [string match *LICENSE* $key]} {puts $fd "$key=[get_property $key $ip]"}
}
close $fd
generate_target all $ip
report_ip_status -file $out/ip_status.rpt
open_example_project -in_process -dir $out/example $ip
set fd [open $out/example_inventory.txt w]
puts $fd "TOOL=[version -short] TOP=[get_property TOP [get_filesets sources_1]]"
foreach ip [get_ips] {puts $fd "IP $ip [get_property IPDEF $ip]"}
foreach file [get_files -all] {puts $fd "FILE $file"}
close $fd
close_project
puts DCMAC_100G_EXAMPLE_GENERATED_NOT_BOARD_SIGNOFF
