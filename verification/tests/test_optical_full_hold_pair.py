"""Pure Tcl map gate over real frozen census; does not perform placement."""
from pathlib import Path
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
SCRIPT=ROOT/'scripts/ma_x3_optical_full_hold_pair.tcl'
MAP=ROOT/'reports/implementation/optical_full_run_2026-12-02/hold-census-r2/capture-map.tsv'

class PhysicalMapTests(unittest.TestCase):
    def validate(self,text):
        source=SCRIPT.read_text().split('# BEGIN_MAP_VALIDATOR\n')[1].split('# END_MAP_VALIDATOR')[0]
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/'map';path.write_text(text)
            test=source+'\nif {[catch {optical_pair_map {'+str(path)+'}} result]} {puts stderr $result;exit 7};puts [dict size $result]\n'
            return subprocess.run(['tclsh'],input=test,text=True,capture_output=True)
    def test_real_4468_capture_map(self):
        result=self.validate(MAP.read_text());self.assertEqual(result.returncode,0,result.stderr);self.assertEqual(result.stdout.strip(),'4468')
    def test_reject_duplicate_missing_and_bad_BEL(self):
        text=MAP.read_text();rows=text.splitlines()
        for candidate in (text+rows[0]+'\n','\n'.join(rows[1:])+'\n',text.replace(rows[0].split('\t')[-1],'BAD_BEL',1)):
            self.assertEqual(self.validate(candidate).returncode,7)
    def test_reject_queue_wrong_layer_and_out_of_range(self):
        text=MAP.read_text()
        for old,new in (('m_axis_pipe_reg_reg[0][432]','m_axis_pipe_reg_reg[0][433]'),('m_axis_pipe_reg_reg[0][0]','m_axis_pipe_reg_reg[1][0]'),('/session/tx_queue/','/session/unreviewed_queue/')):
            self.assertIn(old,text);self.assertEqual(self.validate(text.replace(old,new,1)).returncode,7)
    def test_script_complete_and_only_HIFM_gate_adaptations(self):
        text=SCRIPT.read_text()
        result=subprocess.run(['tclsh'],input='set f [open {'+str(SCRIPT)+'}];puts [info complete [read $f]];close $f\n',text=True,capture_output=True,check=True)
        self.assertEqual(result.stdout.strip(),'1')
        self.assertIn('eval $method',text);self.assertIn('source $tools/fc4_static_shift_opt.tcl',text)
        self.assertIn('report_bus_skew',text);self.assertNotIn('set_false_path',text);self.assertNotIn('set_clock_uncertainty',text)
