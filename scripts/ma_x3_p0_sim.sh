#!/usr/bin/env bash
# Vivado/XSim environment must already be loaded. Run from a fresh build directory.
set -euo pipefail
task_root=$(cd "$(dirname "$0")/.." && pwd)
xvlog --sv "$task_root/fpga/targets/ma_x3/p0/ma_x3_smoke.sv" "$task_root/verification/tb/ma_x3_p0_smoke_tb.sv"
xelab ma_x3_p0_smoke_tb -s ma_x3_p0_smoke -mt off
xsim ma_x3_p0_smoke -runall
