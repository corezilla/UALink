"""Integration with actual XPM; MAC user-port stimulus, not a MAC model."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]


@unittest.skipUnless(all(shutil.which(x) for x in ('xvlog', 'xelab', 'xsim')),
                     'actual Vivado/XPM simulator unavailable')
class MrmacDatapathTests(unittest.TestCase):
    def test_real_xpm_duplex_user_interface(self):
        with tempfile.TemporaryDirectory() as run_dir:
            result = subprocess.run(['bash', str(ROOT/'scripts/ma_x3_mrmac_datapath_sim.sh')],
                                    cwd=run_dir, capture_output=True, text=True, timeout=300)
            self.assertEqual(result.returncode, 0, result.stdout+result.stderr)
            self.assertIn('MRMAC_DATAPATH_INTERFACE_SIM_VERIFIED', result.stdout)
