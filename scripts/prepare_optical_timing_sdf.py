#!/usr/bin/env python3
"""Exact C43 optical cut adaptation; preserve raw delays and inventory exclusions.

Not a generic SDF parser or a timing signoff tool. Accept only the reviewed
single-line Vivado 2025.2 records and this frozen hierarchy/count profile.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re

CUT = 'ualink_hifm_optical_i/optical_dma/'
CLOCK = 'ualink_hifm_optical_i/pl_clocks/inst/clock_primitive_inst/BUFG_clkout2_inst/O'
TOP = 'ualink_optical_dma_routed'
COUNTS = {'internal':64213, 'clock':9039, 'external_input':3245, 'external_output':1205}


def adapt(text, strict=True):
    counts = Counter()
    excluded = []
    seen = set()
    lines = []
    clock_destinations = []
    for line in text.splitlines(keepends=True):
        if '(INTERCONNECT ' in line:
            m = re.fullmatch(r'(\s*)\(INTERCONNECT (\S+) (\S+) (.+)\)\n?', line)
            if not m:
                raise ValueError('unsupported INTERCONNECT syntax')
            space, source, dest, delay = m.groups()
            if (source, dest) in seen:
                raise ValueError('duplicate connection')
            seen.add((source, dest))
            si, di = source.startswith(CUT), dest.startswith(CUT)
            if si and di:
                counts['internal'] += 1
                lines.append(f'{space}(INTERCONNECT {source[len(CUT):]} {dest[len(CUT):]} {delay})\n')
            elif source == CLOCK and di:
                counts['clock'] += 1
                clock_destinations.append(dest[len(CUT):])
                lines.append(f'{space}(INTERCONNECT clk {dest[len(CUT):]} {delay})\n')
            elif not si and di:
                # Any other external clock source requires a fresh review.
                if re.search(r'/(C|CLK|WCLK|CLKARDCLK|CLKBWRCLK)$', dest):
                    raise ValueError('unreviewed external clock source: '+source)
                counts['external_input'] += 1
                excluded.append(['external_input',source,dest,delay])
            elif si and not di:
                counts['external_output'] += 1
                excluded.append(['external_output',source,dest,delay])
            else:
                raise ValueError('connection outside reviewed boundary')
        elif '(INSTANCE ' in line:
            m = re.fullmatch(r'(\s*)\(INSTANCE ([^\n]*)\)\n?', line)
            if not m:
                raise ValueError('unsupported INSTANCE syntax')
            space, name = m.groups()
            if name:
                if not name.startswith(CUT):
                    raise ValueError('primitive outside cut: '+name)
                counts['primitive_cells'] += 1
                lines.append(f'{space}(INSTANCE {name[len(CUT):]})\n')
            else:
                counts['root_cells'] += 1
                lines.append(line)
        else:
            lines.append(line.replace('"ualink_hifm_optical_wrapper"', '"'+TOP+'"'))
    if strict:
        if any(counts[k] != v for k,v in COUNTS.items()):
            raise ValueError('boundary counts changed: '+str(counts))
        if counts['primitive_cells'] != 18758 or counts['root_cells'] != 1:
            raise ValueError('CELL coverage changed')
        if text.count('(IOPATH ') != 60891 or text.count('(TIMINGCHECK') != 9000:
            raise ValueError('primitive delay/check coverage changed')
    result = ''.join(lines)
    if CUT in result or CLOCK in result or result.count('(INTERCONNECT ') != counts['internal']+counts['clock']:
        raise ValueError('unclassified hierarchy or connection remains')
    if result.count('(IOPATH ') != text.count('(IOPATH ') or result.count('(TIMINGCHECK') != text.count('(TIMINGCHECK'):
        raise ValueError('primitive timing records changed')
    return result, dict(counts), excluded, clock_destinations


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('raw'); p.add_argument('output'); a = p.parse_args()
    raw = Path(a.raw).read_bytes()
    s, counts, excluded, clocks = adapt(raw.decode())
    out = Path(a.output)
    with out.open('x') as f: f.write(s)
    receipt = {'raw_sha256':hashlib.sha256(raw).hexdigest(),
               'adapted_sha256':hashlib.sha256(s.encode()).hexdigest(),
               'clock_source':CLOCK, 'clock_model_port':'clk', 'counts':counts,
               'clock_destinations':clocks, 'excluded_protocol_model_connections':excluded,
               'scope':'PL_INTERNAL_AND_REAL_BUFG_TO_SINK_WIRES_NOT_EXTERNAL_DATA_ROUTES',
               'timing_simulation':'NOT_RUN'}
    with Path(str(out)+'.json').open('x') as f: json.dump(receipt,f,indent=2);f.write('\n')


if __name__ == '__main__': main()
