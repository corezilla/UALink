"""Real HIFM read DMA, independent byte oracle, held ownership and AXI errors."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT = Path(__file__).resolve().parents[2]
HIFM = Path(os.environ.get('HIFM_ROOT', ROOT.parent/'HIFM/DATA/hifm-system-main'))
DMA = HIFM/'firmware/acu-fpga/src/rtl/vendor/verilog-axi/axi_dma_rd.v'
@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp') and DMA.is_file(), 'requires Icarus and actual HIFM DMA source')
class PrefetchTests(unittest.TestCase):
    def run_rtl(self, source):
        with tempfile.TemporaryDirectory() as d:
            binary = Path(d)/'run'
            subprocess.run(['iverilog','-g2012','-s','ualink_hifm_prefetch_tb','-o',str(binary),str(DMA),
                str(source),str(ROOT/'verification/tb/ualink_hifm_prefetch_tb.sv')], check=True, capture_output=True, text=True)
            return subprocess.run(['vvp',str(binary)],capture_output=True,text=True,timeout=60)

    def test_real_dma_data_errors_and_buffer_ownership(self):
        self.assertEqual(hashlib.sha256(DMA.read_bytes()).hexdigest(), '8e3aa3b58d8a9d92bb1ce701064ed0faa1871fe31ac035221b152b1875098958', 'HIFM DMA changed; review new input before claiming this binding')
        run = self.run_rtl(ROOT/'rtl/platform/ualink_hifm_prefetch.sv')
        self.assertEqual(run.returncode,0,run.stdout+run.stderr)
        self.assertIn('PASS HIFM_PREFETCH completed=842',run.stdout)
        print(run.stdout.strip())

    def test_detect_withdrawal_of_stalled_axi_offer(self):
        source = (ROOT/'rtl/platform/ualink_hifm_prefetch.sv').read_text()
        old = 'assign arvalid=!rst && ar_offer;'
        self.assertEqual(source.count(old),1)
        with tempfile.TemporaryDirectory() as d:
            mutant = Path(d)/'mutant.sv'
            mutant.write_text(source.replace(old, 'assign arvalid=!rst && !fault && !violation && ar_offer;'))
            run = self.run_rtl(mutant)
            self.assertNotEqual(run.returncode,0,run.stdout+run.stderr)
            self.assertIn('fault withdrew stalled AXI offer',run.stdout)
            print('MUTATION DETECTED stalled_AXI_offer_withdrawal')
