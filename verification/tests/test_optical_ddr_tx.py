"""Actual HIFM DMA and independent address-derived byte oracle; no native IP substitute."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
HIFM=Path(os.environ.get('HIFM_ROOT',ROOT.parent/'HIFM/DATA/hifm-system-main'))
DMA=HIFM/'firmware/acu-fpga/src/rtl/vendor/verilog-axi/axi_dma_rd.v'
@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp') and DMA.is_file(),'requires Icarus and frozen actual HIFM DMA')
class OpticalDdrTxTests(unittest.TestCase):
    def run_rtl(self,change=None):
        self.assertEqual(hashlib.sha256(DMA.read_bytes()).hexdigest(),'8e3aa3b58d8a9d92bb1ce701064ed0faa1871fe31ac035221b152b1875098958')
        with tempfile.TemporaryDirectory() as temp:
            tmp=Path(temp);text=(ROOT/'rtl/platform/ualink_optical_ddr_tx.sv').read_text()
            if change:
                old,new=change;self.assertEqual(text.count(old),1);text=text.replace(old,new)
            (tmp/'dut.sv').write_text(text)
            built=subprocess.run(['iverilog','-g2012','-s','ualink_optical_ddr_tx_tb','-o',str(tmp/'run'),str(DMA),str(ROOT/'rtl/platform/ualink_hifm_prefetch.sv'),str(tmp/'dut.sv'),str(ROOT/'verification/tb/ualink_optical_ddr_tx_tb.sv')],capture_output=True,text=True)
            self.assertEqual(built.returncode,0,built.stdout+built.stderr)
            return subprocess.run(['vvp',str(tmp/'run')],capture_output=True,text=True,timeout=60)
    def test_real_dma_framing_and_unknown_ownership(self):
        run=self.run_rtl();self.assertEqual(run.returncode,0,run.stdout+run.stderr)
        self.assertIn('PASS OPTICAL_DDR_TX real_HIFM_DMA frames=199',run.stdout);print(run.stdout.strip())
    def test_detect_corrupt_packing_early_tail_and_fault_withdrawal(self):
        cases=[(('16:reservoir[639:128]<=pre_data;','16:reservoir[511:0]<=pre_data;'),'DDR byte mismatch'),
               (('assign app_last=tx_remaining<=48;','assign app_last=block_remaining<=64;'),'frame keep mismatch'),
               (('DRAIN:if(tx_fire && app_last)','DRAIN:if(tx_offer && app_last)'),'QUEUED result incorrect'),
               (('assign app_valid=!rst && tx_offer;','assign app_valid=!rst && tx_offer && !fault;'),'fault withdrew/changed held app offer'),
               (('{53\'b0,tx_remaining}<=size_q-offset_q',"1'b1"),'whole frame range not rejected before DDR'),
               (('if(result_valid && result_ready)result_valid<=0;', 'if(result_valid && result_ready)begin result_valid<=0;fault<=0;state<=IDLE;end'),'consume recovered quarantine'),
               (('if(active)begin',"if(1'b1)begin"),'late source fault rewrote held QUEUED result'),
               (('active || (state==QUARANTINE && result_unknown)','active || state==QUARANTINE'),'late source fault rewrote held QUEUED result')]
        for change,reason in cases:
            with self.subTest(change=change):
                run=self.run_rtl(change);self.assertNotEqual(run.returncode,0,run.stdout+run.stderr)
                self.assertIn(reason,run.stdout);print('MUTATION DETECTED OPTICAL_DDR_TX',reason)
