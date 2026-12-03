"""Frozen oracle derivation; actual mapped primitive execution runs on A7048."""
import importlib.util
from pathlib import Path
import subprocess
import unittest
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('mapped_fixture',ROOT/'scripts/prepare_optical_mapped_tb.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class MappedFixtureTests(unittest.TestCase):
 def test_port_only_no_deposits_actual_profile_and_wrap(self):
  s=m.derive(0x88a641249468923e)
  self.assertNotIn('dut.',s);self.assertNotIn('counter deposits',s)
  self.assertIn('ualink_optical_dma_routed dut(.*)',s);self.assertIn('frame<=3',s)
  self.assertIn('full TX address guard',s);self.assertIn('full RX address guard',s)
  self.assertIn("expected_source=64'h9fc001fc1",s);self.assertIn('NOT_SDF',s)
 def test_negative_only_changes_independent_RX_expectation(self):
  good=m.derive(0x88a641249468923e);bad=m.derive(0x88a641249468923e,True)
  self.assertEqual(bad,good.replace("octet(64'h9fc001000+64'(b))","octet(64'h9fc001001+64'(b))"))
 def test_invalid_build_and_Tcl_structure(self):
  for value in (0,-1,1<<64,True):
   with self.assertRaises(ValueError):m.derive(value)
  for name in ('ma_x3_optical_pl_export_probe.tcl','ma_x3_optical_mapped_sim.tcl'):
   p=ROOT/'scripts'/name
   r=subprocess.run(['tclsh'],input='set f [open {'+str(p)+'}];puts [info complete [read $f]];close $f\n',text=True,capture_output=True,check=True)
   self.assertEqual(r.stdout.strip(),'1')
