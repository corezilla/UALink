"""Portable verification-boundary checks; native execution is separate Vivado evidence."""
from pathlib import Path
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
class OpticalDmaNativeBoundaryTests(unittest.TestCase):
    def test_only_original_sixteen_vendor_serial_forces(self):
        tb=(ROOT/'verification/tb/ualink_optical_dma_native_tb.sv').read_text()
        old=(ROOT/'verification/tb/ualink_optical_platform_tb.sv').read_text()
        lines=lambda s:re.findall(r'^force .*;$',s,re.M)
        self.assertEqual(len(lines(tb)),16);self.assertEqual(lines(tb),lines(old))
        code=re.sub(r'//[^\n]*|/\*.*?\*/','',tb,flags=re.S)
        self.assertEqual(len(re.findall(r'\bforce\b',code)),16)
        self.assertNotRegex(code,r'assign\s+app_(?:tx|rx)_(?:data|keep|valid|ready|last)\s*=')
    def test_negative_changes_only_RX_golden_reference(self):
        with tempfile.TemporaryDirectory() as temp:
            out=Path(temp)/'fixture'
            run=subprocess.run([sys.executable,str(ROOT/'scripts/prepare_optical_dma_native_negative.py'),str(out)],capture_output=True,text=True)
            self.assertEqual(run.returncode,0,run.stdout+run.stderr)
            receipt=json.loads((out/'receipt.json').read_text());change=receipt['changed_tb_exactly']
            original=(ROOT/'verification/tb/ualink_optical_dma_native_tb.sv').read_text()
            self.assertEqual((out/'negative.sv').read_text(),original.replace(change['old'],change['new']))
            self.assertIn('Fatal: real native RX byte mismatch',(out/'negative.tcl').read_text())
    @unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'requires Icarus for verification-model address guards')
    def test_full_physical_address_guards_reject_high_aliases(self):
        text=(ROOT/'verification/tb/ualink_optical_dma_native_tb.sv').read_text()
        guards={}
        for key,reason in [('tx','TX physical DDR address outside complete source frame'),('aw','RX physical DDR address outside complete target frame'),('ar','premature/wrong physical fence')]:
            found=re.findall(r'^\s*if\((.+)\)\$fatal\(1,"'+re.escape(reason)+r'"\);$',text,re.M)
            self.assertEqual(len(found),1);guards[key]=found[0]
        bench="""module guards_tb;
reg [63:0] txmem_araddr,expected_source,rxmem_awaddr,expected_target,rxmem_araddr;
reg [7:0] txmem_arlen,rxmem_awlen,rxmem_arlen;
reg [3:0] rxmem_arid;reg [2:0] rxmem_arsize;reg [1:0] rxmem_arburst;
reg aw_seen,rxmem_bvalid;integer expected_n,expected_rx_n;
wire bad_tx=TX_EXPR;wire bad_aw=AW_EXPR;wire bad_ar=AR_EXPR;
initial begin
 expected_source=64'h9fc001000;expected_n=60;txmem_araddr=expected_source;txmem_arlen=0;
 expected_target=64'h9fe001000;expected_rx_n=60;rxmem_awaddr=expected_target;rxmem_awlen=0;
 rxmem_araddr=expected_target;rxmem_arlen=0;rxmem_arid=0;rxmem_arsize=6;rxmem_arburst=1;aw_seen=0;rxmem_bvalid=0;
 #1;if(bad_tx || bad_aw || bad_ar)$fatal(1,"valid address rejected");
 txmem_araddr=expected_source+64'h100000000;rxmem_awaddr=expected_target+64'h100000000;rxmem_araddr=rxmem_awaddr;
 #1;if(!bad_tx || !bad_aw || !bad_ar)$fatal(1,"32bit index alias accepted");
 txmem_araddr=expected_source+64'h10000000000;rxmem_awaddr=expected_target+64'h10000000000;rxmem_araddr=rxmem_awaddr;
 #1;if(!bad_tx || !bad_aw || !bad_ar)$fatal(1,"40bit alias accepted");
 txmem_araddr=64'hffffffffffffffc0;txmem_arlen=1;rxmem_awaddr=txmem_araddr;rxmem_awlen=1;rxmem_araddr=txmem_araddr;
 #1;if(!bad_tx || !bad_aw || !bad_ar)$fatal(1,"65bit burst overflow accepted");
 txmem_araddr=expected_source-64;rxmem_awaddr=expected_target-64;rxmem_araddr=rxmem_awaddr;
 #1;if(!bad_tx || !bad_aw || !bad_ar)$fatal(1,"lower range accepted");
 txmem_araddr=expected_source;txmem_arlen=0;rxmem_awaddr=expected_target;rxmem_awlen=0;rxmem_araddr=expected_target+1;
 #1;if(bad_tx || bad_aw || !bad_ar)$fatal(1,"last-word fence address not exact");
 $display("PASS VERIFICATION_MODEL_FULL_64BIT_ADDRESS_GUARDS");$finish;
end
endmodule
"""
        for key,name in [('tx','TX_EXPR'),('aw','AW_EXPR'),('ar','AR_EXPR')]:bench=bench.replace(name,guards[key])
        with tempfile.TemporaryDirectory() as temp:
            tmp=Path(temp);(tmp/'guards.sv').write_text(bench)
            built=subprocess.run(['iverilog','-g2012','-s','guards_tb','-o',str(tmp/'run'),str(tmp/'guards.sv')],capture_output=True,text=True)
            self.assertEqual(built.returncode,0,built.stdout+built.stderr)
            run=subprocess.run(['vvp',str(tmp/'run')],capture_output=True,text=True)
            self.assertEqual(run.returncode,0,run.stdout+run.stderr);print(run.stdout.strip())
