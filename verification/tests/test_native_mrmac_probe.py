"""Generated-testbench preparation/guards only; no behavioral MAC substitute."""
import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('native_patch',ROOT/'scripts/prepare_native_gt_cosim.py')
module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
FIXTURE="""axi_write(ADDR_CONFIG_TX_REG1_0, 32'h00000C03);
axi_write(ADDR_TICK_REG_0, 32'h00000001);
`ifdef SIM_SPEED_UP
repeat (30000) @(posedge pl_clk);
`else
repeat (200000) @(posedge pl_clk);
`endif
repeat (500) @(posedge pl_clk);
axi_write(ADDR_TICK_REG_0, 32'h00000001);
"""


class NativeMrmacProbeTests(unittest.TestCase):
    def test_prepare_requires_exact_generated_anchors(self):
        prepared=module.prepare(FIXTURE)
        self.assertIn("wait(EXDES.i_mrmac_100g_gtm_DUT.stat_rx_aligned_0===1'b1 && EXDES.stat_rx_status_0===1'b1)",prepared)
        self.assertIn('native MODE readback',prepared)
        self.assertIn("32'h00400C03",prepared)
        self.assertIn("32'h400c03",prepared)
        self.assertIn('ualink_native_mrmac_gt_tb.client_done',prepared)
        for invalid in ('',FIXTURE+FIXTURE,FIXTURE.replace('30000','30001')):
            with self.assertRaises(ValueError):module.prepare(invalid)

    def test_preparation_cli_records_original_and_modified_hash(self):
        import hashlib
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)/'generated_tb.v';out=Path(temp)/'manifest.json';path.write_text(FIXTURE)
            done=subprocess.run([sys.executable,str(ROOT/'scripts/prepare_native_gt_cosim.py'),str(path),str(out)],capture_output=True,text=True)
            self.assertEqual(done.returncode,0,done.stderr)
            record=json.loads(out.read_text())
            self.assertEqual(record['before_sha256'],hashlib.sha256(FIXTURE.encode()).hexdigest())
            self.assertEqual(record['after_sha256'],hashlib.sha256(path.read_bytes()).hexdigest())

    def test_native_success_requires_initialization_bytes_and_crc_evidence(self):
        source=(ROOT/'scripts/ma_x3_native_mrmac_sim.tcl').read_text().split('if {$argc<1',1)[0]
        good='NATIVE configured\nNATIVE PCS aligned\nNATIVE_MAC_COUNTERS tx=52 tx_good=51 rx=52 rx_good=51\nPASS NATIVE_MRMAC_C12_BYTE_ORACLE tx=52 rx=50 checked_bytes=5629 bad=1 warmup=1 crc_errors=1'
        cases=[(good,True),('',False),(good.replace('rx=50','rx=0'),False),
               (good.replace('crc_errors=1','crc_errors=0'),False),
               (good.replace('NATIVE PCS aligned','not aligned'),False),
               (good+'\nFatal: injected',False),(good+'\nAXI4 read error',False)]
        for log,valid in cases:
            done=subprocess.run(['tclsh'],input=source+'\nputs [catch {validate_native_log {'+log+'}}]\n',capture_output=True,text=True)
            self.assertEqual(done.returncode,0,done.stderr);self.assertEqual(done.stdout.strip(),'0' if valid else '1')

    def test_tcl_entry_is_complete(self):
        path=ROOT/'scripts/ma_x3_native_mrmac_sim.tcl'
        done=subprocess.run(['tclsh'],input='set f [open {'+str(path)+'} r]\nset data [read $f]\nclose $f\nputs [info complete $data]\n',capture_output=True,text=True)
        self.assertEqual(done.returncode,0,done.stderr);self.assertEqual(done.stdout.strip(),'1')
