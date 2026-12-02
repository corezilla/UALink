# Verify physical bank111 access against actual IP validation, not a LOC bypass.
if {$argc!=1} {error "usage: <fresh output>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
create_project mac_reach $out/project -part xcvp1502-vsva2785-2MHP-e-S
set_param general.maxThreads 1
set fd [open $out/reachability.txt w]
puts $fd "TOOL=[version -short] TARGET_GTM=GTM_QUAD_X0Y9 TARGET_REF=GTM_REFCLK_X0Y18"
create_ip -name mrmac -vendor xilinx.com -library ip -version 3.2 -module_name mrmac_reach
foreach loc {MRMAC_X0Y2 MRMAC_X0Y3 MRMAC_X1Y0 MRMAC_X1Y1} {
 foreach mode {{1x100GE CAUI-4 Narrow} {1x100GE CAUI-4 Wide}} {
  set props [list CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MRMAC_LOCATION_C0 $loc CONFIG.MRMAC_PRESET_C0 $mode]
  if {[catch {set_property -dict $props [get_ips mrmac_reach]} error]} {puts $fd "MRMAC_CONFIG_REJECT $loc $mode : $error";flush $fd;continue}
  set props {CONFIG.MRMAC_EXDES_GT_LOCATION_C0 GTM_QUAD_X0Y9 CONFIG.MRMAC_EXDES_GT_REFCLK_LOCATION_C0 GTM_REFCLK_X0Y18}
  if {[catch {set_property -dict $props [get_ips mrmac_reach]} error]} {
   puts $fd "MRMAC_TARGET_REJECT $loc $mode : $error"
  } else {puts $fd "MRMAC_TARGET_ACCEPT $loc $mode"}
  flush $fd
 }
}
create_ip -name dcmac -vendor xilinx.com -library ip -version 3.1 -module_name dcmac_reach
set ip [get_ips dcmac_reach]
set cfg [open $out/dcmac_before.txt w]
foreach prop [lsort [list_property $ip]] {
 if {[string match CONFIG.* $prop] || [string match *LICENSE* $prop]} {puts $cfg "$prop=[get_property $prop $ip]"}
}
close $cfg
if {[catch {set_property -dict {CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MAC_PORT0_CONFIG_C0 100GAUI-4 CONFIG.MAC_PORT4_CONFIG_C0 Disabled} $ip} error]} {
 puts $fd "DCMAC_100G_CONFIG_REJECT $error"
} else {
 puts $fd "DCMAC_100G_CONFIG_ACCEPT"
 set cfg [open $out/dcmac_100g.txt w]
 foreach prop [lsort [list_property $ip]] {
  if {[string match CONFIG.* $prop] || [string match *LICENSE* $prop]} {puts $cfg "$prop=[get_property $prop $ip]"}
 }
 close $cfg
}
close $fd
close_project
puts MAC_REACHABILITY_PROBE_COMPLETE_NOT_ROUTE
