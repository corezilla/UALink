create_project diagnostic /home/a7048/ualink-c40-20261203-r1/diagnostic-r2/project -part xcvp1502-vsva2785-2MHP-e-S
read_verilog /home/a7048/ualink-c40-20261203-r1/export-r1/functional.v
add_files -fileset sim_1 /home/a7048/ualink-c40-20261203-r1/diagnostic-r2/tb.sv
set_property top ualink_optical_dma_mapped_tb [get_filesets sim_1]
set_property xsim.elaborate.mt_level 4 [get_filesets sim_1]
set_property xsim.simulate.runtime {1 ms} [get_filesets sim_1]
launch_simulation -mode behavioral
close_sim
close_project
puts DIAGNOSTIC_ONLY_NOT_ACCEPTANCE
