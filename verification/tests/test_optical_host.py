"""Software CSR fixture + unchanged real HIFM DMA on a sparse file, not a board."""
from pathlib import Path
import hashlib
import io
import json
import os
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest.mock import patch
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'sw/lib'))
from ualtest.optical import (OpticalLoopback,optical_status,ethernet_test_frame,UOPT,UDMA,MAC,RX_HOST,HIFM_TOOLS_SHA256)
from ualtest.hifm_binding import DdrRegion,BindingBusy,BindingUncertain,load_hifm_tools,CONTROL_TX_HOST as TX_HOST,CONTROL_TX_PL as TX_PL,CONTROL_REGION_BYTES as SIZE
from ualtest.abi import AbiError
from ualtest.__main__ import main
from test_control_probe import OwnerGuard,ControlFixture,TOOL,BUILD

class OpticalFixture:
    def __init__(self,path,guard):
        self.path,self.guard=path,guard;self.control=ControlFixture(path,guard)
        self.opt={0:0x554f5054,4:1,8:15,0x10:1,0x14:0,0x18:2,0x1c:0,0x20:12,0x24:0,0x28:77,0x2c:0,0x30:BUILD&0xffffffff,0x34:BUILD>>32}
        self.dma={0:0x55444d41,4:1,8:3,0x10:0,0x14:0,0x18:60,0x1c:0,0x24:0,0x28:0,0x2c:0,0x30:0,
            0x50:0,0x54:0,0x58:60,0x5c:0,0x64:0,0x68:0,0x6c:0,0x70:0,0x74:0,0x78:0,0x7c:0,
            0x80:TX_PL&0xffffffff,0x84:TX_PL>>32,0x88:(TX_PL+SIZE)&0xffffffff,0x8c:(TX_PL+SIZE)>>32,
            0x90:SIZE,0x94:0,0x98:BUILD&0xffffffff,0x9c:BUILD>>32}
        self.mac={0:1};self.native_count=0;self.bad_extra=0
        self.tx_busy=self.rx_busy=self.rx_owned=self.rx_pending=False
        self.rejected=self.resynced=False;self.mode='normal';self.rx_fault=False;self.writes=[];self.reads=[];self.closed=False
    def status(self):
        ready=self.opt[0x14]==1
        status=(0x67 if self.opt[0x10]==0 and self.mode!='no_align' else 7)|(1<<19)|(1<<20)|(1<<21)|(1<<22)
        if ready:status|=(1<<16)|(1<<18)
        if self.mode=='native_pending':status|=1<<15
        return status
    def dma_status(self):
        ready=self.opt[0x14]==1
        return (int(ready)|(int(self.tx_busy)<<2)|(int(bool(self.dma[0x24]&(1<<16)))<<3)|
                (int(not self.tx_busy)<<6)|(int(self.rx_busy)<<7)|(int(bool(self.dma[0x64]&(1<<16)))<<8)|
                (int(self.rx_fault)<<9)|(int(self.rx_owned)<<10)|(int(not self.rx_busy and not self.rx_fault)<<11)|
                (int(self.rx_pending)<<12)|(int(self.rejected)<<13)|
                (int(ready and not self.tx_busy)<<16)|(int(ready and not self.rx_busy and not self.rx_fault)<<17))
    def read32(self,address):
        assert self.guard.held;self.reads.append(address)
        if 0x4000<=address<0x5000:return self.control.read32(address)
        if UOPT<=address<UOPT+4096:return self.status() if address==UOPT+12 else self.opt.get(address-UOPT,0)
        if UDMA<=address<UDMA+4096:return self.dma_status() if address==UDMA+12 else self.dma.get(address-UDMA,0)
        if MAC<=address<MAC+65536:
            if self.opt[0x10]:raise AssertionError('native read before actual POR eligibility')
            offset=address-MAC
            if offset in (0x818,0x820,0xe30,0xe38):return self.native_count+(self.bad_extra if offset==0xe30 else 0)
            return self.mac.get(offset,0)
        raise AssertionError('unassigned MMIO address')
    def write32(self,address,value):
        assert self.guard.held;self.writes.append((address,value))
        if UOPT<=address<UOPT+4096:self.opt[address-UOPT]=value;return
        if MAC<=address<MAC+65536:
            if self.opt[0x10]:raise AssertionError('native write before POR eligibility')
            self.mac[address-MAC]=value;return
        if not UDMA<=address<UDMA+4096:raise AssertionError('unassigned write')
        offset=address-UDMA
        if offset not in (0x20,0x60):self.dma[offset]=value;return
        if self.mode=='drop_go' and value==1:return
        if offset==0x60:
            if value==1:
                if self.rx_busy:self.rejected=True;return
                self.dma[0x68]+=1;self.rx_busy=True;self.rx_owned=True
            elif value==2:self.dma[0x64]&=~(1<<16);self.rx_busy=False
            return
        if value==2:self.dma[0x24]&=~(1<<16);self.tx_busy=False;return
        if self.tx_busy:self.rejected=True;return
        self.tx_busy=True;self.dma[0x28]+=1;self.dma[0x2c]+=1;self.native_count+=1
        length=self.dma[0x18];offset_tx=self.dma[0x10]|(self.dma[0x14]<<32)
        self.dma[0x24]=(1<<16)|(self.dma[0x1c]<<8)
        if not self.resynced:self.resynced=True
        elif self.rx_busy:
            length_rx=self.dma[0x58];offset_rx=self.dma[0x50]|(self.dma[0x54]<<32);padded=(length_rx+63)//64*64
            with self.path.open('r+b') as f:
                f.seek(TX_HOST+offset_tx);packet=bytearray(f.read(length))
                if self.mode=='bad_capture':packet[19]^=1
                data=packet+bytearray(padded-length)
                if self.mode=='bad_padding':data[-1]=1
                f.seek(RX_HOST+offset_rx);f.write(data)
            self.dma[0x6c]+=1;self.dma[0x70]=length_rx;self.dma[0x74]=padded;self.rx_owned=False
            # Independent 64B-word walk: split on a page change or eight words.
            bursts=0;words=0;page=None
            for address_word in range(offset_rx,offset_rx+padded,64):
                if words==0 or words==8 or address_word//4096!=page:bursts+=1;words=0;page=address_word//4096
                words+=1
            self.dma[0x78]=bursts
            self.dma[0x64]=(1<<16)|(self.dma[0x5c]<<8)
            if self.mode=='bad_tag':self.dma[0x64]^=1<<8
            if self.mode=='bad_writer_count':self.dma[0x74]+=64
            if self.mode=='bad_native_count':self.bad_extra=1
            if self.mode=='unknown_result':self.rx_fault=True;self.rx_owned=True;self.dma[0x64]|=0x13
        else:self.rx_pending=True
        if self.mode=='post_go_exception':raise OSError('GO side effect happened')
        if self.mode=='post_go_interrupt':raise KeyboardInterrupt('GO side effect happened')
    def close(self):self.closed=True

@unittest.skipUnless(TOOL.is_file(),'requires frozen real HIFM tools')
class OpticalHostTests(unittest.TestCase):
    def setUp(self):
        self.assertEqual(hashlib.sha256(TOOL.read_bytes()).hexdigest(),HIFM_TOOLS_SHA256)
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.path=Path(self.temp.name)/'ddr';self.path.touch()
        with self.path.open('r+b') as f:f.truncate(RX_HOST+SIZE)
        self.guard=OwnerGuard();self.mmio=OpticalFixture(self.path,self.guard);self.calls=[]
        self.tools=load_hifm_tools(TOOL,HIFM_TOOLS_SHA256)
        self.binding=dict(read_device=str(self.path),write_device=str(self.path),offset_semantics='positional_device_offset',test_ranges=[dict(base=TX_HOST,bytes=2*SIZE)])
        def service(binding,step,timeout):
            assert self.guard.held;self.calls.append(dict(step))
            return self.tools.bounded_dma(binding,step,timeout)
        self.tx=DdrRegion(service,self.binding,base=TX_HOST,bytes_=SIZE,guard=self.guard)
        self.rx=DdrRegion(service,self.binding,base=RX_HOST,bytes_=SIZE,guard=self.guard)
        self.owner=OpticalLoopback(self.mmio,self.tx,self.rx,mapped_bytes=1<<20,expected_build_id=BUILD,timeout=.01)
    def test_cold_read_only_local_status_never_touches_native_or_DMA(self):
        with self.guard:r=optical_status(self.mmio,mapped_bytes=1<<20,expected_build_id=BUILD)
        self.assertFalse(r['native_bridge_access']);self.assertEqual(r['gt_reset'],1)
        self.assertFalse(self.mmio.writes);self.assertFalse(self.calls);self.assertTrue(all(a<MAC for a in self.mmio.reads))
    def test_actual_HIFM_DMA_fresh_warmup_and_second_epoch_packet(self):
        r=self.owner.run(ethernet_test_frame(60,1),tag=255)
        self.assertTrue(r['warmup_sent']);self.assertEqual(r['native_good_frame_delta'],2)
        self.assertEqual(self.guard.entries,1);self.assertFalse(self.owner.uncertain)
        r=self.owner.run(ethernet_test_frame(1514,2),tx_offset=4097,rx_offset=4032,tag=0)
        self.assertFalse(r['warmup_sent']);self.assertEqual(r['physical_capture_bytes'],1536)
        self.assertEqual(self.mmio.dma[0x78],4);self.assertEqual(self.mmio.native_count,3);self.assertEqual(self.guard.entries,2)
        self.assertFalse(self.owner.uncertain);self.assertEqual(self.mmio.writes[-1],(UDMA+0x60,2))
    def test_complete_parameters_fail_before_IO(self):
        for payload,kwargs in ((b'a'*59,{}),(b'a'*1515,{}),(b'a'*60,dict(tx_offset=0)),(b'a'*60,dict(rx_offset=1)),(b'a'*60,dict(tag=256)),(b'a'*60,dict(tx_offset=SIZE))):
            with self.subTest(kwargs=kwargs),self.assertRaises(AbiError):self.owner.run(payload,**kwargs)
        self.assertFalse(self.mmio.reads);self.assertFalse(self.mmio.writes);self.assertFalse(self.calls)
    def test_busy_wrong_identity_and_ambiguous_counters_do_not_touch_buffers(self):
        self.mmio.control.words[12]=1
        with self.assertRaises(BindingBusy):self.owner.run(ethernet_test_frame(60))
        self.mmio.control.words[12]=0;self.mmio.opt[0]^=1
        with self.assertRaises(AbiError):self.owner.run(ethernet_test_frame(60))
        self.mmio.opt[0]^=1;self.mmio.dma[0x28]=1
        with self.assertRaises(BindingBusy):self.owner.run(ethernet_test_frame(60))
        self.assertFalse(self.mmio.writes);self.assertFalse(self.calls)
    def test_source_DMA_error_prevents_ARM_and_never_retries(self):
        self.tx.service=lambda *a,**k:0
        with self.assertRaises(BindingUncertain):self.owner.run(ethernet_test_frame(60))
        self.assertTrue(self.owner.uncertain);self.assertNotIn((UDMA+0x60,1),self.mmio.writes)
        count=len(self.mmio.writes)
        with self.assertRaises(BindingUncertain):self.owner.run(ethernet_test_frame(60))
        self.assertEqual(len(self.mmio.writes),count)
    def test_error_phases_preserve_RX_result_and_external_owner(self):
        for mode in ('bad_capture','bad_padding','bad_tag','bad_writer_count','bad_native_count','unknown_result','post_go_exception','drop_go','no_align','native_pending'):
            with self.subTest(mode=mode):
                self.setUp();self.mmio.mode=mode
                with self.assertRaises(BindingUncertain):self.owner.run(ethernet_test_frame(60))
                self.assertTrue(self.owner.uncertain);self.assertNotIn((UDMA+0x60,2),self.mmio.writes)
                before=(len(self.mmio.reads),len(self.mmio.writes),len(self.calls))
                with self.assertRaises(BindingUncertain):self.owner.run(ethernet_test_frame(60))
                self.assertEqual((len(self.mmio.reads),len(self.mmio.writes),len(self.calls)),before)
    def test_interrupt_after_GO_is_UNKNOWN_without_consumption(self):
        self.mmio.mode='post_go_interrupt'
        with self.assertRaises(BindingUncertain):self.owner.run(ethernet_test_frame(60))
        self.assertTrue(self.owner.uncertain);self.assertNotIn((UDMA+0x20,2),self.mmio.writes)
    def cli(self,command='optical-loopback',*,close_error=False,extra=()):
        helper=Path(self.temp.name)/'helper';helper.touch()
        binding=Path(self.temp.name)/'binding.json'
        binding.write_text(json.dumps(dict(address_map_confirmed=True,mmio=dict(device=str(self.path),offset=0,bytes=1<<20),control_build_id=f'{BUILD:016x}',dma=self.binding)))
        argv=[command,'--binding',str(binding),'--hifm-tools',str(TOOL),'--hifm-sha256',HIFM_TOOLS_SHA256,'--mmio-helper',str(helper),*extra]
        real_dma=self.tools.bounded_dma
        def service(*args,**kwargs):
            assert self.guard.held;self.calls.append(args[1]);return real_dma(*args,**kwargs)
        def close():
            self.mmio.closed=True
            if close_error:raise OSError('transport close failed')
        self.mmio.close=close
        out,err=io.StringIO(),io.StringIO()
        with patch('ualtest.__main__.load_hifm_tools',return_value=self.tools),patch.object(self.tools,'Mmio',return_value=self.mmio) as opened,patch('ualtest.__main__.threading',SimpleNamespace(Lock=lambda:self.guard)),patch.object(self.tools,'bounded_dma',service),patch('sys.stdout',out),patch('sys.stderr',err):
            rc=main(argv)
        return rc,out.getvalue(),err.getvalue(),opened.call_count
    def test_cli_read_only_and_actual_HIFM_file_DMA(self):
        rc,out,err,opened=self.cli('optical-status')
        self.assertEqual((rc,err,opened),(0,'',1));self.assertFalse(json.loads(out)['native_bridge_access'])
        self.assertFalse(self.calls);self.assertFalse(self.mmio.writes);self.assertTrue(self.mmio.closed)
        rc,out,err,opened=self.cli(extra=('--bytes','1514','--rx-offset','4032'))
        self.assertEqual((rc,err,opened),(0,'',1));self.assertEqual(json.loads(out)['physical_capture_bytes'],1536)
    def test_cli_keeps_primary_UNKNOWN_when_close_fails(self):
        self.mmio.mode='post_go_exception'
        rc,out,err,opened=self.cli(close_error=True)
        result=json.loads(err)
        self.assertEqual((rc,out,opened),(4,'',1));self.assertEqual(result['status'],'UNKNOWN')
        self.assertTrue(result['retain_actual_HIFM_owner']);self.assertIn('warmup_tx',result['error'])
        self.assertNotIn((UDMA+0x60,2),self.mmio.writes)
    def test_cli_cleanup_failure_after_success_retains_owner(self):
        rc,out,err,opened=self.cli(close_error=True)
        self.assertEqual((rc,out,opened),(4,'',1));self.assertIn('cleanup',json.loads(err)['error'])
    def test_cli_parameter_error_before_open(self):
        rc,out,err,opened=self.cli(extra=('--rx-offset','1'))
        self.assertEqual((rc,out,opened),(2,'',0));self.assertFalse(self.mmio.reads);self.assertFalse(self.calls)
    def test_read_only_cli_with_real_HIFM_Mmio_helper_and_unchanged_file(self):
        import shutil,subprocess
        if not shutil.which('cc'):self.skipTest('requires C compiler for original HIFM helper')
        helper=Path(self.temp.name)/'mmio32'
        subprocess.run(['cc','-std=c11','-O2',str(TOOL.parent/'mmio32.c'),'-o',str(helper)],check=True,capture_output=True)
        image=bytearray(1<<20)
        with self.guard:
            for base,offsets in ((0x4000,self.mmio.control.words),(UOPT,{**self.mmio.opt,12:0}),(UDMA,{**self.mmio.dma,12:0})):
                for offset in offsets:image[base+offset:base+offset+4]=self.mmio.read32(base+offset).to_bytes(4,'little')
        bar=Path(self.temp.name)/'bar';bar.write_bytes(image)
        binding=Path(self.temp.name)/'real-binding.json'
        binding.write_text(json.dumps(dict(address_map_confirmed=True,mmio=dict(device=str(bar),offset=0,bytes=1<<20),control_build_id=f'{BUILD:016x}')))
        out=io.StringIO()
        with patch('sys.stdout',out):
            rc=main(['optical-status','--binding',str(binding),'--hifm-tools',str(TOOL),'--hifm-sha256',HIFM_TOOLS_SHA256,'--mmio-helper',str(helper)])
        self.assertEqual(rc,0);self.assertFalse(json.loads(out.getvalue())['native_bridge_access'])
        self.assertEqual(bar.read_bytes(),image);self.assertFalse(self.calls)
