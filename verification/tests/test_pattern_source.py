import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class PatternSourceTests(unittest.TestCase):
    def test_all_patterns_offsets_tails_and_carries(self):
        with tempfile.TemporaryDirectory() as temp:
            for count in (1,128):
                with self.subTest(tags=count):
                    image=Path(temp)/str(count)
                    run=subprocess.run(['iverilog','-g2012','-s','ualink_pattern_source_tb',
                        f'-Pualink_pattern_source_tb.TAG_COUNT={count}','-o',str(image),
                        str(ROOT/'rtl/test/ualink_pattern_source.sv'),str(ROOT/'verification/tb/ualink_pattern_source_tb.sv')],capture_output=True,text=True)
                    self.assertEqual(run.returncode,0,run.stderr)
                    result=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=60)
                    self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                    self.assertIn(f'PASS pattern source TAG_COUNT={count} cases=2718',result.stdout)
