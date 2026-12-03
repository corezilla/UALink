open_checkpoint /home/a7048/ualink-c39-20261203-r1/physical/route.dcp
set c [get_cells ualink_hifm_optical_i/optical_dma]
foreach mode {both filter} {
 set path /home/a7048/ualink-c41-20261203-r1/$mode.sdf
 if {[file exists $path]} {error "fresh output required"}
 if {$mode eq "both"} {
  set code [catch {write_sdf -cell $c -filter_cell $c -rename_top ualink_optical_dma_routed -process_corner fast $path} message]
 } else {
  set code [catch {write_sdf -filter_cell $c -process_corner fast $path} message]
 }
 puts "SDF_PROBE_MODE=$mode CODE=$code RESULT=$message"
}
close_design
exit
