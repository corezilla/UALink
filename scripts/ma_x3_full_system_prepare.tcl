# Full HIFM CIPS/CPM+NoC+DDR and MRMAC/GTM IP preparation, NOT implementation.
# No independent vendor CIPS is merged; the optical example is an IP/source donor.
if {$argc!=1} {error "usage: <isolated committed-source bundle>"}
set ualink_bundle [file normalize [lindex $argv 0]]
set ualink_fw [file join $ualink_bundle HIFM firmware acu-fpga]
set ualink_base [file join $ualink_fw DATA full-system-base]
set ualink_mac [file join $ualink_bundle optical-example]
if {![file isfile [file join $ualink_bundle inputs.json]] || [file exists $ualink_base] || [file exists $ualink_mac]} {error "fresh reviewed bundle required"}
set_param general.maxThreads 2
set argv [list $ualink_base];set argc 1
source [file join $ualink_fw tools vivado create_fc4_noc_context.tcl]
set ualink_base_xpr [file join $ualink_base project fc4_noc_context.xpr]
set ualink_cfg {CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MRMAC_LOCATION_C0 MRMAC_X0Y3 CONFIG.MRMAC_PRESET_C0 {1x100GE CAUI-4 Narrow} CONFIG.MRMAC_DATA_PATH_INTERFACE_PORT0_C0 {Independent 384b Non-Segmented}}
create_ip -name mrmac -vendor xilinx.com -library ip -version 3.2 -module_name mrmac_100g_gtm
set_property -dict $ualink_cfg [get_ips mrmac_100g_gtm]
generate_target all [get_ips mrmac_100g_gtm]
foreach {property value} $ualink_cfg {if {[get_property $property [get_ips mrmac_100g_gtm]] ne $value} {error "MRMAC configuration mismatch $property"}}
open_example_project -in_process -dir $ualink_mac [get_ips mrmac_100g_gtm]
set ualink_report [open [file join $ualink_bundle optical_ip_inventory.txt] w]
foreach ip [get_ips] {puts $ualink_report "$ip\t[get_property IPDEF $ip]"}
close $ualink_report
set ualink_donors {}
foreach pattern {*gtwiz_versal *axis_clk_wiz_0} {
 set ip [get_ips -quiet $pattern]
 if {[llength $ip]!=1} {error "expected one optical donor $pattern"}
 lappend ualink_donors [get_property IP_FILE $ip]
}
close_project
if {[catch {get_property DIRECTORY [current_project]} ualink_current_dir] ||
    [file normalize $ualink_current_dir] ne [file dirname $ualink_base_xpr]} {open_project $ualink_base_xpr}
foreach ip $ualink_donors {add_files -norecurse $ip}
report_ip_status -file [file join $ualink_bundle full_ip_status.rpt]
set ualink_fd [open [file join $ualink_bundle preparation.txt] w]
puts $ualink_fd "TOOL=[version -short] PART=[get_property PART [current_project]]"
puts $ualink_fd "HIFM_XPR=$ualink_base_xpr"
puts $ualink_fd "SCOPE=real_CIPS_CPM_NoC_dual_DDR_platform_and_optical_IP_preparation"
puts $ualink_fd "FULL_SYSTEM_BUSINESS_OPTICAL_BINDING=OPEN SYNTH=NOT_RUN ROUTE=NOT_RUN POSTSIM=NOT_RUN"
puts $ualink_fd "DONOR_CIPS_NOT_MERGED=1 PROGRAM_HARDWARE=0"
puts $ualink_fd "OPTICAL_PROFILE=MRMAC_NARROW_EXAMPLE_GT_DEFAULT_IS_NOT_BOARD_PIN_BINDING"
puts $ualink_fd "BOARD_GTM_TARGET=GTM_QUAD_X0Y9 BOARD_REFCLK_TARGET=GTM_REFCLK_X0Y18 PHYSICAL_BINDING=OPEN"
close $ualink_fd
close_project
puts FULL_PLATFORM_IP_PREPARED_NOT_INTEGRATED
