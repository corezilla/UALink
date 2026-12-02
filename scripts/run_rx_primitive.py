#!/usr/bin/env python3
"""Run the actual mapped C32 functional cut with AMD unisims; never an SDF test."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
from prepare_rx_primitive_wrapper import build


def run(export_dir, output_dir, vivado_bin):
    export_dir, output_dir, vivado_bin = map(lambda p:Path(p).resolve(),(export_dir,output_dir,vivado_bin))
    root=Path(__file__).resolve().parents[1]
    wrapper=build(export_dir,output_dir)
    tb=root/'verification/tb/ualink_optical_ddr_rx_tb.sv'
    commands=[['xvlog','--sv','--define','MAPPED_PRIMITIVES',str(export_dir/'ualink_optical_ddr_rx_mapped.v'),str(wrapper),str(tb),str(vivado_bin.parent/'data/verilog/src/glbl.v')],
              ['xelab','-L','unisims_ver','ualink_optical_ddr_rx_tb','glbl','-s','c32_primitive','-mt','4'],
              ['xsim','c32_primitive','-runall','-log','simulation.log']]
    for cmd in commands:
        proc=subprocess.run([str(vivado_bin/cmd[0])]+cmd[1:],cwd=output_dir,capture_output=True,text=True,timeout=900)
        log=proc.stdout+proc.stderr;(output_dir/(cmd[0]+'-console.log')).write_text(log)
        if proc.returncode or re.search(r'Fatal:|FATAL:|ERROR:|Error:',log):
            raise RuntimeError(cmd[0]+' failed; see '+str(output_dir/(cmd[0]+'-console.log')))
    log=(output_dir/'xsim-console.log').read_text()
    if 'PASS OPTICAL_DDR_RX real_HIFM_writer_fence frames=87' not in log or 'SCOPE MAPPED_PRIMITIVE_FUNCTIONAL no_SDF' not in log:
        raise RuntimeError('missing bounded mapped-model PASS')
    receipt={'scope':'C32_actual_mapped_cell_FUNCTIONAL_AMD_unisims_no_SDF_not_whole_system',
             'simulation_log':'simulation.log','tb_sha256':hashlib.sha256(tb.read_bytes()).hexdigest(),
             'positive_frames':87,'internal_alias_callback_and_fence_retirement_checks':'RTL_ONLY_NOT_IN_MAPPED_MODE',
             'boundary_cut_sha256':hashlib.sha256((output_dir/'boundary-cut.json').read_bytes()).hexdigest()}
    (output_dir/'result.json').write_text(json.dumps(receipt,indent=2)+'\n')
    print('PASS C32_MAPPED_PRIMITIVE_FUNCTIONAL frames=87 no_SDF_not_system')


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('export_dir');parser.add_argument('fresh_output_dir');parser.add_argument('--vivado-bin',required=True)
    args=parser.parse_args();run(args.export_dir,args.fresh_output_dir,args.vivado_bin)
