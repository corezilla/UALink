#!/usr/bin/env bash
# Actual XPM simulation; run in a fresh directory with Vivado 2025.2 loaded.
set -euo pipefail
if [[ -e xsim.log || -e xsim.dir ]]; then echo "fresh simulation directory required" >&2; exit 2; fi
task_root=$(cd "$(dirname "$0")/.." && pwd)
task_vivado_root=$(cd "$(dirname "$(command -v xvlog)")/.." && pwd)
xvlog --sv "$task_root/rtl/platform/ualink_frame_cdc.sv" "$task_root/rtl/platform/ualink_mrmac_keep_codec.sv" "$task_root/verification/tb/ualink_frame_cdc_tb.sv" "$task_vivado_root/data/verilog/src/glbl.v"
xelab -L xpm -L unisims_ver ualink_frame_cdc_tb glbl -s frame_cdc_tb -mt 8
xsim frame_cdc_tb -runall -log xsim.log
for rx in 0 1; do
    for slots in 2 4 8 16; do
        grep -Fq "PASS frame CDC RX=$rx SLOTS=$slots" xsim.log
    done
done
grep -Fq "PASS all frame CDC cases, real XPM" xsim.log
if grep -E 'Fatal:|Error:|ERROR:' xsim.log; then exit 1; fi
echo "FRAME_CDC_SIM_VERIFIED"
