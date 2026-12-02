#!/usr/bin/env python3
"""C32 measured-cell functional cut: bypass only the explicit probe registers.

Raw AMD exports remain untouched. Parent constants/LUT/clock and the exported
DUT are preserved. This wrapper is not the routed fixture or an SDF model.
"""
from collections import Counter
import hashlib
import json
from pathlib import Path
import re


def build(export_dir, output_dir):
    export_dir, output_dir = Path(export_dir), Path(output_dir)
    if output_dir.exists():
        raise ValueError('fresh wrapper output required')
    receipt = dict(line.split('=', 1) for line in (export_dir/'export.txt').read_text().splitlines() if '=' in line)
    core, parent = export_dir/'ualink_optical_ddr_rx_mapped.v', export_dir/'registered_probe.v'
    for path, key in [(core, 'NETLIST_SHA256'), (parent, 'PARENT_NETLIST_SHA256')]:
        if hashlib.sha256(path.read_bytes()).hexdigest() != receipt[key]:
            raise ValueError('raw export changed: '+str(path))
    if receipt['ROUTED_DCP_SHA256'] != 'd3b3e44dbcb20615445871f732b2c7f086f96320a393ef4c8fdb483630a41e48':
        raise ValueError('unreviewed C32 checkpoint')
    text = parent.read_text()
    match = re.search(r'module ualink_optical_ddr_rx_probe\b.*?endmodule', text, re.S)
    if not match:
        raise ValueError('actual registered probe module missing')
    root = match[0][:-len('endmodule')]
    statements = root.split(';')
    header = statements.pop(0).replace('module ualink_optical_ddr_rx_probe', 'module ualink_optical_ddr_rx', 1)
    ports = {}
    for statement in statements:
        m = re.fullmatch(r'\s*(input|output)\s+(?:\[[^]]+\])?\s*(\w+)\s*', statement)
        if m:
            ports[m[2]] = m[1]
    aliases = {}
    for statement in statements:
        m = re.fullmatch(r'\s*assign\s+(\w+)\[(\d+):(\d+)\]\s*=\s*\\\^(\w+)\s+\[(\d+):(\d+)\]\s*', statement)
        if m:
            if (m[1],m[2],m[3]) != (m[4],m[5],m[6]):
                raise ValueError('non-identity parent alias')
            aliases[m[1]]=(int(m[2]),int(m[3]))
    if aliases != {'awlen':(2,0),'result_error':(2,0),'w_accepted_bytes':(31,6)}:
        raise ValueError('actual parent output aliases changed: '+str(aliases))
    result = [header+';']; cuts = []; kept = Counter()
    for statement in statements:
        if not statement.strip():
            continue
        plain = re.sub(r'\(\*.*?\*\)', '', statement, flags=re.S).strip()
        kind = re.match(r'\w+', plain)[0]
        if kind in ('input', 'output', 'wire', 'assign'):
            result.append(statement+';')
        elif kind == 'FDRE':
            # The only reviewed sequential cells in the probe parent are its
            # unconditional I/O measurement registers, all INIT=0/C=bclk/CE=1/R=0.
            m = re.fullmatch(r"FDRE\s*#\(\s*\.INIT\(1'b0\)\s*\)\s*(\S+)\s*\((.*)\)", plain, re.S)
            if not m:
                raise ValueError('unexpected boundary register syntax: '+plain[:180])
            name = m[1].lstrip('\\')
            owner = re.fullmatch(r'(\w+)_q_reg(?:\[\d+\])?', name)
            pins = {p:v.strip() for p,v in re.findall(r'\.(\w+)\(([^()]*)\)', m[2])}
            if not owner or owner[1] not in ports or set(pins) != {'C','CE','D','Q','R'} or pins['C'] != 'bclk' or pins['CE'] != "1'b1" or pins['R'] != "1'b0":
                raise ValueError('not an unconditional explicit probe register: '+name)
            endpoint = pins['D'] if ports[owner[1]] == 'input' else pins['Q']
            direct = re.fullmatch(re.escape(owner[1])+r'(?:\[\d+\])?', endpoint)
            alias = re.fullmatch(r'\\\^'+re.escape(owner[1])+r'\s*\[(\d+)\]', endpoint)
            alias_ok = ports[owner[1]] == 'output' and alias and owner[1] in aliases and aliases[owner[1]][1] <= int(alias[1]) <= aliases[owner[1]][0]
            if not direct and not alias_ok:
                raise ValueError('unexpected public boundary connection: '+name+' '+endpoint)
            result.append(f"\n  assign {pins['Q']} = {pins['D']} ;")
            cuts.append({'cell':name, 'direction':ports[owner[1]], 'D':pins['D'], 'Q':pins['Q']})
        elif kind in {'GND', 'VCC', 'LUT1', 'BUFGCE', 'ualink_optical_ddr_rx'}:
            if kind == 'ualink_optical_ddr_rx':
                statement = re.sub(r'\bualink_optical_ddr_rx\b', 'ualink_optical_ddr_rx_mapped_core', statement, count=1)
            kept[kind] += 1;result.append(statement+';')
        else:
            raise ValueError('unreviewed parent cell type: '+kind)
    if len(cuts) != 1390 or kept != Counter({'GND':1,'VCC':1,'LUT1':1,'BUFGCE':1,'ualink_optical_ddr_rx':1}):
        raise ValueError('actual parent inventory changed: '+str((len(cuts), kept)))
    output_dir.mkdir(parents=True)
    wrapper = output_dir/'ualink_optical_ddr_rx_boundary.v'
    wrapper.write_text('// Derived FUNCTIONAL cut; 1390 explicit probe I/O FFs bypassed. No SDF claim.\n'+ '\n'.join(result)+'\nendmodule\n')
    (output_dir/'boundary-cut.json').write_text(json.dumps({'scope':'actual_C32_cell_and_parent_combinational_logic_no_probe_IO_FF_delays_no_SDF',
        'kept_parent_cells':dict(kept),'observed_output_aliases':aliases,'raw_core_sha256':receipt['NETLIST_SHA256'],'raw_parent_sha256':receipt['PARENT_NETLIST_SHA256'],
        'wrapper_sha256':hashlib.sha256(wrapper.read_bytes()).hexdigest(),'cuts':cuts},indent=2)+'\n')
    return wrapper


if __name__ == '__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('export_dir');parser.add_argument('fresh_output_dir')
    args=parser.parse_args();print(build(args.export_dir,args.fresh_output_dir))
