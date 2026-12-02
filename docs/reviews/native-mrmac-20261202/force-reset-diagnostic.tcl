# Diagnostic only: exercise an external reset edge after simulator startup.
# This does not force internal MAC data, status, or counters.
add_force /ualink_native_mrmac_tb/s_axi_aresetn -radix bin {1 0ns} {0 1000ns} {1 5000ns}
add_force /ualink_native_mrmac_tb/mac_reset -radix bin {0 0ns} {1 1000ns} {0 5000ns}
run all
quit
