open_vcd /home/a7048/ualink-c30-20261202-r1/native-r4/probe.vcd
log_vcd [get_objects /ualink_optical_platform_tb/EXDES/m_mac*]
log_vcd [get_objects /ualink_optical_platform_tb/EXDES/phy/i_mrmac_100g_gtm_DUT/inst/*apb*]
log_vcd [get_objects /ualink_optical_platform_tb/EXDES/*reset*]
log_vcd [get_objects /ualink_optical_platform_tb/EXDES/*locked*]
run 40 us
flush_vcd
close_vcd
quit
