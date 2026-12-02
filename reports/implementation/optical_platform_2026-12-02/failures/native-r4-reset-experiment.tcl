# Investigative RESET-only experiment, NOT accepted functional evidence/force whitelist.
run 33 us
add_force /ualink_optical_platform_tb/EXDES/phy/s_axi_aresetn 0
run 3 us
remove_forces /ualink_optical_platform_tb/EXDES/phy/s_axi_aresetn
run 20 us
quit
