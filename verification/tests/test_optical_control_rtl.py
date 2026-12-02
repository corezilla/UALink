"""Real XPM/HIFM register bank, independent raw-status fixture; not native MAC/GT."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
HIFM=Path(os.environ.get('UALINK_HIFM_CONTROL_ROOT',ROOT.parent/'HIFM/DATA/hifm-system-main'))
VENDOR=HIFM/'firmware/acu-fpga/src/rtl/vendor/verilog-axi'
HASHES={'axil_register.v':'b58a923af874e3600727f214897cee868591487d8c00317603e5f232d9f2fa07',
        'axil_register_rd.v':'ae1a35af8be25b3fa0f2245ce0ca33287f566279ea5bcf04d822d417ffa5f463',
        'axil_register_wr.v':'af7fd3bc697c3e2d8e921105bf33fab62199a211e4aca031ba28bf08054b6563'}
@unittest.skipUnless(all(shutil.which(t) for t in ('xvlog','xelab','xsim')) and VENDOR.is_dir(),
                     'requires actual Vivado XPM simulator and frozen HIFM source')
class OpticalControlTests(unittest.TestCase):
    def run_dut(self,change=None):
        for name,sha in HASHES.items():self.assertEqual(hashlib.sha256((VENDOR/name).read_bytes()).hexdigest(),sha)
        with tempfile.TemporaryDirectory() as temp:
            tmp=Path(temp);source=(ROOT/'rtl/platform/ualink_optical_control.sv').read_text()
            if change:
                old,new=change;self.assertEqual(source.count(old),1);source=source.replace(old,new)
            (tmp/'dut.sv').write_text(source)
            vivado=Path(shutil.which('xvlog')).parent.parent
            commands=[['xvlog','--sv',str(tmp/'dut.sv'),
                 str(ROOT/'verification/tb/ualink_optical_control_tb.sv')]+[str(VENDOR/n) for n in HASHES]+[str(vivado/'data/verilog/src/glbl.v')],
                 ['xelab','-L','xpm','-L','unisims_ver','ualink_optical_control_tb','glbl','-s','c28_tb','-mt','4']]
            for cmd in commands:
                built=subprocess.run(cmd,cwd=tmp,capture_output=True,text=True,timeout=180)
                self.assertEqual(built.returncode,0,built.stdout+built.stderr)
            result=subprocess.run(['xsim','c28_tb','-runall','-log','xsim.log'],cwd=tmp,
                                  capture_output=True,text=True,timeout=180)
            if 'Fatal:' in result.stdout or 'Error:' in result.stdout or 'ERROR:' in result.stdout:
                result.returncode=1
            return result
    def test_actual_xpm_bank_and_session_admission(self):
        r=self.run_dut();self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        self.assertIn('PASS OPTICAL_CONTROL real_XPM_HIFM hold400',r.stdout);print(r.stdout.strip())
    def test_detect_early_reset_release_and_fake_ready(self):
        mutations=[(('!config_ready || !phy_qualified',"1'b0 || !phy_qualified"),'write addr='),
                   (('a_wdata==0 && gt_reset && !reset_held','a_wdata==0 && gt_reset && 1\'b0'),'write addr='),
                   (('started && session_ready && !app_fault','started && !app_fault'),'START reply pretended session ready'),
                   (('if(started && (!phy_qualified || session_fault || mac_quarantined || gt_quarantined || native_error))','if(1\'b0)'),'link loss did not close new admission')]
        for change,reason in mutations:
            with self.subTest(change=change):
                r=self.run_dut(change);self.assertNotEqual(r.returncode,0,r.stdout+r.stderr)
                self.assertIn(reason,r.stdout);print('MUTATION DETECTED OPTICAL_CONTROL',reason)
