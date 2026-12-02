#!/usr/bin/env python3
"""Fail-closed input receipt checks, not a synthesis or timing acceptance test."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess

ROOT=Path(__file__).resolve().parents[1]

def rows(path):
    seen={}
    for line in Path(path).read_text().splitlines():
        if not line.strip():continue
        match=re.fullmatch(r'([a-f0-9]{64}) (\S+)',line)
        if not match:raise ValueError('malformed source receipt')
        sha,key=match.groups()
        if key in seen and seen[key]!=sha:raise ValueError('conflicting duplicate input')
        seen[key]=sha
    if not seen:raise ValueError('empty source receipt')
    return seen

def checked_path(root,key):
    keypath=Path(key)
    if keypath.is_absolute() or '..' in keypath.parts:raise ValueError('non-relative source path')
    root=Path(root).resolve();path=(root/keypath).resolve()
    if not path.is_relative_to(root):raise ValueError('source escaped root')
    return path

def check_hash(path,sha):
    if hashlib.sha256(path.read_bytes()).hexdigest()!=sha:raise ValueError('input changed: '+str(path))

def verify_hifm(hifm,lock):
    entries=rows(lock)
    for key,sha in entries.items():check_hash(checked_path(hifm,key),sha)
    if (Path(hifm)/'VERSION').read_text().strip()!='0.1.4':raise ValueError('frozen HIFM 0.1.4 required')
    return len(entries)

def verify_receipt(manifest,roots):
    entries=rows(manifest)
    for key,sha in entries.items():
        namespace,separator,relative=key.partition('/')
        # C34 historical invocation used this one relative [info script] row.
        if key=='scripts/ma_x3_optical_dma_bd.tcl':namespace,relative='UALink',key
        elif not separator or namespace not in roots:raise ValueError('unrecognized source namespace: '+key)
        check_hash(checked_path(roots[namespace],relative),sha)
    return len(entries)

def verify_release(root,tag):
    def git(*args):return subprocess.check_output(['git','-C',str(root),*args],text=True).strip()
    if not re.fullmatch(r'ualink-[a-zA-Z0-9][a-zA-Z0-9._-]*',tag):raise ValueError('explicit UALink candidate tag required')
    ref='refs/tags/'+tag
    if git('cat-file','-t',ref)!='tag':raise ValueError('annotated candidate tag required')
    commit=git('rev-parse','--verify',ref+'^{commit}')
    if git('rev-parse','HEAD')!=commit or git('status','--porcelain','--untracked-files=normal'):raise ValueError('clean checkout of exact tagged source required')
    return commit

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hifm',required=True);parser.add_argument('--tag',required=True)
    parser.add_argument('--board');parser.add_argument('--native-ip')
    args=parser.parse_args()
    result=dict(commit=verify_release(ROOT,args.tag),tag=args.tag,hifm_version='0.1.4',
                hifm_source_commit='8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4',
                hifm_locked_files=verify_hifm(args.hifm,ROOT/'fpga/targets/ma_x3/hifm_optical_sources.sha256'))
    if args.board:
        if not args.native_ip:raise ValueError('native donor root required')
        board=Path(args.board)
        roots=dict(UALink=ROOT,HIFM=Path(args.hifm),BUILD=board/'base',DONOR_IP=Path(args.native_ip))
        result['generated_source_rows']=verify_receipt(board/'dma_sources.sha256',roots)
    result['scope']='INPUT_HASHES_ONLY_NOT_STA_OR_DEVICE'
    print(json.dumps(result,sort_keys=True))
if __name__=='__main__':main()
