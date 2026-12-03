#!/usr/bin/env bash
# C42 single-primitive diagnostic only. Run in a fresh copy of this directory.
set -euo pipefail
export LOCPATH=/home/a7048/tools/fc4-python/locales
vivado_bin=/home/a7048/tools/amd/2025.2/Vivado/bin
"$vivado_bin/xvlog" --sv probe.sv "$vivado_bin/../data/verilog/src/glbl.v" > compile-safe.log 2>&1
"$vivado_bin/xelab" -mt 4 -L simprims_ver timing_library_probe glbl -s timing-safe --sdfmax /timing_library_probe=probe.sdf > elaborate-timing-safe.log 2>&1
"$vivado_bin/xsim" timing-safe --runall > simulate-timing-safe.log 2>&1
"$vivado_bin/xvlog" --sv -d VIOLATE probe.sv > compile-bad.log 2>&1
"$vivado_bin/xelab" -mt 4 -L simprims_ver timing_library_probe glbl -s timing-bad --sdfmax /timing_library_probe=probe.sdf > elaborate-timing-bad.log 2>&1
"$vivado_bin/xsim" timing-bad --runall > simulate-timing-bad.log 2>&1
python3 - <<'PY'
from pathlib import Path
safe = Path('simulate-timing-safe.log').read_text()
bad = Path('simulate-timing-bad.log').read_text()
for kind in ('safe', 'bad'):
    assert 'SDF backannotation was successful' in Path(f'elaborate-timing-{kind}.log').read_text()
    text = Path(f'simulate-timing-{kind}.log').read_text()
    assert 'TIMING_LIBRARY_PROBE_FINISHED q=0' in text
    assert not any(token in text for token in ('ERROR:', 'Fatal:', 'Error:'))
assert 'Timing violation' not in safe and 'NOTIFIER_X_OBSERVED' not in safe
assert bad.count('Timing violation') == 2
assert '$setup violation detected' in bad and '$hold violation detected' in bad
# The shipped FDRE model declares notifier1 but does not use it to assign Q.
# Reject timing violations from logs; a normal final Q cannot waive them.
print('FDRE_TIMING_LIBRARY_DIAGNOSTIC_PASS_NOT_DUT_SDF_ACCEPTANCE')
PY
