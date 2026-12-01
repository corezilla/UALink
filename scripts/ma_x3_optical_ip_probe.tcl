# Isolated catalog/customization probe, never opens or modifies HIFM projects.
# vivado -mode batch -source this.tcl -tclargs <fresh output directory>
if {$argc != 1} {error "usage: <fresh-output-directory>"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "output already exists"}
file mkdir $out
cd $out
set_param general.maxThreads 1
create_project optical_catalog [file join $out project] -part xcvp1502-vsva2785-2MHP-e-S
set report [open [file join $out catalog.txt] w]
puts $report "TOOL=[version -short]"
puts $report "PART=[get_property PART [current_project]]"
foreach pattern {*mrmac* *dcmac* *gt_quad_base* *gtm* *gt_bridge*} {
    set defs [get_ipdefs -quiet -all $pattern]
    puts $report "CATALOG $pattern: $defs"
}
foreach name {mrmac dcmac} {
    set defs [lsort -dictionary [get_ipdefs -quiet -all *:$name:*]]
    if {![llength $defs]} {puts $report "CREATE $name: ABSENT"; continue}
    set chosen [lindex $defs end]
    if {[catch {create_ip -vlnv $chosen -module_name probe_$name} message]} {
        puts $report "CREATE $name: ERROR $message"
        continue
    }
    set ip [get_ips probe_$name]
    puts $report "CREATE $name: OK $chosen"
    set cfg [open [file join $out ${name}_properties.txt] w]
    foreach property [lsort [list_property $ip]] {
        if {[string match CONFIG.* $property] || [string match *LICENSE* $property] || $property eq "IPDEF"} {
            puts $cfg "$property\t[get_property $property $ip]"
        }
    }
    close $cfg
}
report_ip_status -file [file join $out ip_status.rpt]
# Site/pin binding belongs to the actual board design, not an empty logical project.
puts $report "SITES: NOT_REQUESTED"
close $report
close_project
puts "OPTICAL_CATALOG_PROBE_COMPLETE $out"
