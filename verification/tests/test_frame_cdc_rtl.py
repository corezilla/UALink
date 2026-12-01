"""Actual AMD XPM regression, enabled only in a loaded Vivado environment.

No portable CDC replacement is used. Local tool absence is an explicit skip;
standalone a7048 runs are recorded separately from the portable suite.
"""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(all(shutil.which(x) for x in ('xvlog', 'xelab', 'xsim')),
                     'actual Vivado/XPM simulator unavailable')
class FrameCDCTests(unittest.TestCase):
    def test_real_xpm_frames_reset_congestion_and_clocks(self):
        with tempfile.TemporaryDirectory() as run_dir:
            result = subprocess.run(['bash', str(ROOT/'scripts/ma_x3_frame_cdc_sim.sh')],
                                    cwd=run_dir, capture_output=True, text=True, timeout=300)
            self.assertEqual(result.returncode, 0, result.stdout+result.stderr)
            self.assertIn('FRAME_CDC_SIM_VERIFIED', result.stdout)
