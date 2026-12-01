"""Single READ checker RTL tests; not the multi-tag/atomic scoreboard."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'), 'RTL simulator unavailable')
class ReadCheckerTests(unittest.TestCase):
    def test_read_checker(self):
        with tempfile.TemporaryDirectory() as temp:
            for tags in (1, 128):
                with self.subTest(tags=tags):
                    image = Path(temp) / str(tags)
                    build = subprocess.run(['iverilog', '-g2012', '-s', 'ualink_read_checker_tb',
                                            f'-Pualink_read_checker_tb.TAG_COUNT={tags}', '-o', str(image),
                                            str(ROOT / 'rtl/test/ualink_read_checker.sv'),
                                            str(ROOT / 'verification/tb/ualink_read_checker_tb.sv')],
                                           capture_output=True, text=True)
                    self.assertEqual(build.returncode, 0, build.stderr)
                    run = subprocess.run(['vvp', str(image)], capture_output=True, text=True, timeout=60)
                    self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
                    self.assertIn(f'PASS read checker TAG_COUNT={tags} cases=771', run.stdout)


if __name__ == '__main__':
    unittest.main()
