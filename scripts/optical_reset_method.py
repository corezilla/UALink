"""C44 scope-only loader. The actual RESET remap method stays in HIFM."""
import hashlib
from pathlib import Path

SHA='cbfa2edfbab1e2bbb2d46efc679af13d843768f3210ac5ac018b4897a3088e74'


def load(path):
    raw=Path(path).read_bytes()
    if hashlib.sha256(raw).hexdigest()!=SHA:raise ValueError('HIFM reset method changed')
    text=raw.decode();start='set_property CONTROL_SET_REMAP RESET $fc4_reset_cells'
    end='puts "FC4_ACC_ALIGN_GROUNDED=[llength $fc4_reset_cells]"'
    if text.count(start)!=1 or text.count(end)!=1:raise ValueError('method boundaries changed')
    body=text[text.index(start):text.index(end)]
    if 'opt_design -property_opt_only' not in body or 'ne "GND"' not in body:
        raise ValueError('required original implementation/validation missing')
    return body


if __name__=='__main__':
    import sys
    sys.stdout.write(load(sys.argv[1]))
