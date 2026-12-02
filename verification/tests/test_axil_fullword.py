"""Actual XPM/HIFM boundary with a stalled AXI-Lite peripheral fixture, not a MAC model."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
VENDOR=Path(os.environ.get('UALINK_HIFM_CONTROL_ROOT',ROOT.parent/'HIFM/DATA/hifm-system-main'))/'firmware/acu-fpga/src/rtl/vendor/verilog-axi'
HASHES={'axil_register.v':'b58a923af874e3600727f214897cee868591487d8c00317603e5f232d9f2fa07',
        'axil_register_rd.v':'ae1a35af8be25b3fa0f2245ce0ca33287f566279ea5bcf04d822d417ffa5f463',
        'axil_register_wr.v':'af7fd3bc697c3e2d8e921105bf33fab62199a211e4aca031ba28bf08054b6563'}
@unittest.skipUnless(all(shutil.which(t) for t in ('xvlog','xelab','xsim')) and VENDOR.is_dir(),
                     'actual Vivado/XPM and frozen HIFM sources required')
class FullwordTests(unittest.TestCase):
    def run_rtl(self,change=None):
        for name,sha in HASHES.items():self.assertEqual(hashlib.sha256((VENDOR/name).read_bytes()).hexdigest(),sha)
        with tempfile.TemporaryDirectory() as temp:
            tmp=Path(temp);source=(ROOT/'rtl/platform/ualink_axil_fullword.sv').read_text()
            if change:
                old,new=change;self.assertEqual(source.count(old),1);source=source.replace(old,new)
            (tmp/'dut.sv').write_text(source)
            vivado=Path(shutil.which('xvlog')).parent.parent
            commands=[['xvlog','--sv',str(tmp/'dut.sv'),str(ROOT/'verification/tb/ualink_axil_fullword_tb.sv')]+
                      [str(VENDOR/name) for name in HASHES]+[str(vivado/'data/verilog/src/glbl.v')],
                      ['xelab','-L','xpm','-L','unisims_ver','ualink_axil_fullword_tb','glbl','-s','guard_tb','-mt','4']]
            for cmd in commands:
                result=subprocess.run(cmd,cwd=tmp,capture_output=True,text=True,timeout=180)
                self.assertEqual(result.returncode,0,result.stdout+result.stderr)
            result=subprocess.run(['xsim','guard_tb','-runall','-log','xsim.log'],cwd=tmp,capture_output=True,text=True,timeout=180)
            if any(x in result.stdout for x in ('Fatal:','Error:','ERROR:')):result.returncode=1
            return result
    def test_actual_xpm_boundary_filters_and_independent_channels(self):
        r=self.run_rtl();self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        for width in (16,18):self.assertIn(f'PASS AXIL_FULLWORD WIDTH={width}',r.stdout)
        self.assertIn('PASS AXIL_FULLWORD_REAL_XPM_HIFM_BOUNDARY_NOT_MAC_MODEL',r.stdout)
        print(r.stdout.strip())
    def test_reject_zero_partial_alignment_and_hold_mutations(self):
        cases=[(('else if(a_wstrb==0)ws<=REPLY;','else if(1\'b0)ws<=REPLY;'),'write response'),
               (("else if(a_wstrb!=4'hf)","else if(1'b0)"),'write response'),
               (('if(a_araddr[1:0]!=0)','if(1\'b0)'),'unaligned native read'),
               (('if(m_awvalid && m_awready)aw_pending<=0;','if(m_wvalid && m_wready)aw_pending<=0;'),'native'),
               (('assign m_wvalid=!reset && w_pending;','assign m_wvalid=!reset && w_pending && ws==SEND;'),'native W withdrawn'),
               (('if(native_b_take)write_expected<=0;','if(native_b_take)begin write_expected<=0;write_fault<=0;end'),'late write changed ownership or reopened guard')]
        for change,reason in cases:
            with self.subTest(change=change):
                r=self.run_rtl(change);self.assertNotEqual(r.returncode,0,r.stdout+r.stderr)
                self.assertIn(reason,r.stdout);print('MUTATION DETECTED AXIL_FULLWORD',reason)
