"""C44 original HIFM method loading and immutable-input rejection."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'scripts'))
from optical_reset_method import load
METHOD=ROOT.parent/'HIFM/DATA/hifm-system-main/firmware/acu-fpga/tools/vivado/fc4_acc_alignment_opt.tcl'


class ResetMethodTests(unittest.TestCase):
    @unittest.skipUnless(METHOD.is_file(),'frozen HIFM method required')
    def test_original_body_scope_independent_and_property_GND_guards_execute(self):
        body=load(METHOD)
        harness='''
set fc4_reset_cells {new_state0 new_state1 new_state2 new_pref0 new_pref1 new_pref2}
set property_cells {}
set optimized 0
proc set_property {key value cells} {
 if {$key ne "CONTROL_SET_REMAP" || $value ne "RESET"} {error "wrong property"}
 set ::property_cells $cells
}
proc opt_design {args} {
 if {$args ne "-property_opt_only"} {error "wrong optimization"}
 set ::optimized 1
}
proc get_pins {args} {return ground_output}
proc get_nets {args} {return ground_net}
proc get_cells {args} {return ground_cell}
proc get_property {key cell} {return GND}
'''
        r=subprocess.run(['tclsh'],input=harness+body+'\nif {!$optimized || $property_cells ne $fc4_reset_cells} {exit 4}\n',text=True,capture_output=True)
        self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        r=subprocess.run(['tclsh'],input=harness.replace('{return GND}','{return LUT2}')+'\nif {![catch {'+body+'}]} {exit 5}\n',text=True,capture_output=True)
        self.assertEqual(r.returncode,0,r.stdout+r.stderr)
        with tempfile.TemporaryDirectory() as tmp:
            changed=Path(tmp)/'method.tcl';changed.write_text(METHOD.read_text().replace('RESET $fc4_reset_cells','NONE $fc4_reset_cells'))
            with self.assertRaises(ValueError):load(changed)

    def test_runner_Tcl_complete(self):
        p=ROOT/'scripts/ma_x3_optical_reset_remap.tcl'
        r=subprocess.run(['tclsh'],input='set f [open {'+str(p)+'}];puts [info complete [read $f]];close $f\n',text=True,capture_output=True,check=True)
        self.assertEqual(r.stdout.strip(),'1')
