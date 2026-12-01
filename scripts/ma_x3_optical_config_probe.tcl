# Isolated logical IP configurations; example GT locations are NOT board pin binding.
# No full HIFM build, no device programming.
if {$argc<1 || $argc>2} {error "usage: <fresh-output-directory> ?generate|synth?"}
set mode generate
if {$argc==2} {set mode [lindex $argv 1]}
if {$mode ni {generate synth}} {error "mode must be generate or synth"}
set out [file normalize [lindex $argv 0]]
if {[file exists $out]} {error "output already exists"}
file mkdir $out
cd $out
set_param general.maxThreads 1
create_project optical_modes [file join $out project] -part xcvp1502-vsva2785-2MHP-e-S
set fd [open [file join $out result.txt] w]
puts $fd "TOOL=[version -short] PART=[get_property PART [current_project]] MODE=$mode"
proc verify_parameters {ip parameters} {
    foreach {p expected} $parameters {
        set actual [get_property $p $ip]
        if {[string is double -strict $actual] && [string is double -strict $expected]} {
            if {abs($actual-$expected)>0.000001} {error "$p requested=$expected actual=$actual"}
        } elseif {$actual ne $expected} {error "$p requested=$expected actual=$actual"}
    }
}
foreach {core version module parameters} {
    mrmac 3.2 mrmac_100g_gtm {CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MRMAC_PRESET_C0 {1x100GE CAUI-4 Wide}}
    dcmac 3.1 dcmac_400g_gtm {CONFIG.GT_TYPE_C0 GTM CONFIG.GT_REF_CLK_FREQ_C0 156.25 CONFIG.MAC_PORT0_CONFIG_C0 400GAUI-8 CONFIG.MAC_PORT4_CONFIG_C0 Disabled}
} {
    puts $fd "PROFILE $module"
    if {[catch {create_ip -name $core -vendor xilinx.com -library ip -version $version -module_name $module} message]} {
        puts $fd "CREATE_ERROR $message"; continue
    }
    set ip [get_ips $module]
    if {[catch {set_property -dict $parameters $ip} message]} {
        puts $fd "CONFIG_ERROR $message"; continue
    }
    if {[catch {verify_parameters $ip $parameters} message]} {
        puts $fd "CONFIG_READBACK_ERROR $message";continue
    }
    set cfg [open [file join $out ${module}_properties.txt] w]
    foreach p [lsort [list_property $ip]] {
        if {[string match CONFIG.* $p] || [string match *LICENSE* $p]} {puts $cfg "$p\t[get_property $p $ip]"}
    }
    close $cfg
    puts $fd "CONFIG_OK"
    if {[catch {generate_target all $ip} message]} {
        puts $fd "GENERATE_ERROR $message"; flush $fd;continue
    }
    if {[catch {verify_parameters $ip $parameters} message]} {
        puts $fd "POST_GENERATE_READBACK_ERROR $message";continue
    }
    puts $fd "GENERATE_OK"
    flush $fd
    # IP-only OOC, maximum one process; does not establish hardware-image licensing.
    if {$mode eq "synth"} {
        if {[catch {synth_ip $ip} message]} {puts $fd "SYNTH_ERROR $message"} else {
            set dcp [file join $out project optical_modes.gen sources_1 ip $module ${module}.dcp]
            if {[file isfile $dcp] && [file size $dcp]>0} {puts $fd "OOC_SYNTH_DCP_OK $dcp"} else {puts $fd "SYNTH_DCP_NOT_VERIFIED"}
        }
    } else {puts $fd "SYNTH_NOT_REQUESTED"}
    flush $fd
}
report_ip_status -file [file join $out ip_status.rpt]
close $fd
close_project
puts "OPTICAL_MODE_PROBE_COMPLETE $out"
