#!/usr/bin/env python3
"""Frozen C39 PL replay with C43 clock cut/BFMs, not whole hard-IP simulation."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from check_optical_build_inputs import verify_release, verify_hifm
from prepare_optical_timed_tb import derive
from prepare_optical_timing_sdf import adapt

ROOT = Path(__file__).resolve().parents[1]
EXPORT_HASHES = {
    'functional.v':'16c49913be1bbb87cd43eed667cb9659e4d7eed50e74c37c54fc6155ed31ead7',
    'timing.v':'ca3cf40ce254ca1254a7deb1c7108ecdb0f9744474b1dd8f605f0ce6aca2b746',
}
DCP_SHA = '8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8'


def baseline_warnings():
    path=ROOT/'reports/implementation/optical_mapped_functional_2026-12-03/positive/simulation.log'
    raw=path.read_bytes()
    if hashlib.sha256(raw).hexdigest()!='de51916a43c77b7b5fe92d23af68311b8945ca511c33392f2d333ac61ca654d9':
        raise ValueError('C40 warning baseline changed')
    return {line.replace('ualink_optical_dma_mapped_tb','ualink_optical_dma_timed_tb')
            for line in raw.decode().splitlines() if line.startswith('Warning: [Unisim RAMB')}


def check_logs(elaboration, simulation, mode, variant):
    combined = elaboration+'\n'+simulation
    if re.search(r'error:|error!|timing\s+violation', combined, re.I):
        raise ValueError('unexpected model/annotation/timing error')
    allowed=[]; known=baseline_warnings()
    for line in combined.splitlines():
        if re.match(r'\s*warning:', line, re.I):
            if '[XSIM 43-3431]' in line or line in known:
                allowed.append(line)
            else:
                raise ValueError('unreviewed warning: '+line)
    if mode != 'functional' and 'SDF backannotation was successful' not in elaboration:
        raise ValueError('no successful SDF annotation')
    if variant == 'positive':
        if re.search(r'Fatal:',simulation,re.I) or 'PASS OPTICAL_PHASED' not in simulation:
            raise ValueError('positive oracle failed')
    elif variant == 'negative':
        if simulation.count('Fatal:') != 1 or 'Fatal: RX independent byte/padding mismatch' not in simulation or 'PASS OPTICAL_PHASED' in simulation:
            raise ValueError('golden negative did not fail exactly as expected')
    else:
        raise ValueError('invalid runtime variant')
    return allowed


def check_missing_root(elaboration):
    # XSim can exit 0 after skipping annotation. Require its exact observed
    # warning chain and reject any simultaneous unrelated error or warning.
    if re.search(r'error:|error!|fatal:|timing\s+violation',elaboration,re.I) or 'SDF backannotation was successful' in elaboration:
        raise ValueError('unexpected error or successful annotation in missing-root negative')
    missing=0; skipped=0
    for line in elaboration.splitlines():
        if not re.match(r'\s*warning:',line,re.I):continue
        if '[XSIM 43-3431]' in line:continue
        if re.fullmatch(r'WARNING: \[XSIM 43-5654\] Unable to find instance path /wrong_root/\S+ in the HDL hierarchy\. Returning without back annotation\.',line):
            missing+=1
        elif line=='WARNING: [XSIM 43-3918] Unable to determine HDL language type of design hierarchy in SDF. Returning without back annotation.':
            skipped+=1
        else:
            raise ValueError('unreviewed missing-root diagnostic: '+line)
    if missing!=1 or skipped!=1:
        raise ValueError('missing-root warning chain not observed exactly once')


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--export',required=True);p.add_argument('--filters',required=True)
    p.add_argument('--hifm',required=True);p.add_argument('--out',required=True);p.add_argument('--tag',required=True)
    p.add_argument('--mode',required=True,choices=('functional','fast','slow'))
    p.add_argument('--variant',default='positive',choices=('positive','negative','bad-root'))
    a=p.parse_args();out=Path(a.out).resolve();ex=Path(a.export).resolve();filters=Path(a.filters).resolve()
    if out.exists():raise ValueError('fresh output required')
    commit=verify_release(ROOT,a.tag)
    verify_hifm(Path(a.hifm),ROOT/'fpga/targets/ma_x3/hifm_optical_sources.sha256')
    identity=(filters/'identity.txt').read_text()
    if 'DCP_SHA256='+DCP_SHA not in identity or f'BENCH_TAG={a.tag} BENCH_COMMIT={commit}' not in identity:
        raise ValueError('export identity changed')
    for name,sha in EXPORT_HASHES.items():
        if hashlib.sha256((ex/name).read_bytes()).hexdigest()!=sha:raise ValueError('C40 netlist changed')
    if a.variant=='bad-root' and a.mode=='functional':raise ValueError('bad root requires timing mode')
    out.mkdir(parents=True)
    netlist='functional.v' if a.mode=='functional' else 'timing.v'
    shutil.copyfile(ex/netlist,out/'dut.v')
    tb=derive(0x88a641249468923e,a.variant=='negative',a.hifm)
    (out/'tb.sv').write_text(tb)
    receipt={'commit':commit,'tag':a.tag,'DCP_sha256':DCP_SHA,'mode':a.mode,'variant':a.variant,
             'netlist_sha256':EXPORT_HASHES[netlist],'fixture_sha256':hashlib.sha256(tb.encode()).hexdigest(),
             'scope':'FINAL_PARENT_PL_EXPLICIT_DDR_APP_MODELS_NOT_NOC_PCIE_DDRMC_NATIVE_MAC_BOARD_CORE'}
    sdf_args=[]
    if a.mode!='functional':
        raw=(filters/(a.mode+'-filter.sdf')).read_bytes()
        sdf,counts,excluded,clocks=adapt(raw.decode())
        (out/'dut.sdf').write_text(sdf)
        receipt.update(raw_SDF_sha256=hashlib.sha256(raw).hexdigest(),
                       adapted_SDF_sha256=hashlib.sha256(sdf.encode()).hexdigest(),
                       boundary_counts=counts,clock_destination_count=len(clocks))
        (out/'excluded-connections.json').write_text(json.dumps(excluded,indent=2)+'\n')
        root='/wrong_root' if a.variant=='bad-root' else '/ualink_optical_dma_timed_tb/dut'
        sdf_args=['--sdfmin' if a.mode=='fast' else '--sdfmax',root+'='+str(out/'dut.sdf'),
                  '--transport_int_delays','--pulse_r','0','--pulse_int_r','0']
    (out/'input.json').write_text(json.dumps(receipt,indent=2)+'\n')
    binpath=Path('/home/a7048/tools/amd/2025.2/Vivado/bin')
    env=dict(os.environ,LOCPATH='/home/a7048/tools/fc4-python/locales')
    commands=[]
    def run(tool,args,log,check=True):
        cmd=[str(binpath/tool),*args];commands.append(cmd)
        (out/'commands.json').write_text(json.dumps(commands,indent=2)+'\n')
        with (out/log).open('w') as f:
            status=subprocess.run(cmd,cwd=out,env=env,stdout=f,stderr=subprocess.STDOUT).returncode
        if check and status:raise ValueError(f'{tool} failed ({status}); see {out/log}')
        return status
    run('xvlog',['--sv','dut.v','tb.sv',str(binpath/'../data/verilog/src/glbl.v')],'compile.log')
    library='unisims_ver' if a.mode=='functional' else 'simprims_ver'
    status=run('xelab',['-mt','4','-L',library,'-L','secureip','work.ualink_optical_dma_timed_tb','work.glbl',
                         '-s','replay',*sdf_args],'elaborate.log',check=a.variant!='bad-root')
    elaboration=(out/'elaborate.log').read_text()
    if a.variant=='bad-root':
        # A positive process exit alone is not enough to accept a missing root.
        check_missing_root(elaboration)
        receipt.update(result='EXPECTED_SDF_ROOT_FAILURE',elaboration_status=status)
    else:
        run('xsim',['replay','--runall'],'simulation.log')
        receipt['allowed_warnings']=check_logs(elaboration,(out/'simulation.log').read_text(),a.mode,a.variant)
        receipt['result']='EXPECTED_ORACLE_RESULT_NO_UNEXPLAINED_TIMING_ERRORS'
    receipt['artifact_sha256']={f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in sorted(out.iterdir()) if f.is_file()}
    (out/'result.json').write_text(json.dumps(receipt,indent=2)+'\n')
    print(json.dumps({k:receipt[k] for k in ('mode','variant','result','commit')}))


if __name__=='__main__':main()
