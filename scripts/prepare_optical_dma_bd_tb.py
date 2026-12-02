#!/usr/bin/env python3
"""Derive C34 reset/metadata wrapper fixture from frozen C33 APP-model oracle."""
import hashlib
import json
from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
source=root/'verification/tb/ualink_optical_dma_tb.sv'
expected=json.loads((root/'reports/implementation/optical_dma_2026-12-02/confirmation.json').read_text())['source_sha256']['verification/tb/ualink_optical_dma_tb.sv']
if hashlib.sha256(source.read_bytes()).hexdigest()!=expected:raise SystemExit('unreviewed C33 testbench')
s=source.read_text()
for old,new in [
 (' reg  rst=0;', ' reg  rst=1;'),
 ('module ualink_optical_dma_tb;', 'module ualink_optical_dma_bd_tb;'),
 ("ualink_optical_dma #(.BUILD_ID(64'h1020304050607080)) dut(.*);", "wire rst_n=!rst;\n ualink_optical_dma_bd #(.BUILD_ID_HI(32'h10203040),.BUILD_ID_LO(32'h50607080)) dut(.*);"),
 ('PASS OPTICAL_DMA actual_HIFM_register_DMA_writer_fence', 'PASS OPTICAL_DMA_BD real_XPM_HIFM_register_DMA_writer_fence')]:
 if s.count(old)!=1:raise SystemExit('C33 fixture shape changed: '+old)
 s=s.replace(old,new)
s=s.replace('dut.','dut.engine.')
if len(sys.argv)!=2:raise SystemExit('usage: <fresh-derived-output.sv>')
p=Path(sys.argv[1]);p.parent.mkdir(parents=True,exist_ok=True)
with p.open('x') as f:f.write(s)
print(json.dumps({'source_sha256':expected,'derived_sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'scope':'same_C33_APP_model_oracle_real_XPM_reset_wrapper_not_native_MAC_NoC_SDF'}))
