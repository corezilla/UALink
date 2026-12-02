# C31 registered-boundary timing measurement; not actual NoC/optical integration.
if {$argc!=2} {error "usage: <frozen-HIFM> <fresh-output>"}
lassign $argv hifm out
set root [file normalize [file join [file dirname [info script]] ..]]
set hifm [file normalize $hifm];set out [file normalize $out]
if {[file exists $out]} {error "fresh output required"}
set dma $hifm/firmware/acu-fpga/src/rtl/vendor/verilog-axi/axi_dma_rd.v
if {[lindex [exec sha256sum $dma] 0] ne "8e3aa3b58d8a9d92bb1ce701064ed0faa1871fe31ac035221b152b1875098958"} {error "unreviewed HIFM DMA"}
file mkdir $out;cd $out
set_param general.maxThreads 4
create_project -in_memory -part xcvp1502-vsva2785-2MHP-e-S
read_verilog $dma
foreach f {rtl/platform/ualink_hifm_prefetch.sv rtl/platform/ualink_optical_ddr_tx.sv verification/physical/optical_ddr_tx_probe.sv} {read_verilog -sv $root/$f}
synth_design -top ualink_optical_ddr_tx_probe -mode out_of_context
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
puts $f "SCOPE=registered_DDR_TX_leaf_not_actual_NoC_MAC_CDC_board"
puts $f "CLOCK_NS=10.000 SETUP_HOLD_UNCERTAINTY_NS=0.100"
foreach type {max min} {puts $f "$type SLACK=[get_property SLACK [get_timing_paths -delay_type $type -max_paths 1]]"}
puts $f "FULLY_ROUTED=[report_route_status -boolean_check ROUTED_FULLY]"
close $f
close_project
puts OPTICAL_DDR_TX_OOC_REQUIRES_REPORT_REVIEW
