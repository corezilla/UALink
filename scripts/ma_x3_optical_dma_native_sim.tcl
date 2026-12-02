# Clone a real native project; use ONLY real MAC/GTM, XPM and HIFM register/FIFO models.
if {$argc<3 || $argc>4} {error "usage: <native-project.xpr> <frozen-HIFM> <fresh-output> ?full|fast?"}
lassign $argv original hifm out mode
if {$mode eq ""} {set mode full}
if {$mode ni {full fast}} {error "full|fast required"}
set out [file normalize $out];set hifm [file normalize $hifm]
set root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $out]} {error "fresh output required"}
open_project $original
save_project_as optical_dma_native_sim $out/project
foreach ip [get_ips] {
 if {[string first "${out}/" [file normalize [get_property IP_FILE $ip]]]!=0} {error "IP must be copied before generation"}
}
set_property CONFIG.USE_LOCKED true [get_ips mrmac_100g_gtm_axis_clk_wiz_0]
generate_target all [get_ips mrmac_100g_gtm_axis_clk_wiz_0]
# Remove prior UALink fixtures only; retain the donor's real native IP dependencies.
foreach f [get_files -all] {if {[string match ualink_* [file tail $f]] && [file extension $f] in {.sv .v}} {remove_files $f}}
set fw $hifm/firmware/acu-fpga
set_property XPM_LIBRARIES {XPM_CDC XPM_FIFO XPM_MEMORY} [current_project]
foreach f {axil_register.v axil_register_rd.v axil_register_wr.v} {add_files $fw/src/rtl/vendor/verilog-axi/$f}
add_files $fw/src/rtl/vendor/verilog-axis/axis_fifo.v
add_files $fw/src/rtl/vendor/verilog-axi/axi_dma_rd.v
foreach n {fc4_fcp_writer.sv fc4_ram_stream.sv fc4_read_queue.sv fc4_axi_fence.sv} {add_files $fw/src/rtl/fc4/$n}
foreach n {ualink_hifm_prefetch.sv ualink_optical_ddr_tx.sv ualink_optical_ddr_rx.sv ualink_optical_dma.sv ualink_optical_dma_bd.v} {add_files $root/rtl/platform/$n}
exec python3 $root/scripts/prepare_optical_phy.py [get_files -all */imports/mrmac_100g_gtm_exdes.sv] $out/generated_phy
add_files $out/generated_phy/ualink_mrmac_phy.sv
foreach f {ualink_frame_cdc ualink_mrmac_keep_codec ualink_mrmac_debug_datapath ualink_optical_session ualink_axil_fullword ualink_optical_control ualink_optical_platform} {add_files $root/rtl/platform/$f.sv}
add_files -fileset sim_1 $root/verification/tb/ualink_optical_dma_native_tb.sv
set simset [get_filesets sim_1]
set_property top ualink_optical_dma_native_tb $simset
set defs {};foreach d [get_property verilog_define $simset] {if {![string match SIM_SPEED_UP* $d]} {lappend defs $d}}
if {$mode eq "fast"} {lappend defs SIM_SPEED_UP}
set_property verilog_define $defs $simset
set_property xsim.elaborate.mt_level 8 $simset
set_property xsim.simulate.runtime {3 ms} $simset
launch_simulation -mode behavioral
close_sim
set logs [glob -nocomplain $out/project/*.sim/sim_1/behav/xsim/simulate.log]
if {[llength $logs]!=1} {error "unique simulation log required"}
file copy [lindex $logs 0] $out/simulate.log
set f [open $out/simulate.log];set data [read $f];close $f
if {[regexp {Fatal:|Error:|ERROR:|Input port 'wr_en' has unknown} $data] || ![string match {*PASS OPTICAL_DMA_NATIVE real_MAC_GTM*} $data]} {error "actual platform simulation failed"}
close_project
puts "OPTICAL_DMA_REAL_NATIVE_MODEL_PASS_NOT_NOC_HOST_BOARD_OR_STANDARD_CORE mode=$mode"
