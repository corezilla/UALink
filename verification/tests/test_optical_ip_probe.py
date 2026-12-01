"""Test the production Tcl readback guard without simulating an IP/tool license."""
import shutil
import subprocess
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('tclsh'),'Tcl interpreter unavailable')
class OpticalProbeTests(unittest.TestCase):
    def test_configuration_readback_guard(self):
        source=(ROOT/'scripts/ma_x3_optical_config_probe.tcl').read_text()
        proc=source[source.index('proc verify_parameters {'):source.index('\nforeach {core version')]
        script=proc+'''
proc get_property {key object} {
 if {$key eq "CONFIG.FREQ"} {return 156.25}
 if {$key eq "CONFIG.GT"} {return GTM}
 error "unknown test property"
}
verify_parameters fixture {CONFIG.FREQ 156.250000 CONFIG.GT GTM}
if {![catch {verify_parameters fixture {CONFIG.FREQ 312.5}}]} {error "wrong frequency was accepted"}
if {![catch {verify_parameters fixture {CONFIG.GT GTYP}}]} {error "wrong GT was accepted"}
if {![catch {verify_parameters fixture {CONFIG.MISSING 0}}]} {error "missing property was accepted"}
puts "PASS readback guard"
'''
        run=subprocess.run(['tclsh'],input=script,capture_output=True,text=True)
        self.assertEqual(run.returncode,0,run.stdout+run.stderr)
        self.assertEqual(run.stderr,'')
        self.assertIn('PASS readback guard',run.stdout)

    def test_scripts_are_complete_tcl(self):
        for name in ('ma_x3_optical_ip_probe.tcl','ma_x3_optical_config_probe.tcl','ma_x3_mrmac_example.tcl','ma_x3_mrmac_example_sim.tcl','ma_x3_frame_cdc_ooc.tcl','ma_x3_frame_cdc_audit.tcl','ma_x3_mrmac_datapath_ooc.tcl'):
            script='set f [open {'+str(ROOT/'scripts'/name)+'} r]\nputs [info complete [read $f]]\nclose $f\n'
            run=subprocess.run(['tclsh'],input=script,capture_output=True,text=True)
            self.assertEqual(run.returncode,0,run.stderr)
            self.assertEqual(run.stdout.strip(),'1')

    def test_loopback_oracle_requires_complete_success(self):
        source=(ROOT/'scripts/ma_x3_mrmac_example_sim.tcl').read_text()
        proc=source[source.index('proc validate_loopback_log {'):source.index('\nif {$argc')]
        script=proc+'''
set good "INFO  : Test PASS\nINFO : Test Completed Successfully"
foreach metric {PACKETS GOOD_PACKETS BYTES GOOD_BYTES} {
 append good "\nSTAT_TX_TOTAL_${metric} = 100, STAT_RX_TOTAL_${metric} = 100"
}
validate_loopback_log $good
foreach bad [list "" "INFO  : Test PASS" "INFO : Test Completed Successfully" "$good\nINFO  : Test FAILED" "$good\nAXI4 read error" "$good\nFatal: bad" [string map {100 0} $good] [string map {{= 100,} {= 99,}} $good] [string map {100 x} $good] [string map {{TOTAL_GOOD_PACKETS = 100} {TOTAL_GOOD_PACKETS = 99}} $good]] {
 if {![catch {validate_loopback_log $bad}]} {error "failed or incomplete log accepted"}
}
puts "PASS loopback oracle"
'''
        run=subprocess.run(['tclsh'],input=script,capture_output=True,text=True)
        self.assertEqual(run.returncode,0,run.stdout+run.stderr)
        self.assertEqual(run.stderr,'')
        self.assertIn('PASS loopback oracle',run.stdout)
