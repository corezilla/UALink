import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class TagTableTests(unittest.TestCase):
    def test_lifecycle_and_quarantine(self):
        with tempfile.TemporaryDirectory() as temp:
            for count in (1,3,128):
                with self.subTest(tags=count):
                    image=Path(temp)/str(count)
                    run=subprocess.run(['iverilog','-g2012','-s','ualink_tag_table_tb',
                        f'-Pualink_tag_table_tb.TAG_COUNT={count}','-o',str(image),
                        str(ROOT/'rtl/endpoint/ualink_tag_table.sv'),str(ROOT/'verification/tb/ualink_tag_table_tb.sv')],capture_output=True,text=True)
                    self.assertEqual(run.returncode,0,run.stderr)
                    result=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=30)
                    self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                    self.assertIn(f'PASS tag table TAG_COUNT={count}',result.stdout)
