"""Host owner semantics; existing HIFM bounded_dma on a sparse file, CSR fixture only."""
from pathlib import Path
import hashlib
import io
import json
import shutil
import subprocess
import os
import sys
import tempfile
import unittest
from unittest.mock import patch
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'sw/lib'))
from ualtest.hifm_binding import (ControlProbe,DdrRegion,BindingBusy,BindingUncertain,
    control_status,load_hifm_tools,CONTROL_TX_HOST as BASE,CONTROL_TX_PL as PL,
    CONTROL_REGION_BYTES as SIZE,CONTROL_BAR_OFFSET as BAR)
from ualtest.abi import AbiError
from ualtest.__main__ import main
HIFM=Path(os.environ.get('UALINK_HIFM_CONTROL_ROOT',ROOT.parent/'HIFM/DATA/hifm-system-main'))
TOOL=HIFM/'firmware/acu-fpga/tools/board_debug/fc4_replay.py'
BUILD=0x123456789abcdef

class OwnerGuard:
    def __init__(self):self.held=False;self.entries=0
    def __enter__(self):
        if self.held:raise AssertionError('nested/non-reentrant owner acquisition')
        self.held=True;self.entries+=1;return self
    def __exit__(self,*args):self.held=False

class ControlFixture:
    def __init__(self,path,guard):
        self.path,self.guard=path,guard;self.words={0:0x55444247,4:1,8:1,12:0,
        0x40:BASE&0xffffffff,0x44:BASE>>32,0x48:PL&0xffffffff,0x4c:PL>>32,
        0x50:SIZE,0x54:SIZE,0x58:(BASE+SIZE)&0xffffffff,0x5c:(BASE+SIZE)>>32,
        0x60:(PL+SIZE)&0xffffffff,0x64:(PL+SIZE)>>32,0x68:BUILD&0xffffffff,0x6c:BUILD>>32}
        self.writes=[];self.mode='normal'
    def read32(self,offset):
        assert self.guard.held
        return self.words.get(offset-BAR,0)
    def write32(self,offset,value):
        assert self.guard.held
        a=offset-BAR;self.writes.append((a,value));self.words[a]=value
        if a==0x20 and value==1:
            self.words[12]=1
            if self.mode=='timeout':return
            off=self.words[0x10]|(self.words[0x14]<<32);length=self.words[0x18]
            with self.path.open('rb') as f:f.seek(BASE+off);payload=f.read(length)
            self.words.update({12:3,0x24:self.words[0x1c],0x28:0,0x2c:len(payload),0x30:sum(payload)})
            if self.mode=='bad_sum':self.words[0x30]+=1
            if self.mode=='bad_sequence':self.words[0x24]^=1
            if self.mode=='exception_after_submit':raise OSError('side effect already happened')
        elif a==0x20 and value==2:self.words[12]=0

@unittest.skipUnless(TOOL.is_file(),'frozen HIFM tools required')
class ProbeTests(unittest.TestCase):
    def setUp(self):
        self.assertEqual(hashlib.sha256(TOOL.read_bytes()).hexdigest(),'2f8bf2dcaf6643f00aa85e909b40eb9e857529af39cb9de9b2d75911258d51c4')
        self.assertEqual(hashlib.sha256((TOOL.parent/'mmio32.c').read_bytes()).hexdigest(),'679c6fadc419b8e000a26d42ba6cde7143abf7179c9a754202855658e45904c3')
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup)
        self.path=Path(self.temp.name)/'ddr';self.path.touch()
        with self.path.open('r+b') as f:f.truncate(BASE+SIZE)
        self.guard=OwnerGuard();self.mmio=ControlFixture(self.path,self.guard)
        self.tools=load_hifm_tools(TOOL,hashlib.sha256(TOOL.read_bytes()).hexdigest())
        self.dma_calls=[]
        def service(binding,step,timeout):
            assert self.guard.held;self.dma_calls.append(step['op'])
            return self.tools.bounded_dma(binding,step,timeout)
        self.region=DdrRegion(service,dict(read_device=str(self.path),write_device=str(self.path),
            offset_semantics='positional_device_offset',test_ranges=[dict(base=BASE,bytes=SIZE)]),
            base=BASE,bytes_=SIZE,guard=self.guard)
        self.probe=ControlProbe(self.mmio,self.region,mapped_bytes=1<<20,expected_build_id=BUILD,timeout=.01)
    def test_actual_hifm_dma_and_one_owner_across_whole_operation(self):
        payload=bytes(range(256))
        r=self.probe.probe(SIZE-256,payload,sequence=0xffffffff)
        self.assertEqual(r['checksum'],32640);self.assertEqual(r['bytes'],256)
        self.assertEqual(self.guard.entries,1);self.assertFalse(self.probe.uncertain)
        self.assertEqual(self.dma_calls,['dma_load','dma_read']);self.assertEqual(self.mmio.words[12],0)
        self.assertEqual(self.mmio.writes[-1],(0x20,2))
    def test_busy_wrong_image_invalid_range_never_write_buffer(self):
        self.mmio.words[12]=3
        with self.assertRaises(BindingBusy):self.probe.probe(0,b'a',sequence=1)
        self.mmio.words[12]=0;self.mmio.words[0x68]^=1
        with self.assertRaises(AbiError):self.probe.probe(0,b'a',sequence=1)
        for offset,payload in ((SIZE,b'a'),(0,b''),(0,b'a'*257),(-1,b'a')):
            with self.assertRaises(AbiError):self.probe.probe(offset,payload,sequence=1)
        self.assertFalse(self.mmio.writes);self.assertFalse(self.dma_calls)
    def test_timeout_bad_result_or_post_submit_error_retains_owner_no_retry(self):
        for mode in ('timeout','bad_sum','bad_sequence','exception_after_submit'):
            with self.subTest(mode=mode):
                self.probe._uncertain=False;self.mmio.words[12]=0;self.mmio.mode=mode;self.mmio.writes=[]
                with self.assertRaises(BindingUncertain):self.probe.probe(63,b'abcdef',sequence=8)
                self.assertTrue(self.probe.uncertain)
                self.assertEqual(sum(a==0x20 and v==1 for a,v in self.mmio.writes),1)
                self.assertNotIn((0x20,2),self.mmio.writes)
                calls=len(self.dma_calls)
                with self.assertRaises(BindingUncertain):self.probe.probe(0,b'x',sequence=9)
                self.assertEqual(len(self.dma_calls),calls)
    def test_dma_error_and_readback_mismatch_never_submit(self):
        self.region.service=lambda *args,**kwargs:0
        with self.assertRaises(BindingUncertain):self.probe.probe(0,b'abc',sequence=1)
        self.assertTrue(self.region.uncertain);self.assertFalse(self.mmio.writes)
        self.region._uncertain=False;self.probe._uncertain=False
        self.region.service=lambda b,s,**kw: s['bytes'] if s['op']=='dma_load' else b'xxx'
        with self.assertRaises(BindingUncertain):self.probe.probe(0,b'abc',sequence=1)
        self.assertFalse(self.mmio.writes);self.assertTrue(self.probe.uncertain)
    def test_status_geometry_and_mapping_rejected(self):
        with self.guard:
            st=control_status(self.mmio,bar_offset=BAR,mapped_bytes=1<<20,expected_build_id=BUILD)
            self.assertFalse(st['capture_implemented']);self.assertFalse(st['standard_core_implemented'])
            with self.assertRaises(AbiError):control_status(self.mmio,bar_offset=BAR,mapped_bytes=8192,expected_build_id=BUILD)
            self.mmio.words[0x48]^=1
            with self.assertRaises(AbiError):control_status(self.mmio,bar_offset=BAR,mapped_bytes=1<<20,expected_build_id=BUILD)
    @unittest.skipUnless(shutil.which('cc'),'C compiler needed for actual HIFM helper')
    def test_cli_reads_with_actual_hifm_mmio_helper_and_no_file_writes(self):
        helper=Path(self.temp.name)/'mmio32'
        source=TOOL.parent/'mmio32.c'
        subprocess.run(['cc','-std=c11','-O2',str(source),'-o',str(helper)],check=True,capture_output=True)
        bar=Path(self.temp.name)/'bar';image=bytearray(1<<20)
        for offset,value in self.mmio.words.items():image[BAR+offset:BAR+offset+4]=value.to_bytes(4,'little')
        bar.write_bytes(image)
        binding=Path(self.temp.name)/'binding.json'
        binding.write_text(json.dumps(dict(address_map_confirmed=True,control_build_id=f'{BUILD:016x}',
            mmio=dict(device=str(bar),offset=0,bytes=1<<20))))
        output=io.StringIO()
        with patch('sys.stdout',output):
            code=main(['control-status','--binding',str(binding),'--hifm-tools',str(TOOL),
                '--hifm-sha256',hashlib.sha256(TOOL.read_bytes()).hexdigest(),'--mmio-helper',str(helper)])
        self.assertEqual(code,0);self.assertEqual(json.loads(output.getvalue())['build_id'],BUILD)
        self.assertEqual(bar.read_bytes(),image,'status CLI must not write MMIO payload')
    def test_cli_rejects_legacy_aperture_before_device_open(self):
        import json
        p=Path(self.temp.name)/'binding.json';p.write_text(json.dumps(dict(address_map_confirmed=True,
            control_build_id=f'{BUILD:016x}',mmio=dict(device='/no/device',offset=0,bytes=8192))))
        with patch('ualtest.__main__.load_hifm_tools') as load:
            code=main(['control-status','--binding',str(p),'--hifm-tools',str(TOOL),
                       '--hifm-sha256','0'*64,'--mmio-helper','/no/helper'])
        self.assertEqual(code,2);load.assert_not_called()
