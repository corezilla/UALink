"""Real C20/C21/C22 co-simulation, independent byte patterns and credit event book."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
RTL=ROOT/'rtl/endpoint/ualink_upli_write_tx.sv'
TB=ROOT/'verification/tb/ualink_upli_write_tx_tb.sv'
@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class WriteTxTests(unittest.TestCase):
    def run_rtl(self,folder,maximum,width,source=RTL):
        image=folder/'run'
        r=subprocess.run(['iverilog','-g2012','-s','ualink_upli_write_tx_tb',
            f'-Pualink_upli_write_tx_tb.MAX_CREDITS={maximum}',f'-Pualink_upli_write_tx_tb.REQUEST_W={width}',
            '-o',str(image),str(ROOT/'rtl/endpoint/ualink_upli_tx_credit.sv'),str(ROOT/'rtl/endpoint/ualink_upli_connect.sv'),str(source),str(TB)],capture_output=True,text=True)
        self.assertEqual(r.returncode,0,r.stderr)
        return subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=40)
    def test_actual_connection_credit_buffer_and_burst(self):
        with tempfile.TemporaryDirectory() as temp:
            for maximum in (7,255):
                for width in (32,128):
                    with self.subTest(maximum=maximum,width=width):
                        r=self.run_rtl(Path(temp),maximum,width)
                        self.assertEqual(r.returncode,0,r.stdout+r.stderr);self.assertIn('PASS UPLI_WRITE_TX completed=271',r.stdout)
                        print(r.stdout.strip())
    def test_detect_control_and_buffer_mutations(self):
        mutations={
            'skip_credit_initialization':('req_init && data_init && ',''),
            'multi_beat_atomic':('(!hdr_atomic || hdr_beats==1)',"1'b1"),
            'late_reservation_withdrawal':('!control_bad && beat_enable && response_reserved && (state==FIRST','!control_bad && beat_enable && (state==FIRST'),
            'ignore_response_reservation':('enable && beat_enable && response_reserved && all_credits','enable && beat_enable && all_credits'),
            'drop_credit_after_local_fault':('credit_valid(req_credit_valid && credit_rx_enable)','credit_valid(req_credit_valid && credit_rx_enable && !local_fault)'),
            'partial_data_credit':('data_vc_count>=need_vc','data_vc_count!=0'),
            'missing_first_request':('assign req_valid=data_valid && state==FIRST;','assign req_valid=1\'b0;'),
            'enable_stalls_burst':('assign data_valid=!rst','assign data_valid=enable && !rst'),
            'release_before_handoff':('SENT:if(sent_valid && sent_ready)','SENT:if(sent_valid)'),
            'stale_prefetch':("memory_read_address=state==PREFETCH ? 2'd0 : index+2'd1", "memory_read_address=state==PREFETCH ? 2'd0 : index"),
            'ignore_control_parity':('control_bad=read_active &&',"control_bad=1'b0 &&"),
            'hide_data_poison':('read_word[576] || (|(data_parity^read_word[584:577]))','read_word[576]')}
        with tempfile.TemporaryDirectory() as temp:
            folder=Path(temp)
            baseline=self.run_rtl(folder,7,32)
            self.assertEqual(baseline.returncode,0,baseline.stdout+baseline.stderr)
            self.assertIn('PASS UPLI_WRITE_TX completed=271',baseline.stdout)
            for name,(old,new) in mutations.items():
                s=RTL.read_text();self.assertEqual(s.count(old),1);m=folder/'mutant.sv';m.write_text(s.replace(old,new))
                r=self.run_rtl(folder,7,32,m);self.assertNotEqual(r.returncode,0,name);self.assertIn('FATAL',r.stdout,name)
                print('MUTATION DETECTED',name,':',r.stdout.splitlines()[0])
