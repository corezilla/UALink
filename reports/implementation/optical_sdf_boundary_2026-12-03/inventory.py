"""Read-only inventory of this C41 Vivado export probe, not an SDF validator.

Run on A7048: python3 inventory.py <probe-directory> <C40-export-directory>
Only counts the single-line INTERCONNECT records produced by this tool version.
Never rewrites SDF, netlists, or delay values.
"""
import hashlib
import json
from pathlib import Path
import re
import sys

probe, previous = map(Path, sys.argv[1:])
prefix = 'ualink_hifm_optical_i/optical_dma/'
clock_source = ('ualink_hifm_optical_i/pl_clocks/inst/'
                'clock_primitive_inst/BUFG_clkout2_inst/O')
result = {'scope': 'EXPORT_BOUNDARY_AUDIT_ONLY_NOT_SDF_SIMULATION', 'files': {}}
for name, path in [('cell', previous/'fast.sdf'), ('both', probe/'both.sdf'),
                   ('filter', probe/'filter.sdf')]:
    data = path.read_bytes()
    text = data.decode()
    records = re.findall(r'^\s*\(INTERCONNECT (\S+) (\S+) (.+)\)$', text, re.M)
    assert len(records) == text.count('(INTERCONNECT '), 'unsupported record format'
    inside_clocks = [(s, d, delay) for s, d, delay in records
                     if s == clock_source and d.startswith(prefix)]
    outside_clocks = [(s, d, delay) for s, d, delay in records
                      if s == clock_source and not d.startswith(prefix)]
    result['files'][name] = {
        'path': str(path), 'sha256': hashlib.sha256(data).hexdigest(),
        'bytes': len(data), 'interconnect_records': len(records),
        'cell_records': len(re.findall(r'^\(CELL\s*$', text, re.M)),
        'iopath_records': text.count('(IOPATH '),
        'timingcheck_blocks': text.count('(TIMINGCHECK'),
        'external_APP_clock_to_cut_records': len(inside_clocks),
        'external_APP_clock_to_other_records': len(outside_clocks),
        'clock_sample': inside_clocks[:3],
    }
    if name in ('cell', 'both'):
        # -cell names are relative. Reject any unnoticed clock INTERCONNECT.
        assert not any('clk' in s.lower() for s, d, delay in records)
        normalized = sorted(line for line in text.splitlines()
                            if not line.startswith('(DATE '))
        if name == 'cell':
            cell_normalized = normalized
        else:
            # Vivado can reorder CELL blocks. This is a text inventory only,
            # deliberately not a semantic SDF equivalence assertion.
            result['both_and_cell_same_line_multiset_except_date'] = normalized == cell_normalized
assert result['files']['filter']['external_APP_clock_to_cut_records'] > 0
assert result['files']['cell']['external_APP_clock_to_cut_records'] == 0
result['timing_acceptance'] = 'NOT_RUN'
print(json.dumps(result, indent=2))
