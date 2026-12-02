# C33 actual HIFM CSR/DMA/writer/fence with registered measurement boundary.
if {$argc!=2} {error "usage: <frozen-HIFM> <fresh-output>"}
lassign $argv hifm out
set root [file normalize [file join [file dirname [info script]] ..]]
set hifm [file normalize $hifm];set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
file mkdir $out;cd $out
set_param general.maxThreads 4
create_project -in_memory -part xcvp1502-vsva2785-2MHP-e-S
foreach {name sha} {
 fc4_fcp_writer.sv e7b0f1030f82cd1ee6e95087adadfeaa1f5c335430428f6b2ed94a15cb4e51df
 fc4_ram_stream.sv c39d539a58606d2048bf6a79b91e44049a7e1654107fd00d74b5a648dbf0514f
 fc4_read_queue.sv 7695c0431fbf0c79168ff66d8f967acf244c015407de01f1d4a0a34a02fa96f8
 fc4_axi_fence.sv 56e7b2027cceb5ab908383cf271f2258614bc1462448c49aa25bcb32357237a8
} {
 set p $hifm/firmware/acu-fpga/src/rtl/fc4/$name
 if {[lindex [exec sha256sum $p] 0] ne $sha} {error "unreviewed HIFM source $name"}
 read_verilog -sv $p
}
foreach name {axil_register.v axil_register_rd.v axil_register_wr.v axi_dma_rd.v} {
 read_verilog $hifm/firmware/acu-fpga/src/rtl/vendor/verilog-axi/$name
}
foreach name {ualink_hifm_prefetch.sv ualink_optical_ddr_tx.sv ualink_optical_ddr_rx.sv ualink_optical_dma.sv} {
 read_verilog -sv $root/rtl/platform/$name
}
read_verilog -sv $root/verification/physical/optical_dma_probe.sv
synth_design -top ualink_optical_dma_probe -mode out_of_context
create_clock -name app -period 10.000 [get_ports clk]
set_clock_uncertainty -setup 0.100 [get_clocks app]
set_clock_uncertainty -hold 0.100 [get_clocks app]
opt_design
place_design
write_checkpoint placed.dcp
route_design
write_checkpoint routed.dcp
report_timing_summary -report_unconstrained -file timing.rpt
report_timing -delay_type max -max_paths 10 -file setup.rpt
report_timing -delay_type min -max_paths 10 -file hold.rpt
report_utilization -hierarchical -file utilization.rpt
report_route_status -file route.rpt
report_drc -file drc.rpt
set f [open result.txt w]
puts $f "SCOPE=registered_DMA_bank_not_actual_NoC_MAC_CDC_board"
puts $f "CLOCK_NS=10.000 SETUP_HOLD_UNCERTAINTY_NS=0.100"
foreach type {max min} {puts $f "$type SLACK=[get_property SLACK [get_timing_paths -delay_type $type -max_paths 1]]"}
puts $f "FULLY_ROUTED=[report_route_status -boolean_check ROUTED_FULLY]"
puts $f "ROUTED_DCP_SHA256=[lindex [exec sha256sum routed.dcp] 0]"
close $f
close_project
puts OPTICAL_DMA_OOC_REQUIRES_REPORT_REVIEW
