# Actual XPM reset and HIFM services, C33 direct APP model oracle; not native MAC.
if {$argc!=2} {error "usage: <frozen-HIFM> <fresh-output>"}
lassign $argv hifm out
set hifm [file normalize $hifm];set out [file normalize $out]
set root [file normalize [file join [file dirname [info script]] ..]]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out
set derived [exec python3 $root/scripts/prepare_optical_dma_bd_tb.py $out/ualink_optical_dma_bd_tb.sv]
set f [open $out/fixture-receipt.json w];puts $f $derived;close $f
create_project optical_dma_bd $out/project -part xcvp1502-vsva2785-2MHP-e-S
set_property XPM_LIBRARIES XPM_CDC [current_project]
foreach n {axil_register.v axil_register_rd.v axil_register_wr.v axi_dma_rd.v} {read_verilog $hifm/firmware/acu-fpga/src/rtl/vendor/verilog-axi/$n}
foreach n {fc4_fcp_writer.sv fc4_ram_stream.sv fc4_read_queue.sv fc4_axi_fence.sv} {read_verilog -sv $hifm/firmware/acu-fpga/src/rtl/fc4/$n}
foreach n {ualink_hifm_prefetch.sv ualink_optical_ddr_tx.sv ualink_optical_ddr_rx.sv ualink_optical_dma.sv} {read_verilog -sv $root/rtl/platform/$n}
read_verilog $root/rtl/platform/ualink_optical_dma_bd.v
add_files -fileset sim_1 $out/ualink_optical_dma_bd_tb.sv
set_property top ualink_optical_dma_bd_tb [get_filesets sim_1]
set_property xsim.elaborate.mt_level 4 [get_filesets sim_1]
set_property xsim.simulate.runtime {1 ms} [get_filesets sim_1]
launch_simulation -mode behavioral
close_sim
set logs [glob $out/project/*.sim/sim_1/behav/xsim/simulate.log]
if {[llength $logs]!=1} {error "unique simulation log required"}
file copy [lindex $logs 0] $out/simulation.log
set f [open $out/simulation.log];set data [read $f];close $f
if {[regexp {Fatal:|Error:|ERROR:} $data] || ![string match {*PASS OPTICAL_DMA_BD real_XPM_HIFM_register_DMA_writer_fence*} $data]} {error "real wrapper/APP model simulation failed"}
close_project
puts REAL_XPM_DMA_BD_APP_MODEL_PASS_NOT_NATIVE_NOC_OR_BOARD
