"""C33 actual HIFM CSR, DMA, writer/fence, independent end-to-end byte oracle."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
HIFM=Path(os.environ.get('HIFM_ROOT',ROOT.parent/'HIFM/DATA/hifm-system-main'))/'firmware/acu-fpga/src/rtl'
from test_optical_ddr_rx import HASHES
VENDOR_HASHES={'axil_register.v':'b58a923af874e3600727f214897cee868591487d8c00317603e5f232d9f2fa07','axil_register_rd.v':'ae1a35af8be25b3fa0f2245ce0ca33287f566279ea5bcf04d822d417ffa5f463','axil_register_wr.v':'af7fd3bc697c3e2d8e921105bf33fab62199a211e4aca031ba28bf08054b6563','axi_dma_rd.v':'8e3aa3b58d8a9d92bb1ce701064ed0faa1871fe31ac035221b152b1875098958'}
SOURCES=[HIFM/'vendor/verilog-axi'/n for n in ['axil_register.v','axil_register_rd.v','axil_register_wr.v','axi_dma_rd.v']]+[HIFM/'fc4'/n for n in HASHES]
@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp') and all(p.is_file() for p in SOURCES),'requires actual HIFM and Icarus')
class OpticalDmaTests(unittest.TestCase):
    def run_rtl(self,change=None):
        for n,sha in HASHES.items():self.assertEqual(hashlib.sha256((HIFM/'fc4'/n).read_bytes()).hexdigest(),sha)
        for n,sha in VENDOR_HASHES.items():self.assertEqual(hashlib.sha256((HIFM/'vendor/verilog-axi'/n).read_bytes()).hexdigest(),sha)
        with tempfile.TemporaryDirectory() as temp:
            tmp=Path(temp);text=(ROOT/'rtl/platform/ualink_optical_dma.sv').read_text()
            if change:
                old,new=change;self.assertEqual(text.count(old),1);text=text.replace(old,new)
            (tmp/'dut.sv').write_text(text)
            build=subprocess.run(['iverilog','-g2012','-s','ualink_optical_dma_tb','-o',str(tmp/'run')]+[str(p) for p in SOURCES]+[str(ROOT/'rtl/platform'/n) for n in ['ualink_hifm_prefetch.sv','ualink_optical_ddr_tx.sv','ualink_optical_ddr_rx.sv']]+[str(tmp/'dut.sv'),str(ROOT/'verification/tb/ualink_optical_dma_tb.sv')],capture_output=True,text=True)
            self.assertEqual(build.returncode,0,build.stdout+build.stderr)
            return subprocess.run(['vvp',str(tmp/'run')],capture_output=True,text=True,timeout=60)
    def test_management_and_bidirectional_buffers(self):
        run=self.run_rtl();self.assertEqual(run.returncode,0,run.stdout+run.stderr);print(run.stdout.strip())
    def test_reject_lifecycle_and_CSR_mutants(self):
        cases=[(('wire tx_config=!tx_busy && !tx_result && !tx_fault;', 'wire tx_config=!tx_busy && !tx_result && !tx_fault && !rx_busy;'),'CSR B response'),
               (('if(write_response!=0)write_rejected<=1;', "if(1'b0)write_rejected<=1;"),'posted rejection not observable'),
               (('!tx_config || a_wdata>2047','!tx_config || a_wdata>4095'),'CSR B response'),
               (('!tx_config || a_wdata>255','!tx_config || a_wdata>511'),'CSR B response'),
               (('if(write_response==0 && a_wstrb!=0)', 'if(write_response==0)'),'CSR read'),
               (("a_awaddr==12'h020 && a_wdata==2 && tx_result", "a_awaddr==12'h020 && a_wdata==2 && tx_result && !tx_fault"),'CSR B response'),
               (('app_rx_valid && app_rx_ready && app_rx_last && rx_tail_count', 'app_tx_valid && app_tx_ready && app_tx_last && rx_tail_count'),'CSR read'),
               (('!rx_config || a_wdata>2047','!rx_config || a_wdata>4095'),'CSR B response'),
               (("tx_go && tx_go_count!=32'hffffffff", 'tx_go'),'CSR read'),
               (('.lease_base(RX_BASE)', '.lease_base(TX_BASE)'),'RX independent byte/padding mismatch')]
        for change,reason in cases:
            with self.subTest(change=change):
                run=self.run_rtl(change);self.assertNotEqual(run.returncode,0,run.stdout+run.stderr)
                self.assertIn(reason,run.stdout);print('MUTATION DETECTED OPTICAL_DMA',reason)
