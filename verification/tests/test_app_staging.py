"""C04 actual RTL simulation; single-slot leaves, not full Core admission."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'), 'RTL simulator unavailable')
class AppStagingTests(unittest.TestCase):
    def run_leaf(self, module):
        with tempfile.TemporaryDirectory() as temp:
            for tags in (1, 128):
                with self.subTest(tags=tags):
                    image = Path(temp) / f'{module}-{tags}'
                    top = module + '_tb'
                    compile_result = subprocess.run(
                        ['iverilog', '-g2012', '-s', top, f'-P{top}.TAG_COUNT={tags}', '-o', str(image),
                         str(ROOT / f'rtl/endpoint/{module}.sv'),
                         str(ROOT / f'verification/tb/{top}.sv')], capture_output=True, text=True)
                    self.assertEqual(compile_result.returncode, 0, compile_result.stderr)
                    run = subprocess.run(['vvp', str(image)], capture_output=True, text=True, timeout=30)
                    self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
                    self.assertIn(f'TAG_COUNT={tags}', run.stdout)

    def test_request_collector(self):
        self.run_leaf('ualink_request_collector')

    def test_response_hold(self):
        self.run_leaf('ualink_response_hold')
