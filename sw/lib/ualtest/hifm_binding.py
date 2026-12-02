"""UALink debug adaptation over existing HIFM services, without a new transport.

Callers retain the actual HIFM resource lease and quiescence/visibility contracts.
No physical addresses, devices, group IDs or recovery actions are inferred.
"""
import hashlib
import importlib.util
import math
from pathlib import Path
import time
from contextlib import nullcontext
from . import _abi_generated as A
from .abi import AbiError,validate_identity
from .arithmetic import _uint, validate_range


class BindingBusy(RuntimeError):
    pass


class BindingUncertain(RuntimeError):
    """An operation may still own hardware state. Do not automatically retry."""


class BindingRejected(RuntimeError):
    pass


def load_hifm_tools(path, expected_sha256):
    """Load the explicitly selected HIFM implementation, without running its CLI."""
    path=Path(path).resolve()
    if not isinstance(expected_sha256,str) or len(expected_sha256)!=64:
        raise AbiError('explicit SHA256 of the selected HIFM source is required')
    data=path.read_bytes()
    if hashlib.sha256(data).hexdigest()!=expected_sha256.lower():
        raise AbiError('HIFM source digest differs from the selected binding')
    spec=importlib.util.spec_from_file_location('_ualink_selected_hifm_debug',path)
    if spec is None or spec.loader is None:raise AbiError('cannot load selected HIFM Python tool')
    module=importlib.util.module_from_spec(spec)
    exec(compile(data,str(path),'exec'),module.__dict__)
    if not callable(getattr(module,'Mmio',None)) or not callable(getattr(module,'bounded_dma',None)):
        raise AbiError('selected HIFM tool does not expose the reviewed services')
    return module


def _timeout(value):
    if type(value) not in (int,float) or not 0<value<=60 or not math.isfinite(value):
        raise AbiError('finite service timeout in (0,60] seconds is required')
    return value


class GroupWindow:
    """Existing fc4_bar_window protocol; each complete request holds caller's guard.

    mmio must be the existing ordered HIFM read32/write32 service. guard is a
    reusable context manager supplied by the actual resource owner; this class
    does not create a lock or establish cross-process exclusivity.
    """
    def __init__(self,mmio,*,bar_offset,mapped_bytes,group,instance,csr_bytes,guard,timeout=2):
        for name,value,bits in [('bar_offset',bar_offset,32),('mapped_bytes',mapped_bytes,32),
                                ('group',group,16),('instance',instance,16),('csr_bytes',csr_bytes,32)]:
            _uint(name,value,bits)
        if bar_offset%4 or csr_bytes%4 or csr_bytes<4:raise AbiError('aligned nonempty CSR window required')
        validate_range(bar_offset,0xc0,mapped_bytes)
        if not callable(getattr(guard,'__enter__',None)) or not callable(getattr(guard,'__exit__',None)):
            raise AbiError('existing resource-owner guard context required')
        self.mmio,self.base,self.group,self.instance=mmio,bar_offset,group,instance
        self.csr_bytes,self.guard,self.timeout=csr_bytes,guard,_timeout(timeout)
        self._uncertain=False
        self._verified_build_id=None

    @property
    def uncertain(self):return self._uncertain

    def verify_identity(self,expected_build_id):
        """Permit CSR writes only after explicit image + ABI identity verification."""
        _uint('expected_build_id',expected_build_id,64,positive=True)
        with self.guard:
            self._verified_build_id=None
            read=lambda offset:self._access(offset,1,_guard_held=True)[0]
            sid,version=read(A.REG_SHELL_ID),read(A.REG_ABI_VERSION)
            if sid!=A.SHELL_ID or version!=A.ABI_VERSION:
                raise AbiError('incompatible UALink shell identity/ABI')
            build=lambda:read(A.REG_BUILD_ID_LO)|(read(A.REG_BUILD_ID_HI)<<32)
            before=build()
            identity=dict(shell_id=sid,abi_version=version,csr_bytes=read(A.REG_CSR_BYTES),
                          descriptor_bytes=read(A.REG_DESCRIPTOR_BYTES),result_bytes=read(A.REG_RESULT_BYTES))
            validate_identity(**identity)
            if before!=expected_build_id or build()!=expected_build_id or self.csr_bytes>identity['csr_bytes']:
                raise AbiError('build identity changed/mismatched or assigned CSR view is too large')
            self._verified_build_id=expected_build_id
            return dict(identity,build_id=expected_build_id)

    def _access(self,offset,count,words=None,*,_guard_held=False):
        _uint('offset',offset,32);_uint('count',count,5,positive=True)
        if offset%4 or count>16:raise AbiError('aligned 1..16 word request required')
        validate_range(offset,count*4,self.csr_bytes)
        if words is not None:
            words=list(words)
            if len(words)!=count:raise AbiError('write word count differs')
            for value in words:_uint('word',value,32)
        with (nullcontext() if _guard_held else self.guard):
            if self._uncertain:raise BindingUncertain('earlier management request requires coordinated recovery')
            if words is not None and self._verified_build_id is None:
                raise AbiError('UALink shell/build identity must be verified before CSR writes')
            m,b=self.mmio,self.base
            if m.read32(b+0x0c)!=0x00010000:raise AbiError('unsupported HIFM group-window protocol')
            if m.read32(b+0x14)&1:raise BindingBusy('HIFM group window is already busy')
            m.write32(b,(self.instance<<16)|self.group);m.write32(b+4,offset);m.write32(b+8,count)
            if words is not None:
                for index,value in enumerate(words):m.write32(b+0x40+index*4,value)
            # Latch before attempting START: an exception can occur after its side effect.
            self._uncertain=True
            try:
                m.write32(b+0x10,2 if words is not None else 1)
                deadline=time.monotonic()+self.timeout
                while True:
                    status=m.read32(b+0x14)
                    if not status&1 and status&2:break
                    if time.monotonic()>=deadline:raise BindingUncertain('management request timed out; not cancelled/retried')
                    time.sleep(.0001)
                result=m.read32(b+0x18)
                if result:
                    self._uncertain=False
                    raise BindingRejected(f'HIFM group response result={result}')
                if m.read32(b+0x1c)!=count:raise BindingUncertain('management response count differs')
                data=[m.read32(b+0x80+index*4) for index in range(count)] if words is None else []
                self._uncertain=False
                return data
            except BindingRejected:raise
            except Exception as exc:
                if isinstance(exc,BindingUncertain):raise
                raise BindingUncertain('management request/response failed; no retry') from exc

    def read_words(self,offset,count):return self._access(offset,count)
    def write_words(self,offset,words):
        if not isinstance(words,(list,tuple)) or not words:raise AbiError('nonempty word list required')
        snapshot=list(words);self._access(offset,len(snapshot),snapshot)
    def read32(self,offset):return self.read_words(offset,1)[0]
    def write32(self,offset,value):self.write_words(offset,[value])


class DdrRegion:
    """Bounds-only adaptation to the actual HIFM bounded_dma service.

    This is not an ownership manager or visibility fence. The caller retains
    its HIFM resource lease and proves quiescence/authorization before using the region.
    """
    def __init__(self,dma_service,binding,*,base,bytes_,guard,timeout=30):
        _uint('base',base,63);_uint('bytes',bytes_,63,positive=True)
        if bytes_>(1<<63)-base:raise AbiError('DDR reservation overflows service address space')
        if not isinstance(binding,dict) or binding.get('offset_semantics')!='positional_device_offset':
            raise AbiError('confirmed HIFM positional-device-offset binding required')
        ranges=binding.get('test_ranges')
        if not isinstance(ranges,list):raise AbiError('HIFM assigned test_ranges required')
        covered=False
        for item in ranges:
            if not isinstance(item,dict):raise AbiError('invalid HIFM range')
            _uint('range base',item.get('base'),63);_uint('range bytes',item.get('bytes'),63,positive=True)
            if item['bytes']>(1<<63)-item['base']:raise AbiError('HIFM range overflows')
            if item['base']<=base and base-item['base']+bytes_<=item['bytes']:covered=True
        if not covered:raise AbiError('UALink reservation is outside HIFM assigned ranges')
        for name in ('read_device','write_device'):
            if not isinstance(binding.get(name),str) or not binding[name]:raise AbiError('explicit HIFM DMA devices required')
        if not callable(dma_service):raise AbiError('existing HIFM DMA service required')
        if not callable(getattr(guard,'__enter__',None)) or not callable(getattr(guard,'__exit__',None)):
            raise AbiError('existing HIFM resource guard required')
        # Snapshot only the source binding values used by the existing service.
        self.binding={name:binding[name] for name in ('read_device','write_device','offset_semantics')}
        self.service,self.base,self.bytes,self.guard,self.timeout=dma_service,base,bytes_,guard,_timeout(timeout)
        self._uncertain=False

    @property
    def uncertain(self):return self._uncertain

    def _transfer(self,offset,length,payload=None):
        validate_range(offset,length,self.bytes)
        if length>64*1024*1024:raise AbiError('HIFM debug service is limited to 64 MiB per call')
        step={'op':'dma_load' if payload is not None else 'dma_read','address':self.base+offset,'bytes':length}
        if payload is not None:step['_payload']=payload
        with self.guard:
            if self._uncertain:raise BindingUncertain('earlier DDR operation requires coordinated recovery')
            self._uncertain=True
            try:
                result=self.service(self.binding,step,timeout=self.timeout)
                if payload is None:
                    if not isinstance(result,bytes) or len(result)!=length:raise BindingUncertain('short/invalid DDR read')
                elif type(result) is not int or result!=length:raise BindingUncertain('short/invalid DDR write')
                self._uncertain=False
                return result
            except Exception as exc:
                if isinstance(exc,BindingUncertain):raise
                raise BindingUncertain('HIFM DDR service failed; no retry or ownership release') from exc

    def download(self,offset,length):return self._transfer(offset,length)
    def upload(self,offset,payload):
        if not isinstance(payload,(bytes,bytearray,memoryview)):raise AbiError('byte buffer required')
        data=bytes(payload);return self._transfer(offset,len(data),data)
