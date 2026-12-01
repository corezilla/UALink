"""C03 RTL simulation against independently enumerated accounting transitions."""
import random
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def rows(capacity):
    if capacity <= 6:
        states = ((f, g, l, capacity-f-g-l)
                  for f in range(capacity+1)
                  for g in range(capacity-f+1)
                  for l in range(capacity-f-g+1))
        for f, g, l, o in states:
            for grant in range(f+1):
                for reserve in range(f-grant+1):
                    for arrive in range(g+1):
                        for commit in range(l+1):
                            for cancel in range(l-commit+1):
                                for release in range(o+1):
                                    yield (f,g,l,o,grant,reserve,arrive,commit,cancel,release)
    else:
        rng = random.Random(0x55414c)
        for _ in range(512):
            cuts = sorted(rng.randrange(capacity+1) for _ in range(3))
            f, g, l, o = cuts[0], cuts[1]-cuts[0], cuts[2]-cuts[1], capacity-cuts[2]
            grant = rng.randrange(f+1)
            reserve = rng.randrange(f-grant+1)
            commit = rng.randrange(l+1)
            yield (f,g,l,o,grant,reserve,rng.randrange(g+1),commit,
                   rng.randrange(l-commit+1),rng.randrange(o+1))
        yield (0,capacity,0,0,0,0,capacity,0,0,0)
        yield (0,0,0,capacity,0,0,0,0,0,capacity)


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'), 'Icarus Verilog/vvp unavailable')
class LedgerRtlTests(unittest.TestCase):
    def test_parameterized_event_conservation(self):
        total = 0
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            for capacity in (1,2,3,4,5,6,128):
                with self.subTest(capacity=capacity):
                    vector = temp / f'events-{capacity}.txt'
                    count = 0
                    with vector.open('w') as output:
                        for row in rows(capacity):
                            # Independently route tokens between four named bins.
                            names = ('free', 'granted', 'reserved', 'occupied')
                            state = dict(zip(names, row[:4]))
                            grant,reserve,arrive,commit,cancel,release = row[4:]
                            for source, dest, amount in (
                                ('free','granted',grant), ('free','reserved',reserve),
                                ('granted','occupied',arrive), ('reserved','occupied',commit),
                                ('reserved','free',cancel), ('occupied','free',release)):
                                state[source] -= amount
                                state[dest] += amount
                            self.assertEqual(sum(state.values()), capacity)
                            self.assertGreaterEqual(min(state.values()), 0)
                            expected = tuple(state[name] for name in names)
                            output.write(' '.join(str(x) for x in row + expected) + '\n')
                            count += 1
                    image = temp / f'ledger-{capacity}.vvp'
                    subprocess.run(['iverilog', '-g2012', '-s', 'ualink_resource_ledger_tb',
                                    f'-Pualink_resource_ledger_tb.CAPACITY={capacity}', '-o', str(image),
                                    str(ROOT / 'rtl/endpoint/ualink_resource_ledger.sv'),
                                    str(ROOT / 'verification/tb/ualink_resource_ledger_tb.sv')], check=True,
                                   capture_output=True, text=True)
                    run = subprocess.run(['vvp', str(image), '+vectors=' + str(vector)],
                                         capture_output=True, text=True, timeout=60)
                    self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
                    self.assertIn(f'PASS capacity={capacity} cases={count}', run.stdout)
                    total += count
            self.assertEqual(total, 8007 + 514)

    def test_generated_sv_package(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            tb = temp / 'abi_pkg_tb.sv'
            tb.write_text('''module abi_pkg_tb;
import ualink_shell_abi_pkg::*;
initial begin
 if (ABI_VERSION != 32'h00010004 || REG_TARGET_COMMAND != 32'h128 ||
     DESCRIPTOR_BYTES != 64 || RESULT_BYTES != 128 ||
     RESULT_FLAG_COMPARE_VALUES_VALID != 8) $fatal(1, "ABI package mismatch");
 $display("PASS ABI package"); $finish;
end
endmodule
''')
            image = temp / 'abi.vvp'
            subprocess.run(['iverilog', '-g2012', '-s', 'abi_pkg_tb', '-o', str(image),
                            str(ROOT / 'rtl/interfaces/generated/ualink_shell_abi_pkg.sv'), str(tb)],
                           check=True, capture_output=True, text=True)
            result = subprocess.run(['vvp', str(image)], capture_output=True, text=True, check=True)
            self.assertIn('PASS ABI package', result.stdout)


if __name__ == '__main__':
    unittest.main()
