"""Read-only complete input-file audit, not runtime annotation hit counts."""
from pathlib import Path
import re,json,hashlib
BASE=Path('/home/a7048/ualink-c45-20261203-r1')
PREFIX='ualink_hifm_optical_i/optical_dma/'
CLOCK='ualink_hifm_optical_i/pl_clocks/inst/clock_primitive_inst/BUFG_clkout2_inst/O'
record=re.compile(r'^\s*\(INTERCONNECT (\S+) (\S+) (.+)\)$',re.M)
def primitives(text,raw):
    result={}
    for block in text.split('\n(CELL '):
        m=re.search(r'\(INSTANCE ([^\n]*)\)',block)
        if not m or not m[1]:continue
        name=m[1]
        if raw:
            assert name.startswith(PREFIX)
            relative=name[len(PREFIX):]
            block=block.replace('(INSTANCE '+name+')','(INSTANCE '+relative+')')
            name=relative
        assert name not in result
        result[name]=block
    return result
r={'scope':'FILE_CONTENT_PRESERVATION_NOT_MEASURED_RUNTIME_ANNOTATION_HITS','corners':{}}
for mode in ('fast','slow'):
    source=BASE/'export'/(mode+'-filter.sdf');target=BASE/(mode+'-positive')/'dut.sdf'
    raw=source.read_text();adapted=target.read_text()
    a=primitives(raw,True);b=primitives(adapted,False)
    assert a==b and len(a)==18768
    expected=set();clock_records=[]
    for s,d,delay in record.findall(raw):
        if s.startswith(PREFIX) and d.startswith(PREFIX):expected.add((s[len(PREFIX):],d[len(PREFIX):],delay))
        elif s==CLOCK and d.startswith(PREFIX):
            expected.add(('clk',d[len(PREFIX):],delay));clock_records.append((d[len(PREFIX):],delay))
    actual=record.findall(adapted)
    assert len(actual)==len(set(actual))==73268 and set(actual)==expected
    tc={name for name,block in b.items() if '(TIMINGCHECK' in block}
    clocked={d.rsplit('/',1)[0] for d,delay in clock_records}
    assert tc==clocked and len(tc)==9000 and len(clock_records)==9039
    values=[float(n) for d,delay in clock_records for n in re.findall(r'[-+]?\d+\.\d+',delay)]
    assert max(values)<5000
    r['corners'][mode]={'raw_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'adapted_sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'identical_primitive_timing_blocks':len(a),'iopath_records':adapted.count('(IOPATH '),'timingcheck_instances':len(tc),'clock_wire_records':len(clock_records),'exact_selected_interconnect_records':len(actual),'wire_delay_ps_min':min(values),'wire_delay_ps_max':max(values)}
(BASE/'input-audit.json').write_text(json.dumps(r,indent=2)+'\n')
print(json.dumps(r,indent=2))
