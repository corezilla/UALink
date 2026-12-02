"""Real XPM/HIFM FIFO fault recovery tests; never a MAC or GT model."""
from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
HIFM=Path(os.environ.get('HIFM_ROOT', ROOT.parent/'HIFM/DATA/hifm-system-main'))
FIFO=HIFM/'firmware/acu-fpga/src/rtl/vendor/verilog-axis/axis_fifo.v'
SOURCES=['rtl/platform/ualink_frame_cdc.sv','rtl/platform/ualink_mrmac_keep_codec.sv',
         'rtl/platform/ualink_mrmac_debug_datapath.sv','rtl/platform/ualink_optical_session.sv',
         'verification/tb/ualink_optical_session_tb.sv','scripts/ma_x3_optical_session_sim.sh']
@unittest.skipUnless(FIFO.is_file() and all(shutil.which(x) for x in ('xvlog','xelab','xsim')),
                     'requires actual Vivado XPM simulator and HIFM FIFO source')
class OpticalSessionTests(unittest.TestCase):
    def run_rtl(self, mutant=False):
        self.assertEqual(hashlib.sha256(FIFO.read_bytes()).hexdigest(),
                         '5defe054c651890fc44038299c841c5a94b88707c567f0ec8141df3e44ef7b54')
        with tempfile.TemporaryDirectory() as d:
            tree=Path(d)/'sources';run=Path(d)/'run';run.mkdir()
            for name in SOURCES:
                dest=tree/name;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(ROOT/name,dest)
            if mutant:
                source=tree/'rtl/platform/ualink_optical_session.sv';text=source.read_text()
                old='xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) tx_axis_watch'
                self.assertEqual(text.count(old),1)
                source.write_text(text.replace(old,old.replace('RST_ACTIVE_HIGH(1)','RST_ACTIVE_HIGH(0)')))
            return subprocess.run(['bash',str(tree/'scripts/ma_x3_optical_session_sim.sh'),str(HIFM)],
                                  cwd=run,capture_output=True,text=True,timeout=300)
    def test_real_xpm_buffers_and_stopped_clock_faults(self):
        result=self.run_rtl()
        self.assertEqual(result.returncode,0,result.stdout+result.stderr)
        for slots in (2,16):self.assertIn(f'PASS OPTICAL_SESSION SLOTS={slots}',result.stdout)
        self.assertIn('OPTICAL_SESSION_INTERFACE_VERIFIED',result.stdout)
        print('PASS actual XPM/HIFM FIFO, 2/16 slots, offer retention and reset isolation')
    def test_detect_wrong_reset_polarity_with_stopped_native_clock(self):
        result=self.run_rtl(mutant=True)
        self.assertNotEqual(result.returncode,0,result.stdout+result.stderr)
        self.assertIn('user reset lost pending reference',result.stdout)
        print('MUTATION DETECTED stopped-clock reset polarity')
