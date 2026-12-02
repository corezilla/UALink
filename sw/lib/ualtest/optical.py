"""Engineering external self-loopback over unchanged HIFM services.

The caller retains the actual HIFM/board lease through all uncertainty, including
process exit. The reusable context guard serializes IO; it is not a DMA lease.
"""
import time
from .abi import AbiError
from .arithmetic import _uint, validate_range
from .hifm_binding import (DdrRegion, BindingBusy, BindingUncertain, _timeout,
    control_status, CONTROL_BAR_OFFSET, CONTROL_TX_HOST, CONTROL_TX_PL, CONTROL_REGION_BYTES)

UOPT=0x5000
UDMA=0x6000
MAC=0x10000
RX_HOST=CONTROL_TX_HOST+CONTROL_REGION_BYTES
RX_PL=CONTROL_TX_PL+CONTROL_REGION_BYTES
HIFM_TOOLS_SHA256='2f8bf2dcaf6643f00aa85e909b40eb9e857529af39cb9de9b2d75911258d51c4'
MAX32=(1<<32)-1
OPT_FAULT_MASK=sum(1<<b for b in (8,10,11,12,13,14,17,23,24))
DMA_FAULT_MASK=sum(1<<b for b in (1,4,9,13))
DMA_OCCUPIED_MASK=sum(1<<b for b in (2,3,5,7,8,10,12,14,15,18))
OPT_PHY_MASK=0x7f
MAC_CONFIG=((4,0xfff),(8,0x40000a24),(0x10,0x33),(0xc,0x00400c03),
            (0xd0,0),(0x10d0,0),(0x20d0,0),(0x30d0,0),(4,0))
MAC_READBACK=((0,1),(8,0x40000a24),(0xc,0x00400c03),(0x10,0x33),(0xd0,0))
COUNTERS={'tx_go':0x28,'tx_tail':0x2c,'rx_go':0x68,'rx_tail':0x6c}


def optical_status(mmio,*,mapped_bytes,expected_build_id):
    """Only local UDBG/UOPT/UDMA reads. Never touches uninitialized native IP."""
    _uint('mapped_bytes',mapped_bytes,32)
    if mapped_bytes!=1<<20:raise AbiError('actual optical platform BAR2 must map exactly 1 MiB')
    _uint('expected_build_id',expected_build_id,64,positive=True)
    diagnostic=control_status(mmio,bar_offset=CONTROL_BAR_OFFSET,mapped_bytes=mapped_bytes,
                              expected_build_id=expected_build_id)
    def r(base,offset):
        value=mmio.read32(base+offset);_uint('CSR read',value,32);return value
    def pair(base,offset):return r(base,offset)|(r(base,offset+4)<<32)
    for base,identity,cap,build_offset in ((UOPT,0x554f5054,15,0x30),(UDMA,0x55444d41,3,0x98)):
        if (r(base,0),r(base,4),r(base,8),pair(base,build_offset))!=(identity,1,cap,expected_build_id):
            raise AbiError('optical platform identity/version/capability/build mismatch')
    if (pair(UDMA,0x80),pair(UDMA,0x88),pair(UDMA,0x90))!=(CONTROL_TX_PL,RX_PL,CONTROL_REGION_BYTES):
        raise AbiError('actual optical PL resource map mismatch')
    if tuple(r(UOPT,a) for a in (0x20,0x24,0x28,0x2c))!=(12,0,77,0):
        raise AbiError('unsupported native 100G NRZ external-loop profile')
    opt,dma=r(UOPT,0xc),r(UDMA,0xc)
    if opt>>25 or dma>>19:raise AbiError('unsupported reserved status bits')
    out=dict(scope='independent_local_register_reads_not_atomic_snapshot',build_id=expected_build_id,
             diagnostic=diagnostic,optical_status=opt,dma_status=dma,gt_reset=r(UOPT,0x10),
             started=r(UOPT,0x14),present_raw=r(UOPT,0x18),los_raw=r(UOPT,0x1c),
             counters={name:r(UDMA,offset) for name,offset in COUNTERS.items()},
             tx_result_raw=r(UDMA,0x24),rx_result_raw=r(UDMA,0x64),
             writer_diagnostics_raw=dict(w_bytes=r(UDMA,0x74),b_bursts=r(UDMA,0x78),aw_pending=r(UDMA,0x7c)),
             engineering_capture_implemented=True,standard_core_implemented=False,
             native_bridge_access=False)
    if out['gt_reset'] not in (0,1) or out['started'] not in (0,1):raise AbiError('invalid local control state')
    if pair(UOPT,0x30)!=expected_build_id or pair(UDMA,0x98)!=expected_build_id:
        raise AbiError('image identity changed while reading status')
    return out


def ethernet_test_frame(length,seed=0):
    """Opaque Ethernet test bytes, complete pre-FCS frame; no UALink wire codec."""
    _uint('length',length,11);_uint('seed',seed,32)
    if not 60<=length<=1514:raise AbiError('engineering frame requires 60..1514 pre-FCS bytes')
    return bytes.fromhex('02000000000102000000000288b5')+bytes(((seed+i*37)^(i>>7))&255 for i in range(14,length))


def _bursts(offset,length):
    address=RX_PL+offset;remaining=(length+63)//64*64;count=0
    while remaining:
        size=min(512,4096-address%4096,remaining);count+=1;address+=size;remaining-=size
    return count


class OpticalLoopback:
    """One externally owned, quiet self-loop; no clear/retry/recovery mechanism."""
    def __init__(self,mmio,tx,rx,*,mapped_bytes,expected_build_id,timeout=2):
        if not isinstance(tx,DdrRegion) or not isinstance(rx,DdrRegion):raise AbiError('existing HIFM DdrRegions required')
        if tx.guard is not rx.guard:raise AbiError('one actual resource-owner guard must cover both regions')
        if (tx.base,rx.base,tx.bytes,rx.bytes)!=(CONTROL_TX_HOST,RX_HOST,CONTROL_REGION_BYTES,CONTROL_REGION_BYTES):
            raise AbiError('exact assigned TX/RX HIFM regions required')
        _uint('expected_build_id',expected_build_id,64,positive=True)
        if mapped_bytes!=1<<20:raise AbiError('exact 1 MiB BAR2 mapping required')
        self.mmio,self.tx,self.rx=mmio,tx,rx
        self.mapped_bytes,self.build_id,self.timeout=mapped_bytes,expected_build_id,_timeout(timeout)
        self._uncertain=False;self.stage='idle'

    @property
    def uncertain(self):return self._uncertain or self.tx.uncertain or self.rx.uncertain

    def _status(self):
        s=optical_status(self.mmio,mapped_bytes=self.mapped_bytes,expected_build_id=self.build_id)
        if s['optical_status']&OPT_FAULT_MASK or s['dma_status']&DMA_FAULT_MASK or s['diagnostic']['quarantined']:
            raise BindingUncertain('platform fault/quarantine/rejected write; preserve actual owner')
        if self._uncertain and s['diagnostic']['owned']:raise BindingUncertain('diagnostic owner appeared during optical operation')
        return s

    def _poll(self,fn,reason):
        deadline=time.monotonic()+self.timeout
        while True:
            value=fn()
            if value:return value
            if time.monotonic()>=deadline:raise BindingUncertain(reason+'; no cancel or retry')
            time.sleep(.0001)

    def _write(self,address,value):
        self._uncertain=True  # Exceptions can occur after a posted write took effect.
        self.mmio.write32(address,value)

    def _ready(self,s):
        opt=s['optical_status']
        return bool(s['dma_status']&1) and s['started']==1 and s['gt_reset']==0 and opt&OPT_PHY_MASK==0x67 and all(opt&(1<<b) for b in (18,20,21,22))

    def _native_readback(self):
        for offset,expected in MAC_READBACK:
            if self.mmio.read32(MAC+offset)!=expected:raise BindingUncertain('actual native MAC profile/readback mismatch')
        self._status()

    def _initialize(self,s):
        if s['started']:
            if not self._ready(s):raise BindingBusy('existing optical epoch is not ready; no reinitialization')
            self._native_readback();return
        if s['gt_reset']!=1 or any(s['counters'].values()):
            raise BindingBusy('partial/previous startup requires coordinated owner recovery')
        self.stage='phy_release'
        self._poll(lambda:self._status()['optical_status']&(1<<19),'GT minimum reset hold not met')
        self._write(UOPT+0x10,0)
        self._poll(lambda:self._status()['gt_reset']==0,'GT release not observed')
        self._poll(lambda:all(self._status()['optical_status']&(1<<b) for b in (20,21,22)),'native POR/config clock qualification timed out')
        if self.mmio.read32(MAC)!=1:raise BindingUncertain('native MRMAC version mismatch')
        self.stage='mac_config'
        for offset,value in MAC_CONFIG:self._write(MAC+offset,value)
        self._native_readback()
        self._poll(lambda:self._status()['optical_status']&OPT_PHY_MASK==0x67,'native alignment/status timed out')
        self._write(UOPT+0x14,1)
        self._poll(lambda:self._ready(self._status()),'actual START/APP qualification not observed')

    def _stats(self):
        self._poll(lambda:not self._status()['optical_status']&(1<<15),'native management request remains pending')
        self._write(MAC+0x2c,1)
        values=tuple(self.mmio.read32(MAC+a) for a in (0x818,0x820,0xe30,0xe38))
        for value in values:_uint('native packet counter',value,32)
        self._status();return values

    def _config(self,rx,offset,length,tag):
        base=0x50 if rx else 0x10
        for a,value in ((base,offset&MAX32),(base+4,offset>>32),(base+8,length),(base+12,tag)):
            self._write(UDMA+a,value)
        for a,value in ((base,offset&MAX32),(base+4,offset>>32),(base+8,length),(base+12,tag)):
            if self.mmio.read32(UDMA+a)!=value:raise BindingUncertain('DMA config write not accepted/frozen')
        self._status()

    def _go(self,rx,before):
        command,count=(0x60,0x68) if rx else (0x20,0x28)
        self._write(UDMA+command,1)
        def accepted():
            self._status();value=self.mmio.read32(UDMA+count)
            if value<before or value>before+1:raise BindingUncertain('GO counter reset/extra submission')
            return value==before+1
        self._poll(accepted,'actual helper GO acceptance timed out')

    def _result(self,rx,tag):
        address=0x64 if rx else 0x24
        def known():
            self._status();word=self.mmio.read32(UDMA+address)
            if word&~0x1ff1f:raise BindingUncertain('invalid result encoding')
            if not word&(1<<16):return False
            if word&31 or (word>>8)&255!=tag:raise BindingUncertain('error/UNKNOWN/stale result; not consumed')
            return word
        return self._poll(known,'DMA result timed out')

    def _consume(self,rx):
        self._write(UDMA+(0x60 if rx else 0x20),2)
        bits=((1<<7)|(1<<8)) if rx else ((1<<2)|(1<<3))
        self._poll(lambda:not self._status()['dma_status']&bits,'known result consumption not observed')

    def run(self,payload,*,tx_offset=4096,rx_offset=0,tag=1):
        if not isinstance(payload,(bytes,bytearray,memoryview)):raise AbiError('complete pre-FCS byte frame required')
        payload=bytes(payload);length=len(payload)
        if not 60<=length<=1514:raise AbiError('frame requires 60..1514 bytes')
        _uint('tx_offset',tx_offset,64);_uint('rx_offset',rx_offset,64);_uint('tag',tag,8)
        padded=(length+63)//64*64
        if tx_offset<64 or rx_offset%64:raise AbiError('TX must avoid warmup footprint; RX must be 64B aligned')
        validate_range(tx_offset,length,CONTROL_REGION_BYTES);validate_range(rx_offset,padded,CONTROL_REGION_BYTES)
        if (self.tx.base,self.rx.base,self.tx.bytes,self.rx.bytes)!=(CONTROL_TX_HOST,RX_HOST,CONTROL_REGION_BYTES,CONTROL_REGION_BYTES):
            raise AbiError('region identity changed')
        with self.tx.guard:
            if self.uncertain:raise BindingUncertain('prior uncertainty requires actual owner recovery, never automatic retry')
            self.stage='preflight';s=self._status()
            if s['diagnostic']['owned'] or s['dma_status']&DMA_OCCUPIED_MASK or s['optical_status']&(1<<9):
                raise BindingBusy('diagnostic/DMA/pending packet still owns state')
            c=s['counters'];fresh=not any(c.values())
            if not fresh and not (c['tx_go']==c['tx_tail']==c['rx_tail']+1 and c['rx_go']==c['rx_tail'] and c['rx_tail']>0):
                raise BindingBusy('ambiguous previous epoch; no automatic warmup/retry')
            needed=2 if fresh else 1
            if any(c[k]+(needed if k.startswith('tx_') else 1)>=MAX32 for k in c):
                raise BindingBusy('saturated/near-saturated counters cannot establish a new operation')
            try:
                self._initialize(s)
                s=self._status()
                if not self._ready(s) or s['dma_status']&DMA_OCCUPIED_MASK or s['dma_status']&((1<<16)|(1<<17))!=((1<<16)|(1<<17)):raise BindingUncertain('platform/helper readiness changed during startup')
                baseline=self._stats()
                if baseline!=(c['tx_tail'],)*4:raise BindingUncertain('native packet history differs from quiet self-loop epoch')
                if any(v+needed>=MAX32 for v in baseline):raise BindingUncertain('native counter near saturation')
                self.stage='source_upload';self._uncertain=True
                warmup=ethernet_test_frame(60,0x7b)
                if payload[:60]==warmup:warmup=warmup[:-1]+bytes([warmup[-1]^1])
                if fresh:
                    self.tx._transfer(0,60,warmup,_guard_held=True)
                    if self.tx._transfer(0,60,_guard_held=True)!=warmup:raise BindingUncertain('warmup source readback mismatch')
                self.tx._transfer(tx_offset,length,payload,_guard_held=True)
                if self.tx._transfer(tx_offset,length,_guard_held=True)!=payload:raise BindingUncertain('source readback mismatch')
                self.stage='rx_arm';self._config(True,rx_offset,length,tag);self._go(True,c['rx_go'])
                tx_go=c['tx_go']
                if fresh:
                    self.stage='warmup_tx';warm_tag=(tag-1)&255
                    self._config(False,0,60,warm_tag);self._go(False,tx_go);tx_go+=1
                    self._result(False,warm_tag);self._consume(False)
                self.stage='data_tx';self._config(False,tx_offset,length,tag);self._go(False,tx_go)
                self._result(False,tag)
                if self.mmio.read32(UDMA+0x30)!=0:raise BindingUncertain('source diagnostic error')
                self._consume(False)
                self.stage='receive_wait';self._result(True,tag)
                if (self.mmio.read32(UDMA+0x70),self.mmio.read32(UDMA+0x74),self.mmio.read32(UDMA+0x78),self.mmio.read32(UDMA+0x7c))!=(length,padded,_bursts(rx_offset,length),0):
                    raise BindingUncertain('VISIBLE result/writer geometry mismatch')
                self.stage='buffer_verify';received=self.rx._transfer(rx_offset,padded,_guard_held=True)
                if received!=payload+bytes(padded-length):raise BindingUncertain('target byte/padding mismatch; keep result/owner')
                self.stage='mac_counters';goal=c['tx_tail']+needed
                def mac_complete():
                    current=self._stats()
                    if any(v<baseline[i] or v>goal for i,v in enumerate(current)):raise BindingUncertain('native reset/unexpected packet count')
                    return current==(goal,)*4
                self._poll(mac_complete,'native good/total frame count did not complete')
                s=self._status();expected=dict(tx_go=c['tx_go']+needed,tx_tail=c['tx_tail']+needed,rx_go=c['rx_go']+1,rx_tail=c['rx_tail']+1)
                if not self._ready(s) or s['counters']!=expected or s['dma_status']&((1<<12)|(1<<15)):
                    raise BindingUncertain('unexpected pending packet or DMA epoch/counter mismatch')
                self._result(True,tag) # Revalidate held tag before consuming, after host oracle.
                self.stage='consume';self._consume(True)
                final=self._status()
                if final['counters']!=expected or final['dma_status']&DMA_OCCUPIED_MASK or not self._ready(final):
                    raise BindingUncertain('state changed at final handoff; owner retained')
                self._uncertain=False;self.stage='complete'
                return dict(status='PASS',scope='engineering_100G_external_self_loopback_HIFM_services_not_standard_Core',
                            tag=tag,frame_bytes=length,physical_capture_bytes=padded,padding_zero_bytes=padded-length,
                            warmup_sent=fresh,native_good_frame_delta=needed,host_readback_verified_bytes=padded,
                            build_id=self.build_id,standard_core_tested=False)
            except (Exception,KeyboardInterrupt) as exc:
                if not self._uncertain and isinstance(exc,(AbiError,BindingBusy)):raise
                self._uncertain=True
                if isinstance(exc,BindingUncertain):raise
                raise BindingUncertain('optical operation failed at '+self.stage+'; preserve HIFM owner, no retry') from exc
