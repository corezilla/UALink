import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class Add64CheckerTests(unittest.TestCase):
    def test_old_value_set_and_unknown(self):
        with tempfile.TemporaryDirectory() as temp:
            image=Path(temp)/'audit'
            run=subprocess.run(['iverilog','-g2012','-s','ualink_add64_checker_tb','-o',str(image),
                str(ROOT/'rtl/test/ualink_add64_checker.sv'),str(ROOT/'verification/tb/ualink_add64_checker_tb.sv')],capture_output=True,text=True)
            self.assertEqual(run.returncode,0,run.stderr)
            result=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=30)
            self.assertEqual(result.returncode,0,result.stdout+result.stderr)
            self.assertIn('PASS ADD64 audit',result.stdout)
