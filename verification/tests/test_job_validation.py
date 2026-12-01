"""Independent boundary cases for offline job validation and CLI claims."""
import copy
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'sw/lib'))
from ualtest.abi import AbiError
from ualtest.job_validation import UnsupportedJob, validate_job

DESC = dict(operation=1, flags=1, run_id=0x12345678, remote_address=0x1000,
            local_offset=32, transaction_count=7, transfer_bytes=65, seed=7,
            max_outstanding=2, pattern_id=2, timeout_us=3, atomic_operand=0)
CTX = dict(capabilities=2|4|512|1024, max_outstanding=8, max_transfer_bytes=256,
           timer_hz=390625000, remote_span=200, drain_timeout_us=5,
           staged_offset=32, staged_bytes=256, address_alignment=1, length_alignment=1)


class JobValidationTests(unittest.TestCase):
    def test_literal_plan_and_input_snapshot(self):
        d,c=copy.deepcopy(DESC),copy.deepcopy(CTX)
        plan=validate_job(d,c)
        self.assertEqual((plan['slot_count'],plan['payload_bytes'],plan['timeout_ticks'],
                          plan['drain_timeout_ticks'],plan['staged_bytes_required']), (3,455,1172,1954,0))
        d['seed']=0;c['remote_span']=0
        self.assertEqual(plan['descriptor']['seed'],7)
        self.assertEqual(plan['context']['remote_span'],200)

    def test_lengths_counts_concurrency_and_reserved_fields(self):
        for key,value in [('transaction_count',0),('transaction_count',True),('transfer_bytes',0),
                          ('transfer_bytes',257),('max_outstanding',0),('max_outstanding',9),
                          ('flags',8),('atomic_operand',1),('timeout_us',0),('pattern_id',3),('seed',True)]:
            with self.subTest(key=key,value=value), self.assertRaises(AbiError):
                validate_job(dict(DESC,**{key:value}),CTX)
        with self.assertRaises(AbiError):
            validate_job(dict(DESC,transaction_count=(1<<64)-1,transfer_bytes=2),CTX)

    def test_range_edges_and_staged_subregion(self):
        # Exact UINT64 final byte is legal; one byte beyond it is not.
        p=validate_job(dict(DESC,remote_address=(1<<64)-65,transfer_bytes=65),dict(CTX,remote_span=65))
        self.assertEqual(p['slot_count'],1)
        with self.assertRaises(AbiError):
            validate_job(dict(DESC,remote_address=(1<<64)-64),dict(CTX,remote_span=65))
        for span in (0,64):
            with self.assertRaises(AbiError):validate_job(DESC,dict(CTX,remote_span=span))
        for offset in (31,224,(1<<64)-1):
            with self.assertRaises(AbiError):validate_job(dict(DESC,flags=5,local_offset=offset),CTX)
        p=validate_job(dict(DESC,flags=5,local_offset=223),CTX)
        self.assertEqual(p['staged_bytes_required'],65)
        # No staged access is required for generated patterns.
        validate_job(DESC,dict(CTX,staged_bytes=0))

    def test_context_types_limits_capabilities(self):
        for c in [dict(CTX,unexpected=1),{k:v for k,v in CTX.items() if k!='timer_hz'},[],None]:
            with self.assertRaises(AbiError):validate_job(DESC,c)
        for key,value in [('max_outstanding',129),('max_transfer_bytes',257),('timer_hz',0),
                          ('timer_hz',1<<32),('drain_timeout_us',0),('capabilities',1<<63),
                          ('address_alignment',3),('length_alignment',0),('remote_span',True),
                          ('staged_offset',(1<<64)-1)]:
            with self.subTest(key=key,value=value),self.assertRaises(AbiError):
                validate_job(DESC,dict(CTX,**{key:value}))
        for caps in (0,2,512):
            with self.assertRaises(UnsupportedJob):validate_job(DESC,dict(CTX,capabilities=caps))
        with self.assertRaises(UnsupportedJob):validate_job(dict(DESC,flags=5),dict(CTX,capabilities=2|512))

    def test_add64_fixed_address_and_no_wrap(self):
        d=dict(DESC,operation=3,transfer_bytes=8,atomic_operand=1,transaction_count=4096)
        plan=validate_job(d,CTX,atomic_initial=(1<<64)-4097)
        self.assertEqual((plan['slot_count'],plan['staged_bytes_required'],plan['payload_bytes']), (1,8,32768))
        for change,initial in [({'remote_address':0x1001},0),({'transfer_bytes':16},0),
                               ({'atomic_operand':2},0),({'transaction_count':4097},0),
                               ({},(1<<64)-4096),({},None),({},True)]:
            with self.subTest(change=change,initial=initial),self.assertRaises(AbiError):
                validate_job(dict(d,**change),CTX,atomic_initial=initial)
        with self.assertRaises(AbiError):validate_job(DESC,CTX,atomic_initial=0)
        with self.assertRaises(UnsupportedJob):validate_job(dict(DESC,operation=256),CTX)

    def test_rotating_address_alignment(self):
        # First address is aligned; the second base+65 is not, even with len alignment=1.
        with self.assertRaises(UnsupportedJob):
            validate_job(DESC,dict(CTX,address_alignment=8))
        validate_job(dict(DESC,transaction_count=1),dict(CTX,address_alignment=8))
        validate_job(DESC,dict(CTX,address_alignment=8,remote_span=65))
        validate_job(dict(DESC,transfer_bytes=64),dict(CTX,address_alignment=8,length_alignment=8))


class OfflineCliTests(unittest.TestCase):
    def run_cli(self,desc=DESC,context=CTX,extra=(),raw_desc=None):
        with tempfile.TemporaryDirectory() as temp:
            p=Path(temp);(p/'descriptor.json').write_text(json.dumps(desc) if raw_desc is None else raw_desc)
            (p/'context.json').write_text(json.dumps(context))
            env=dict(os.environ,PYTHONPATH=str(ROOT/'sw/lib'))
            return subprocess.run([sys.executable,'-m','ualtest','validate-job','--descriptor',str(p/'descriptor.json'),
                                   '--context',str(p/'context.json'),*extra],env=env,capture_output=True,text=True)

    def test_machine_output_is_offline_only(self):
        result=self.run_cli();self.assertEqual(result.returncode,0,result.stderr)
        record=json.loads(result.stdout)
        self.assertEqual((record['scope'],record['status'],record['device_access']),('offline_parameter_validation','VALID',False))
        self.assertEqual(record['plan']['payload_bytes'],455)
        self.assertNotIn('PASS',result.stdout);self.assertEqual(result.stderr,'')

    def test_parameter_vs_unsupported_exit_codes(self):
        for desc,code in [(dict(DESC,flags=8),2),(dict(DESC,transaction_count=0),2),
                          (dict(DESC,max_outstanding=9),6),(dict(DESC,operation=256),6)]:
            result=self.run_cli(desc);self.assertEqual(result.returncode,code,result.stderr)
            self.assertEqual(result.stdout,'');self.assertTrue(result.stderr)

    def test_strict_json_and_unavailable_files(self):
        for raw in ('{"flags":0,"flags":1}', '{"seed":NaN}', '{"seed":Infinity}', 'null', '[1,2]', '{'):
            result=self.run_cli(raw_desc=raw);self.assertEqual(result.returncode,2,result.stderr);self.assertEqual(result.stdout,'')
        result=self.run_cli(extra=('--descriptor','/missing/ualink/job.json'))
        self.assertEqual(result.returncode,3);self.assertEqual(result.stdout,'')

    def test_atomic_initial_is_explicit(self):
        d=dict(DESC,operation=3,transfer_bytes=8,atomic_operand=1)
        self.assertEqual(self.run_cli(d,extra=('--atomic-initial','99')).returncode,0)
        self.assertEqual(self.run_cli(d).returncode,2)
