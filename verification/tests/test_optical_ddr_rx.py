"""Actual HIFM writer/fence; independent AXI/memory model and byte/padding oracle."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
HIFM=Path(os.environ.get('HIFM_ROOT',ROOT.parent/'HIFM/DATA/hifm-system-main'))/'firmware/acu-fpga/src/rtl/fc4'
HASHES={'fc4_fcp_writer.sv':'e7b0f1030f82cd1ee6e95087adadfeaa1f5c335430428f6b2ed94a15cb4e51df',
'fc4_ram_stream.sv':'c39d539a58606d2048bf6a79b91e44049a7e1654107fd00d74b5a648dbf0514f',
'fc4_read_queue.sv':'7695c0431fbf0c79168ff66d8f967acf244c015407de01f1d4a0a34a02fa96f8',
'fc4_axi_fence.sv':'56e7b2027cceb5ab908383cf271f2258614bc1462448c49aa25bcb32357237a8'}
@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp') and all((HIFM/n).is_file() for n in HASHES),'requires Icarus and frozen actual HIFM writer/fence')
class OpticalDdrRxTests(unittest.TestCase):
    def run_rtl(self,change=None):
        for name,sha in HASHES.items():self.assertEqual(hashlib.sha256((HIFM/name).read_bytes()).hexdigest(),sha)
        with tempfile.TemporaryDirectory() as temp:
            tmp=Path(temp);text=(ROOT/'rtl/platform/ualink_optical_ddr_rx.sv').read_text()
            if change:
                old,new=change;self.assertEqual(text.count(old),1);text=text.replace(old,new)
            (tmp/'dut.sv').write_text(text)
            built=subprocess.run(['iverilog','-g2012','-s','ualink_optical_ddr_rx_tb','-o',str(tmp/'run')]+[str(HIFM/n) for n in HASHES]+[str(tmp/'dut.sv'),str(ROOT/'verification/tb/ualink_optical_ddr_rx_tb.sv')],capture_output=True,text=True)
            self.assertEqual(built.returncode,0,built.stdout+built.stderr)
            return subprocess.run(['vvp',str(tmp/'run')],capture_output=True,text=True,timeout=60)
    def test_real_writer_fence_capture_and_unknown_ownership(self):
        run=self.run_rtl();self.assertEqual(run.returncode,0,run.stdout+run.stderr)
        self.assertIn('PASS OPTICAL_DDR_RX real_HIFM_writer_fence frames=87',run.stdout);print(run.stdout.strip())
    def test_detect_padding_early_visibility_ID_and_offer_lifetime_errors(self):
        cases=[(("app_keep[b]?app_data[b*8+:8]:8'b0",'app_data[b*8+:8]'),'capture DDR byte/padding mismatch'),
               (("cb_zero<=read_bad || {1'b0,y_address}>={4'b0,logical_words};", "cb_zero<=1'b0;"),'capture DDR byte/padding mismatch'),
               (('WRITE:if(writer_done)','WRITE:if(writer_event_end)'),'premature or invalid VISIBLE result'),
               (('.m_bvalid(bvalid && bid==0)', '.m_bvalid(bvalid)'),'wrong BID retired writer'),
               (('.rvalid(rvalid && rid==0)', '.rvalid(rvalid)'),'wrong RID retired fence'),
               (('if(active)begin',"if(1'b1)begin"),'late channel error rewrote VISIBLE'),
               (('.rst_b_n(!rst),.abort_i(fault)', '.rst_b_n(!rst && !fault),.abort_i(fault)'),'fault withdrew held AW'),
               (('fc4_axi_fence fence(\n .clk_b(clk),.rst_b_n(!rst)', 'fc4_axi_fence fence(\n .clk_b(clk),.rst_b_n(!rst && !fault)'),'fault withdrew held fence AR'),
               (('if(!valid_range)',"if(1'b0)"),'result timeout'),
               (('cb_v0<=y_valid;cb_v1<=cb_v0;', 'cb_v0<=y_valid;cb_v1<=cb_v0 && !fault;'),'fault canceled promised RAM callback'),
               (('!fault && !violation && !writer_fault','!fault && !writer_fault'),'orphan B accepted new capture request'),
               (('wire app_needed=state==CHECK || state==CAPTURE;', 'wire app_needed=active;'),'frozen captured frame incorrectly depends on PHY')]
        for change,reason in cases:
            with self.subTest(change=change):
                run=self.run_rtl(change);self.assertNotEqual(run.returncode,0,run.stdout+run.stderr)
                self.assertIn(reason,run.stdout);print('MUTATION DETECTED OPTICAL_DDR_RX',reason)
