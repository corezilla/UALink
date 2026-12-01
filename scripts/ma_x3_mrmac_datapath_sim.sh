#!/usr/bin/env bash
# C12 user-interface integration only; no behavioral MAC/GT replacement.
set -euo pipefail
if [[ -e xsim.log || -e xsim.dir ]]; then echo 'fresh simulation directory required' >&2; exit 2; fi
task_root=$(cd "$(dirname "$0")/.." && pwd)
task_vivado_root=$(cd "$(dirname "$(command -v xvlog)")/.." && pwd)
xvlog --sv "$task_root/rtl/platform/ualink_frame_cdc.sv" "$task_root/rtl/platform/ualink_mrmac_keep_codec.sv" "$task_root/rtl/platform/ualink_mrmac_debug_datapath.sv" "$task_root/verification/tb/ualink_mrmac_debug_datapath_tb.sv" "$task_vivado_root/data/verilog/src/glbl.v"
xelab -L xpm -L unisims_ver ualink_mrmac_debug_datapath_tb glbl -s mrmac_datapath_tb -mt 8
xsim mrmac_datapath_tb -runall -log xsim.log
for slots in 2 4 8 16; do grep -Fq "PASS MRMAC debug datapath SLOTS=$slots" xsim.log; done
grep -Fq 'PASS MRMAC debug datapath real XPM; interface stimulus, not MAC/GT simulation' xsim.log
if grep -E 'Fatal:|Error:|ERROR:' xsim.log; then exit 1; fi
echo MRMAC_DATAPATH_INTERFACE_SIM_VERIFIED
