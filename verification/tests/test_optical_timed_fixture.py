"""C43 BFM handshake regression and SDF boundary classification negatives."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'scripts'))
from prepare_optical_timed_tb import derive
from prepare_optical_timing_sdf import adapt, CUT, CLOCK
from run_optical_timed_replay import check_logs, baseline_warnings, check_missing_root
from test_optical_dma import SOURCES


class TimedFixtureTests(unittest.TestCase):
    def test_missing_root_must_skip_annotation_without_unrelated_failures(self):
        diagnostic=('WARNING: [XSIM 43-5654] Unable to find instance path /wrong_root/inst.ff '
            'in the HDL hierarchy. Returning without back annotation.\n'
            'WARNING: [XSIM 43-3918] Unable to determine HDL language type of design hierarchy in SDF. Returning without back annotation.')
        check_missing_root(diagnostic)
        for bad in ('',diagnostic+'\nERROR: compiler failed',diagnostic+'\nFatal: compiler failed',diagnostic+'\nWARNING: unrelated',
                    diagnostic+'\nSDF backannotation was successful',diagnostic+'\n'+diagnostic,
                    diagnostic.replace('/wrong_root/','/different_root/')):
            with self.assertRaises(ValueError):check_missing_root(bad)
    def test_log_gate_rejects_timing_and_annotation_warnings_even_with_PASS(self):
        passed='PASS OPTICAL_PHASED 6116_checked_bytes 92_padding_bytes'
        annotation='SDF backannotation was successful'
        self.assertEqual(check_logs(annotation,passed,'fast','positive'),[])
        warning=sorted(baseline_warnings())[0]
        self.assertEqual(check_logs(annotation,passed+'\n'+warning,'fast','positive'),[warning])
        with self.assertRaises(ValueError):
            check_logs(annotation,passed+'\n'+warning+' changed','fast','positive')
        for message in ('Warning: timing violation in scope FDRE',
                        'WARNING: SDF instance not found', 'ERROR: primitive error',
                        'Fatal: unrelated error'):
            with self.assertRaises(ValueError):
                check_logs(annotation,passed+'\n'+message,'fast','positive')
        with self.assertRaises(ValueError):check_logs('',passed,'fast','positive')
        check_logs('', 'Fatal: RX independent byte/padding mismatch','functional','negative')
        with self.assertRaises(ValueError):
            check_logs('', 'Error: unrelated\nFatal: RX independent byte/padding mismatch','functional','negative')
    def test_classification_preserves_delays_and_only_real_clock(self):
        delay='( 2433.2:2847.4:2847.4) ( 2433.2:2847.4:2847.4)'
        text=f'''(DELAYFILE
(DESIGN "ualink_hifm_optical_wrapper")
(CELL (CELLTYPE "FDRE")
 (INSTANCE {CUT}ff)
 (IOPATH C Q (1:2:3) (1:2:3)))
(CELL (CELLTYPE "ualink_hifm_optical_wrapper")
 (INSTANCE )
 (INTERCONNECT {CLOCK} {CUT}ff/C {delay})
 (INTERCONNECT {CUT}a/Q {CUT}ff/D (1:2:3) (1:2:3))
 (INTERCONNECT external/data {CUT}a/D (4:5:6) (4:5:6))
 (INTERCONNECT {CUT}ff/Q external/data (7:8:9) (7:8:9))))
'''
        result, counts, excluded, clocks = adapt(text, strict=False)
        self.assertIn(f'(INTERCONNECT clk ff/C {delay})', result)
        self.assertIn('(INSTANCE ff)', result)
        self.assertNotIn('external/data', result)
        self.assertEqual(len(excluded), 2); self.assertEqual(clocks, ['ff/C'])
        self.assertEqual(counts['internal'], 1)
        for bad in (text.replace(CLOCK, 'unreviewed_clock/O'),
                    text.replace(CUT+'ff)', 'outside_ff)'),
                    text.replace('(INTERCONNECT external/data', '(INTERCONNECT\n external/data')):
            with self.assertRaises(ValueError): adapt(bad, strict=False)
        with self.assertRaises(ValueError): adapt(text)  # production counts mandatory

    def test_negative_only_changes_independent_golden_bytes(self):
        good=derive(0x88a641249468923e); bad=derive(0x88a641249468923e,True)
        self.assertEqual(bad,good.replace("octet(64'h9fc001000+64'(b))","octet(64'h9fc001001+64'(b))"))
        self.assertNotIn('dut.',good)
        self.assertIn('always @(negedge clk)',good)

    @unittest.skipUnless(shutil.which('iverilog') and all(p.is_file() for p in SOURCES), 'Icarus and frozen HIFM required')
    def test_phase_BFMs_with_actual_HIFM_clients_and_golden_negative(self):
        for negative in (False,True):
            with self.subTest(negative=negative), tempfile.TemporaryDirectory() as temp:
                p=Path(temp)
                tb=derive(0x88a641249468923e,negative).replace('ualink_optical_dma_routed dut(',
                    "ualink_optical_dma #(.BUILD_ID(64'h88a641249468923e)) dut(")
                # This local RTL harness has no glbl/GSR or mapped reset wrapper.
                # Retain C33's 0->1 reset event; actual mapped runs retain rst=1.
                tb=tb.replace(' reg  rst=1;', ' reg  rst=0;')
                (p/'tb.sv').write_text(tb)
                src=[str(x) for x in SOURCES]+[str(ROOT/'rtl/platform'/n) for n in (
                    'ualink_hifm_prefetch.sv','ualink_optical_ddr_tx.sv','ualink_optical_ddr_rx.sv','ualink_optical_dma.sv')]
                run=subprocess.run(['iverilog','-g2012','-s','ualink_optical_dma_timed_tb','-o',str(p/'sim'),*src,str(p/'tb.sv')],capture_output=True,text=True)
                self.assertEqual(run.returncode,0,run.stdout+run.stderr)
                run=subprocess.run(['vvp',str(p/'sim')],capture_output=True,text=True,timeout=60)
                if negative:
                    self.assertNotEqual(run.returncode,0,run.stdout+run.stderr)
                    self.assertIn('RX independent byte/padding mismatch',run.stdout)
                else:
                    self.assertEqual(run.returncode,0,run.stdout+run.stderr)
                    self.assertIn('PASS OPTICAL_PHASED',run.stdout)
