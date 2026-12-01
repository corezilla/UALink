"""C06 independent byte-memory oracle plus actual RTL plan simulation."""
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'sw/lib'))
from ualtest import AbiError
from ualtest.byte_plan import gather_read, physical_footprint, plan_fragments, scatter_write


class ByteOracleTests(unittest.TestCase):
    def test_all_offsets_lengths_and_granularities(self):
        cases = 0
        for word_bytes in (1,2,4,8,16,32,64):
            for offset in range(word_bytes):
                for length in range(1,257):
                    address = 4096+offset
                    payload = bytes((j*5+17)%256 for j in range(length))
                    enabled = bytes(int(j%3 != 0) for j in range(length))
                    base, size = physical_footprint(address,length,word_bytes)
                    before = bytes((j*7+9)%256 for j in range(size))
                    expected = bytearray(before)
                    for j in range(length):
                        if enabled[j]:
                            expected[address-base+j] = payload[j]
                    actual = bytearray(before)
                    writes = scatter_write(address,payload,enabled,word_bytes)
                    for write in writes:
                        for lane in range(word_bytes):
                            if (write.byte_enable >> lane) & 1:
                                actual[write.word_address-base+lane] = write.data[lane]
                    self.assertEqual(actual,expected)
                    words = {p:bytes(actual[p-base:p-base+word_bytes])
                             for p in range(base,base+size,word_bytes)}
                    self.assertEqual(gather_read(address,length,words,word_bytes),
                                     bytes(expected[address-base:address-base+length]))
                    cases += 1
        self.assertEqual(cases,32512)

    def test_manual_five_word_and_zero_be(self):
        plans=plan_fragments(63,256,64)
        self.assertEqual([(p.word_address,p.logical_offset,p.word_offset,p.chunk_bytes)
                          for p in plans],[(0,0,63,1),(64,1,0,64),(128,65,0,64),(192,129,0,64),(256,193,0,63)])
        self.assertEqual(physical_footprint(63,256),(0,320))
        self.assertEqual([x.byte_enable for x in scatter_write(63,bytes(256),bytes(256))],[0]*5)
        self.assertEqual(scatter_write(63,b'AB')[0].byte_enable,1<<63)
        self.assertEqual(scatter_write(63,b'AB')[1].byte_enable,1)

    def test_native_read_rejects_partial_wrong_and_extra_words(self):
        correct={0:bytes(range(64)),64:bytes(range(64,128))}
        self.assertEqual(gather_read(63,2,correct),b'\x3f\x40')
        for invalid in ({0:bytes(64)}, {0:bytes(63),64:bytes(64)},
                        {0:bytes(64),64:bytes(64),128:bytes(64)}, {1:bytes(64),64:bytes(64)}):
            with self.assertRaises(AbiError):gather_read(63,2,invalid)

    def test_rejects_invalid_ranges_granularity_payload_and_enable(self):
        for args in ((0,0,64),(0,257,64),((1<<64)-1,2,64),(-1,1,64),
                     (0,1,3),(0,1,128),(0,1,True)):
            with self.assertRaises(AbiError):plan_fragments(*args)
        for payload,enabled in ((b'',None),(b'x',b'\x02'),(b'xy',b'\x01'),('x',None),(b'x','1')):
            with self.assertRaises(AbiError):scatter_write(0,payload,enabled)
        self.assertEqual(physical_footprint((1<<64)-1,1),( (1<<64)-64,64))


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class BytePlanRtlTests(unittest.TestCase):
    def test_parameterized_native_plan(self):
        with tempfile.TemporaryDirectory() as temp:
            configurations=[(n,128) for n in (1,2,4,8,16,32,64)]+[(64,1)]
            for word_bytes,tags in configurations:
                with self.subTest(word_bytes=word_bytes,tags=tags):
                    image=Path(temp)/f'plan-{word_bytes}-{tags}'
                    run=subprocess.run(['iverilog','-g2012','-s','ualink_byte_plan_tb',
                        f'-Pualink_byte_plan_tb.WORD_BYTES={word_bytes}',
                        f'-Pualink_byte_plan_tb.TAG_COUNT={tags}','-o',str(image),
                        str(ROOT/'rtl/platform/ualink_byte_plan.sv'),
                        str(ROOT/'verification/tb/ualink_byte_plan_tb.sv')],capture_output=True,text=True)
                    self.assertEqual(run.returncode,0,run.stderr)
                    result=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=60)
                    self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                    self.assertIn(f'WORD_BYTES={word_bytes} TAG_COUNT={tags} cases={word_bytes*256+3}',result.stdout)

    def test_invalid_rtl_parameters_fail(self):
        with tempfile.TemporaryDirectory() as temp:
            for word_bytes,tags in ((3,128),(64,129)):
                with self.subTest(word_bytes=word_bytes,tags=tags):
                    image=Path(temp)/f'invalid-{word_bytes}-{tags}'
                    build=subprocess.run(['iverilog','-g2012','-s','ualink_byte_plan_tb',
                        f'-Pualink_byte_plan_tb.WORD_BYTES={word_bytes}',
                        f'-Pualink_byte_plan_tb.TAG_COUNT={tags}','-o',str(image),
                        str(ROOT/'rtl/platform/ualink_byte_plan.sv'),
                        str(ROOT/'verification/tb/ualink_byte_plan_tb.sv')],capture_output=True,text=True)
                    self.assertEqual(build.returncode,0,build.stderr)
                    result=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=5)
                    self.assertNotEqual(result.returncode,0)
                    self.assertIn('invalid planner parameters',result.stdout+result.stderr)
