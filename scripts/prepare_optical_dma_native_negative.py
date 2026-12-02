#!/usr/bin/env python3
"""Shift only RX golden reference; keep real native models/data/config unchanged."""
import hashlib
import json
from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
if len(sys.argv)!=2:raise SystemExit('usage: <fresh-fixture-directory>')
out=Path(sys.argv[1]).resolve()
if out.exists():raise SystemExit('fresh fixture required')
if any(c in str(root)+str(out) for c in '{}\\\n'):raise SystemExit('unsupported Tcl literal path')
tb=root/'verification/tb/ualink_optical_dma_native_tb.sv'
tcl=root/'scripts/ma_x3_optical_dma_native_sim.tcl'
s=tb.read_text();old="reg [63:0] expected_rx_source=64'h9fc001000;";new="reg [63:0] expected_rx_source=64'h9fc001001;"
if s.count(old)!=1:raise SystemExit('RX golden reference shape changed')
negative=s.replace(old,new)
t=tcl.read_text()
changes=[('set root [file normalize [file join [file dirname [info script]] ..]]','set root [file normalize {'+str(root)+'}]'),
 ('$root/verification/tb/ualink_optical_dma_native_tb.sv','{'+str(out/'negative.sv')+'}'),
 ('launch_simulation -mode behavioral','set expected_stop [catch {launch_simulation -mode behavioral} stop_detail]'),
 ('close_sim\n','catch {close_sim}\n'),
 ('if {[regexp {Fatal:|Error:|ERROR:|Input port \'wr_en\' has unknown} $data] || ![string match {*PASS OPTICAL_DMA_NATIVE real_MAC_GTM*} $data]} {error "actual platform simulation failed"}',
  'if {![string match {*Fatal: real native RX byte mismatch*} $data] || [string match {*PASS OPTICAL_DMA_NATIVE*} $data]} {error "RX golden mismatch was not uniquely detected by native data oracle"}'),
 ('OPTICAL_DMA_REAL_NATIVE_MODEL_PASS_NOT_NOC_HOST_BOARD_OR_STANDARD_CORE','NEGATIVE_NATIVE_RX_GOLDEN_REFERENCE_DETECTED_NOT_A_DUT_PASS')]
for a,b in changes:
 if t.count(a)!=1:raise SystemExit('native runner shape changed: '+a)
 t=t.replace(a,b)
out.mkdir(parents=True);(out/'negative.sv').write_text(negative);(out/'negative.tcl').write_text(t)
receipt={'scope':'expected_native_oracle_rejection_not_hardware_fault_injection_or_DUT_pass',
         'source_tb_sha256':hashlib.sha256(tb.read_bytes()).hexdigest(),
         'source_runner_sha256':hashlib.sha256(tcl.read_bytes()).hexdigest(),
         'changed_tb_exactly':{'old':old,'new':new},
         'derived_tb_sha256':hashlib.sha256(negative.encode()).hexdigest(),
         'derived_runner_sha256':hashlib.sha256(t.encode()).hexdigest()}
(out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps(receipt))
