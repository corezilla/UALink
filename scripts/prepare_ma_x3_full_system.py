#!/usr/bin/env python3
"""Freeze committed HIFM/UALink inputs for an isolated complete-board workspace."""
import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import subprocess
import tarfile

HIFM_REF = '8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4'

def git(repo, *args):
    return subprocess.check_output(['git', '-C', str(repo), *args])

def extract_committed(repo, ref, paths, target):
    commit=git(repo,'rev-parse',ref+'^{commit}').decode().strip()
    archive=git(repo,'archive','--format=tar',commit,*paths)
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        for member in tar.getmembers():
            name=PurePosixPath(member.name)
            if name.is_absolute() or '..' in name.parts or member.issym() or member.islnk():
                raise ValueError('unsafe source archive member: '+member.name)
        tar.extractall(target,filter='data')
    files=[]
    for path in sorted(target.rglob('*')):
        if path.is_file():
            files.append({'path':path.relative_to(target).as_posix(),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    return {'commit':commit,'tree':git(repo,'rev-parse',commit+'^{tree}').decode().strip(),
            'archive_sha256':hashlib.sha256(archive).hexdigest(),'files':files}

def prepare(hifm,ualink,out,hifm_ref=HIFM_REF,ualink_ref='HEAD'):
    out=Path(out).resolve()
    if out.exists():raise ValueError('fresh output required')
    # Resolve both revisions before creating any output; never consume a dirty tree.
    for repo,ref in ((hifm,hifm_ref),(ualink,ualink_ref)):
        git(repo,'rev-parse','--verify',ref+'^{commit}')
    version=git(hifm,'show',hifm_ref+':VERSION').decode().strip()
    if version!='0.1.4':raise ValueError('reviewed HIFM VERSION must be 0.1.4')
    out.mkdir(parents=True)
    h=out/'HIFM';u=out/'UALink';h.mkdir();u.mkdir()
    manifest={'schema':1,'scope':'committed full-board source preparation; not integrated/synthesized/routed',
              'HIFM_VERSION':version,
              'HIFM':extract_committed(hifm,hifm_ref,['VERSION','firmware/acu-fpga'],h),
              'UALink':extract_committed(ualink,ualink_ref,['rtl','scripts','sw/abi'],u),
              'required_hierarchy':['CIPS_CPM','DDRMC_c2','DDRMC_c3','AXI_NoC','MRMAC','GTM','UALink'],
              'postsim_host':'a7048','program_hardware':False,
              'signoff':'NOT_RUN','business_replacement_and_new_optical_binding':'OPEN'}
    (out/'inputs.json').write_text(json.dumps(manifest,indent=2)+'\n')
    return manifest

def verify(bundle):
    bundle=Path(bundle).resolve()
    manifest=json.loads((bundle/'inputs.json').read_text())
    if manifest['schema']!=1 or manifest['HIFM_VERSION']!='0.1.4':
        raise ValueError('unsupported source manifest')
    for repo in ('HIFM','UALink'):
        if len(manifest[repo]['commit'])!=40 or not manifest[repo]['files']:
            raise ValueError('incomplete committed source identity')
        for item in manifest[repo]['files']:
            p=PurePosixPath(item['path'])
            if p.is_absolute() or '..' in p.parts:raise ValueError('unsafe source path')
            source=bundle/repo/p
            if source.is_symlink() or hashlib.sha256(source.read_bytes()).hexdigest()!=item['sha256']:
                raise ValueError('source drift: '+repo+'/'+str(p))
    if (bundle/'HIFM/VERSION').read_text().strip()!=manifest['HIFM_VERSION']:
        raise ValueError('VERSION drift')
    return manifest

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--verify',type=Path)
    parser.add_argument('--hifm',type=Path)
    parser.add_argument('--ualink',type=Path)
    parser.add_argument('--out',type=Path)
    parser.add_argument('--hifm-ref',default=HIFM_REF)
    parser.add_argument('--ualink-ref',default='HEAD')
    a=parser.parse_args()
    if a.verify:
        m=verify(a.verify);print(json.dumps({'source_hashes':'PASS','HIFM':m['HIFM']['commit'],'UALink':m['UALink']['commit']}));raise SystemExit(0)
    if not all((a.hifm,a.ualink,a.out)):parser.error('--hifm --ualink --out required for packing')
    m=prepare(a.hifm,a.ualink,a.out,a.hifm_ref,a.ualink_ref)
    print(json.dumps({'HIFM':m['HIFM']['commit'],'UALink':m['UALink']['commit'],'out':str(a.out),'scope':m['scope']}))
