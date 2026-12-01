"""Generator source integrity and 64-bit capability regression fixtures."""
import importlib.util
import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('abi_generator', ROOT / 'scripts/generate_shell_abi.py')
generator = importlib.util.module_from_spec(spec)
spec.loader.exec_module(generator)


class GeneratorTests(unittest.TestCase):
    def fixture(self, directory, mutate):
        data = json.loads(generator.SOURCE.read_text())
        mutate(data)
        source = directory / 'source.json'
        source.write_text(json.dumps(data))
        return generator.products(source)

    def test_invalid_source_rejected(self):
        changes = [
            lambda d: d['capability_bits'].update(BAD=64),
            lambda d: d['capability_bits'].update(BAD=-1),
            lambda d: d['capability_bits'].update(BAD=True),
            lambda d: d['capability_bits'].update(BAD=0),
            lambda d: d['descriptor_flag_bits'].update(BAD=32),
            lambda d: d['registers'].append(dict(name='CAPABILITIES_LO', offset=0, bits=32)),
        ]
        with tempfile.TemporaryDirectory() as temp:
            for mutate in changes:
                with self.subTest(mutate=mutate), self.assertRaises(ValueError):
                    self.fixture(Path(temp), mutate)

    @unittest.skipUnless(shutil.which('cc'), 'C compiler unavailable')
    def test_high_capability_c(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            products = self.fixture(temp, lambda d: d['capability_bits'].update(HIGH_TEST=40, LAST_TEST=63))
            header = next(s for p, s in products.items() if p.suffix == '.h')
            (temp / 'ualink_shell_abi.h').write_text(header)
            (temp / 'check.c').write_text('''#include "ualink_shell_abi.h"
_Static_assert(UALINK_CAP_HIGH_TEST == (UINT64_C(1) << 40), "high");
_Static_assert(UALINK_CAP_LAST_TEST == (UINT64_C(1) << 63), "last");
_Static_assert((UALINK_CAP_MASK >> 63) == 1, "mask");
int main(void) { return 0; }
''')
            subprocess.run(['cc', '-std=c11', '-Wall', '-Wextra', '-Werror', '-fsyntax-only',
                            str(temp / 'check.c')], check=True, capture_output=True)

    @unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'), 'RTL simulator unavailable')
    def test_high_capability_sv(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            products = self.fixture(temp, lambda d: d['capability_bits'].update(HIGH_TEST=40, LAST_TEST=63))
            (temp / 'pkg.sv').write_text(next(s for p, s in products.items() if p.suffix == '.sv'))
            (temp / 'tb.sv').write_text('''module tb;
import ualink_shell_abi_pkg::*;
initial begin
 if (CAP_HIGH_TEST !== (64'h1 << 40) || CAP_LAST_TEST !== (64'h1 << 63) ||
     (CAP_MASK >> 63) !== 64'h1) $fatal(1,"truncated");
 $display("PASS high capability"); $finish;
end
endmodule
''')
            subprocess.run(['iverilog', '-g2012', '-s', 'tb', '-o', str(temp / 'image'),
                            str(temp / 'pkg.sv'), str(temp / 'tb.sv')], check=True, capture_output=True)
            run = subprocess.run(['vvp', str(temp / 'image')], check=True, capture_output=True, text=True)
            self.assertIn('PASS high capability', run.stdout)
