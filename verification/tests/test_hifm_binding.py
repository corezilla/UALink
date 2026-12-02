"""Actual HIFM source consumption. RTL endpoint/files are fixtures, not a board."""
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest
from unittest.mock import patch
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'sw/lib'))
from ualtest.abi import AbiError
from ualtest.hifm_binding import load_hifm_tools,GroupWindow,DdrRegion,BindingBusy,BindingRejected,BindingUncertain
HIFM=Path(os.environ.get('UALINK_HIFM_ROOT',str(ROOT.parent/'HIFM'))).resolve()
TOOL=HIFM/'firmware/acu-fpga/tools/board_debug/fc4_replay.py'
WINDOW=HIFM/'firmware/acu-fpga/src/rtl/platform/vp1502/fc4_bar_window.sv'


class SourcePinTests(unittest.TestCase):
    def test_digest_mismatch_and_mutation_after_verification(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)/'tool.py'
            first=b'Mmio=lambda: 1\nbounded_dma=lambda: 1\n'
            path.write_bytes(first);digest=hashlib.sha256(first).hexdigest()
            with self.assertRaises(AbiError):load_hifm_tools(path,'0'*64)
            original=importlib.util.spec_from_file_location
            def mutate(name,source):
                path.write_text('Mmio=lambda: 2\nbounded_dma=lambda: 2\n')
                return original(name,source)
            with patch('ualtest.hifm_binding.importlib.util.spec_from_file_location',side_effect=mutate):
                module=load_hifm_tools(path,digest)
            self.assertEqual(module.Mmio(),1,'must execute the verified bytes, not re-read changed source')


@unittest.skipUnless(TOOL.exists(),'selected HIFM source unavailable')
class HifmServiceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tools=load_hifm_tools(TOOL,hashlib.sha256(TOOL.read_bytes()).hexdigest())

    def test_actual_hifm_dma_reserved_region_and_snapshot(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp)/'device';path.write_bytes(bytes([0xa5])*8192)
            binding=dict(read_device=str(path),write_device=str(path),offset_semantics='positional_device_offset',
                         test_ranges=[dict(base=4096,bytes=256)])
            region=DdrRegion(self.tools.bounded_dma,binding,base=4128,bytes_=128,guard=threading.Lock())
            payload=bytes(range(65));self.assertEqual(region.upload(7,payload),65)
            self.assertEqual(region.download(7,65),payload)
            self.assertEqual(path.read_bytes()[:4135],bytes([0xa5])*4135)
            self.assertEqual(path.read_bytes()[4200:],bytes([0xa5])*(8192-4200))
            binding['read_device']='/missing/changed-source-binding'
            self.assertEqual(region.download(7,65),payload)
            for off,length in [(-1,1),(127,2),(128,1),(0,0),(True,1)]:
                with self.assertRaises(AbiError):region.download(off,length)
            with self.assertRaises(AbiError):DdrRegion(self.tools.bounded_dma,binding,base=4095,bytes_=128,guard=threading.Lock())

    def test_invalid_service_limits_and_short_write(self):
        binding=dict(read_device='r',write_device='w',offset_semantics='positional_device_offset',test_ranges=[dict(base=0,bytes=256)])
        for timeout in (0,True,float('nan'),float('inf'),1<<4096):
            with self.assertRaises(AbiError):DdrRegion(lambda *a,**k:0,binding,base=0,bytes_=256,guard=threading.Lock(),timeout=timeout)
        for base,size in [(-1,8),(255,2),(0,0),(1<<63,1)]:
            with self.assertRaises(AbiError):DdrRegion(lambda *a,**k:0,binding,base=base,bytes_=size,guard=threading.Lock())
        region=DdrRegion(lambda *a,**k:3,binding,base=0,bytes_=256,guard=threading.Lock())
        with self.assertRaises(BindingUncertain):region.upload(0,b'abcd')
        self.assertTrue(region.uncertain)
        with self.assertRaises(AttributeError):region.uncertain=False

    def test_short_and_timed_out_service_is_not_retried(self):
        binding=dict(read_device='explicit-r',write_device='explicit-w',offset_semantics='positional_device_offset',test_ranges=[dict(base=0,bytes=256)])
        for result in (b'partial',3,TimeoutError('existing HIFM worker PID=123 unresolved')):
            calls=[]
            def service(*args,**kwargs):
                calls.append((args,kwargs))
                if isinstance(result,Exception):raise result
                return result
            region=DdrRegion(service,binding,base=0,bytes_=256,guard=threading.Lock())
            with self.assertRaises(BindingUncertain):region.download(0,32)
            self.assertTrue(region.uncertain)
            with self.assertRaises(BindingUncertain):region.download(0,32)
            self.assertEqual(len(calls),1)


@unittest.skipUnless(TOOL.exists() and WINDOW.exists() and shutil.which('iverilog') and shutil.which('vvp'),
                     'actual HIFM source/RTL simulator unavailable')
class HifmWindowRTLTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory();root=Path(cls.temp.name)
        cls.image=root/'window.vvp'
        subprocess.run(['iverilog','-g2012','-s','ualink_hifm_group_window_tb','-o',str(cls.image),str(WINDOW),
                        str(ROOT/'verification/tb/ualink_hifm_group_window_tb.sv')],check=True,capture_output=True,text=True)
        cls.helper=root/'helper';cls.helper.write_text('#!/bin/sh\nexec "'+shutil.which('vvp')+'" "'+str(cls.image)+'"\n');cls.helper.chmod(0o755)
        cls.tools=load_hifm_tools(TOOL,hashlib.sha256(TOOL.read_bytes()).hexdigest())
    @classmethod
    def tearDownClass(cls):cls.temp.cleanup()
    def setUp(self):
        self.mmio=self.tools.Mmio(self.helper,dict(device='RTL_fixture',offset=0,bytes=4096),timeout=2)
        self.lock=threading.Lock()
        self.window=GroupWindow(self.mmio,bar_offset=0,mapped_bytes=4096,group=0x2345,instance=2,
                                csr_bytes=8192,guard=self.lock,timeout=.05)
        self.window.verify_identity(0x89abcdef01234567)
    def tearDown(self):self.mmio.close()

    def test_real_window_upper_half_multibeat_and_stale_done(self):
        self.assertEqual(self.window.read32(0),0x55415331)
        self.assertEqual(self.window.read32(4096),0xcafe0400)
        payload=[0x12340000+i*0x101 for i in range(16)]
        self.window.write_words(8192-64,payload)
        self.assertEqual(self.window.read_words(8192-64,16),payload)
        self.assertEqual(self.window.read32(0),0x55415331)

    def test_preflight_rejects_before_shadow_or_command(self):
        previous=(self.mmio.read32(0),self.mmio.read32(0x14))
        for offset,count in [(8192,1),(8192-4,2),(1,1),(0,0),(0,17),(True,1)]:
            with self.assertRaises(AbiError):self.window.read_words(offset,count)
        for payload in ([],[True],[-1],[1<<32],list(range(17))):
            with self.assertRaises(AbiError):self.window.write_words(0,payload)
        self.assertEqual((self.mmio.read32(0),self.mmio.read32(0x14)),previous)

    def test_rejection_and_short_count(self):
        with self.assertRaises(BindingRejected):self.window.read32(0x1d00)
        self.assertFalse(self.window.uncertain)
        self.assertEqual(self.window.read32(0),0x55415331)
        with self.assertRaises(BindingUncertain):self.window.read32(0x1f00)
        self.assertTrue(self.window.uncertain)
        with self.assertRaises(BindingUncertain):self.window.write32(0,3)

    def test_timeout_preserves_busy_and_refuses_retry(self):
        with self.assertRaises(BindingUncertain):self.window.read32(0x1e00)
        self.assertTrue(self.mmio.read32(0x14)&1)
        with self.assertRaises(BindingUncertain):self.window.read32(0)
        self.assertTrue(self.mmio.read32(0x14)&1)
        other=GroupWindow(self.mmio,bar_offset=0,mapped_bytes=4096,group=0x2345,instance=2,csr_bytes=8192,guard=self.lock)
        with self.assertRaises(BindingBusy):other.read32(0)

    def test_exception_after_start_is_uncertain_even_if_hardware_completes(self):
        original=self.mmio.write32
        def fail_after_doorbell(offset,value):
            original(offset,value)
            if offset==0x10:raise OSError('transport failed after START reached RTL')
        with patch.object(self.mmio,'write32',side_effect=fail_after_doorbell):
            with self.assertRaises(BindingUncertain):self.window.write32(0x100,0xdeadbeef)
        self.assertTrue(self.window.uncertain)
        with self.assertRaises(BindingUncertain):self.window.write32(0x100,0x12345678)

    def test_two_callers_share_the_existing_guard(self):
        other=GroupWindow(self.mmio,bar_offset=0,mapped_bytes=4096,group=0x2345,instance=2,csr_bytes=8192,guard=self.lock)
        other.verify_identity(0x89abcdef01234567)
        errors=[]
        def worker(window,offset,seed):
            try:
                for n in range(5):
                    expected=[seed+n*16+j for j in range(16)]
                    window.write_words(offset,expected)
                    self.assertEqual(window.read_words(offset,16),expected)
            except Exception as exc:errors.append(exc)
        a=threading.Thread(target=worker,args=(self.window,0x400,0x12340000))
        b=threading.Thread(target=worker,args=(other,0x1000,0x56780000))
        a.start();b.start();a.join(10);b.join(10)
        self.assertFalse(a.is_alive() or b.is_alive());self.assertEqual(errors,[])

    def test_ualink_write_requires_verified_shell_identity(self):
        fresh=GroupWindow(self.mmio,bar_offset=0,mapped_bytes=4096,group=0x2345,instance=2,csr_bytes=8192,guard=self.lock)
        with self.assertRaises(AbiError):fresh.write32(0x400,0x11223344)
        with self.assertRaises(AbiError):fresh.verify_identity(1)
        with self.assertRaises(AbiError):fresh.write32(0x400,0x11223344)
        self.assertEqual(fresh.verify_identity(0x89abcdef01234567)['csr_bytes'],8192)
        fresh.write32(0x400,0x11223344)
        self.assertEqual(fresh.read32(0x400),0x11223344)
