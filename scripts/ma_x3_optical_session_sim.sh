#!/usr/bin/env bash
# Interface fault/ownership test; actual MAC/GTM integration remains a separate gate.
set -euo pipefail
if [[ $# != 1 ]]; then echo 'usage: <HIFM-root>' >&2; exit 2; fi
if [[ -e xsim.log || -e xsim.dir ]]; then echo 'fresh simulation directory required' >&2; exit 2; fi
task_root=$(cd "$(dirname "$0")/.." && pwd)
task_vivado_root=$(cd "$(dirname "$(command -v xvlog)")/.." && pwd)
xvlog --sv "$1/firmware/acu-fpga/src/rtl/vendor/verilog-axis/axis_fifo.v" "$task_root/rtl/platform/ualink_frame_cdc.sv" "$task_root/rtl/platform/ualink_mrmac_keep_codec.sv" "$task_root/rtl/platform/ualink_mrmac_debug_datapath.sv" "$task_root/rtl/platform/ualink_optical_session.sv" "$task_root/verification/tb/ualink_optical_session_tb.sv" "$task_vivado_root/data/verilog/src/glbl.v"
xelab -L xpm -L unisims_ver ualink_optical_session_tb glbl -s optical_session_tb -mt 8
xsim optical_session_tb -runall -log xsim.log
for slots in 2 16; do grep -Fq "PASS OPTICAL_SESSION SLOTS=$slots" xsim.log; done
grep -Fq 'PASS OPTICAL_SESSION real_XPM_HIFM_FIFO_interface_only_NOT_MAC_GT' xsim.log
if grep -E "Fatal:|Error:|ERROR:|Input port 'wr_en' has unknown" xsim.log; then exit 1; fi
echo OPTICAL_SESSION_INTERFACE_VERIFIED
