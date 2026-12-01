"""Recorded-result checks against literal independent counters/windows."""
import copy
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'sw/lib'))
from ualtest.abi import AbiError,encode_result
from ualtest.result_validation import inspect_result

DESC=dict(operation=1,flags=1,run_id=99,remote_address=4096,local_offset=32,
          transaction_count=3,transfer_bytes=65,seed=7,max_outstanding=2,
          pattern_id=2,timeout_us=3,atomic_operand=0)
CTX=dict(capabilities=1542,max_outstanding=8,max_transfer_bytes=256,timer_hz=390625000,
         remote_span=200,drain_timeout_us=5,staged_offset=32,staged_bytes=256,
         address_alignment=1,length_alignment=1)
RESULT=dict(status=1,run_id=99,issued=3,completed=3,verified_bytes=195,mismatch_count=0,
            start_tick=(1<<64)-5,end_tick=7,first_error_address=0,first_error_local_tag=0,
            error_code=0,expected_low64=0,actual_low64=0,unresolved_count=0,
            tx_payload_bytes=0,rx_payload_bytes=195,flags=17)


class ResultValidationTests(unittest.TestCase):
    def test_literal_pass_stays_limited_to_read_returns(self):
        out=inspect_result(RESULT,DESC,CTX)
        self.assertEqual((out['elapsed_ticks'],out['reported_job_status'],out['verification_scope']),
                         (12,'PASS','read_return_bytes'))
        self.assertEqual(out['workflow_data_integrity'],'NOT_ESTABLISHED')
        self.assertFalse(out['device_access'])

    def test_counts_and_false_pass(self):
        for changes in [dict(run_id=100),dict(issued=4),dict(completed=4),dict(issued=2,completed=2),
                        dict(verified_bytes=194),dict(verified_bytes=196),dict(mismatch_count=4),
                        dict(error_code=1),dict(unresolved_count=1),dict(status=3),dict(flags=32)]:
            with self.subTest(changes=changes),self.assertRaises(AbiError):
                inspect_result(dict(RESULT,**changes),DESC,CTX)

    def test_unknown_and_aborted_do_not_become_pass(self):
        r=dict(RESULT,status=3,completed=2,verified_bytes=130,unresolved_count=1,error_code=7)
        self.assertEqual(inspect_result(r,DESC,CTX)['reported_job_status'],'TIMEOUT_UNKNOWN')
        with self.assertRaises(AbiError):inspect_result(dict(r,status=4),DESC,CTX)
        with self.assertRaises(AbiError):inspect_result(dict(r,unresolved_count=0),DESC,CTX)
        with self.assertRaises(AbiError):inspect_result(dict(r,unresolved_count=4),DESC,CTX)
        r=dict(RESULT,status=4,issued=2,completed=2,verified_bytes=130,flags=0)
        self.assertEqual(inspect_result(r,DESC,CTX)['reported_job_status'],'ABORTED')

    def test_write_and_verify_off_cannot_claim_byte_comparison(self):
        d=dict(DESC,operation=2)
        with self.assertRaises(AbiError):inspect_result(RESULT,d,CTX)
        r=dict(RESULT,verified_bytes=0,tx_payload_bytes=195,rx_payload_bytes=0)
        self.assertEqual(inspect_result(r,d,CTX)['verification_scope'],'completion_only')
        d=dict(DESC,flags=0)
        with self.assertRaises(AbiError):inspect_result(RESULT,d,CTX)
        self.assertEqual(inspect_result(dict(RESULT,verified_bytes=0),d,CTX)['verification_scope'],'completion_only')

    def test_atomic_collection_does_not_prove_final_value(self):
        d=dict(DESC,operation=3,transfer_bytes=8,atomic_operand=1)
        r=dict(RESULT,verified_bytes=24,tx_payload_bytes=24,rx_payload_bytes=24)
        out=inspect_result(r,d,CTX,atomic_initial=100)
        self.assertEqual(out['verification_scope'],'atomic_return_set')
        self.assertEqual(out['workflow_data_integrity'],'NOT_ESTABLISHED')
        with self.assertRaises(AbiError):inspect_result(dict(r,status=2,mismatch_count=1,error_code=4),d,CTX,atomic_initial=100)

    def test_literal_short_error_window_and_padding(self):
        r=dict(RESULT,status=2,error_code=1,mismatch_count=1,first_error_address=4160,
               expected_low64=0x12,actual_low64=0x34,flags=2|8)
        self.assertEqual(inspect_result(r,DESC,CTX)['compare_window_bytes'],1)
        for changes in [dict(expected_low64=0x112),dict(actual_low64=0x134),dict(actual_low64=0x12),
                        dict(flags=8),dict(error_code=3),dict(mismatch_count=0),
                        dict(first_error_address=4095),dict(first_error_address=4291)]:
            with self.subTest(changes=changes),self.assertRaises(AbiError):
                inspect_result(dict(r,**changes),DESC,CTX)
        # Flags clear: arbitrary stale error/tick fields have no semantic validity.
        out=inspect_result(dict(RESULT,flags=0,first_error_address=(1<<64)-1,end_tick=0),DESC,CTX)
        self.assertIsNone(out['compare_window_bytes']);self.assertIsNone(out['elapsed_ticks'])

    def test_error_window_must_have_been_issued(self):
        r=dict(RESULT,status=2,issued=1,completed=1,verified_bytes=65,mismatch_count=1,error_code=1,
               first_error_address=4161,expected_low64=1,actual_low64=2,flags=2|8)
        with self.assertRaises(AbiError):inspect_result(r,DESC,CTX)
        # The second slot may fail before the first completes, once actually issued.
        inspect_result(dict(r,status=3,issued=2,unresolved_count=1),DESC,CTX)

    def test_invalid_timing_and_zero_request(self):
        for r in [dict(RESULT,end_tick=(1<<63)-5),dict(RESULT,status=2,error_code=8),
                  dict(RESULT,status=2,issued=0,completed=0,verified_bytes=0,error_code=5)]:
            with self.assertRaises(AbiError):inspect_result(r,DESC,CTX)
        out=inspect_result(dict(RESULT,status=2,issued=0,completed=0,verified_bytes=0,error_code=5,flags=0),DESC,CTX)
        self.assertEqual(out['reported_job_status'],'FAIL');self.assertIsNone(out['elapsed_ticks'])

    def test_cli_consistent_fail_is_file_check_success(self):
        with tempfile.TemporaryDirectory() as temp:
            p=Path(temp);(p/'d.json').write_text(json.dumps(DESC));(p/'c.json').write_text(json.dumps(CTX))
            r=dict(RESULT,status=2,error_code=1,mismatch_count=1)
            (p/'r.bin').write_bytes(encode_result(r))
            command=[sys.executable,'-m','ualtest','inspect-result','--descriptor',str(p/'d.json'),
                     '--context',str(p/'c.json'),'--result',str(p/'r.bin')]
            env=dict(os.environ,PYTHONPATH=str(ROOT/'sw/lib'))
            done=subprocess.run(command,env=env,capture_output=True,text=True)
            self.assertEqual(done.returncode,0,done.stderr)
            out=json.loads(done.stdout)
            self.assertEqual((out['reported_job_status'],out['record_consistency']),('FAIL','VALID'))
            self.assertEqual(out['workflow_data_integrity'],'NOT_ESTABLISHED')
            (p/'r.bin').write_bytes(b'partial')
            done=subprocess.run(command,env=env,capture_output=True,text=True)
            self.assertEqual(done.returncode,2);self.assertEqual(done.stdout,'')
