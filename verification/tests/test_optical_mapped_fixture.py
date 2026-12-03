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
  self.assertIn('ualink_optical_dma_routed dut(',s);self.assertIn('frame<=3',s)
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
 def test_log_gate_rejects_unexpected_error_with_expected_negative(self):
  source=(ROOT/'scripts/ma_x3_optical_mapped_sim.tcl').read_text().split('# BEGIN_LOG_CHECK\n')[1].split('# END_LOG_CHECK')[0]
  for variant,text,want in [('positive','PASS OPTICAL_MAPPED_FUNCTIONAL 6116_checked_bytes NOT_SDF',0),('negative','Fatal: RX independent byte/padding mismatch',0),('negative','Error: primitive failed\nFatal: RX independent byte/padding mismatch',7),('positive','Fatal: unrelated\nPASS OPTICAL_MAPPED_FUNCTIONAL 6116_checked_bytes NOT_SDF',7)]:
   result=subprocess.run(['tclsh'],input=source+'\nif {[catch {mapped_log_check {'+text+'} '+variant+'} message]} {exit 7}\n',text=True,capture_output=True)
   self.assertEqual(result.returncode,want)

 def test_only_whitelisted_Z_restored_X_and_wrong_values_preserved(self):
  import tempfile,shutil
  if not shutil.which('iverilog'):self.skipTest('requires Icarus')
  tb="module test;"+m.CONST_FUNCTION+"""
  initial begin
   if(mapped_constant(64'h00000009fc0000zz,0,63)!==64'h00000009fc0000c0)$fatal(1,"dynamic Z overwritten");
   if(mapped_constant(64'h00000009fc00000z,0,63)!==64'h00000009fc000000)$fatal(1,"aligned literal not restored");
   if(mapped_constant(64'h00000009fc000001,0,63)!==64'h00000009fc000001)$fatal(1,"wrong driven bit hidden");
   if(mapped_constant(64'h00000009fc00000x,0,63)!==64'h00000009fc00000x)$fatal(1,"X hidden");
   $display("PASS_Z_ONLY_MASKED_CONSTANT_RESTORATION");$finish;
  end
 endmodule
  """
  # First vector has unmasked bits [7:6]=Z; they must remain Z.
  tb=tb.replace("!==64'h00000009fc0000c0","!==64'b00000000000000000000000000001001111111000000000000000000zz000000")
  with tempfile.TemporaryDirectory() as tmp:
   p=Path(tmp);(p/'tb.sv').write_text(tb)
   subprocess.run(['iverilog','-g2012','-s','test','-o',str(p/'sim'),str(p/'tb.sv')],check=True,capture_output=True)
   r=subprocess.run(['vvp',str(p/'sim')],text=True,capture_output=True)
   self.assertEqual(r.returncode,0,r.stdout+r.stderr)
