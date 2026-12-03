#!/usr/bin/env python3
"""Port-only F_impl fixture from frozen C33 oracle; deliberately not SDF-ready."""
import argparse
import hashlib
import json
import re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'verification/tb/ualink_optical_dma_tb.sv'
SHA='0cd6099cbb8fff033175246765852ad7cbbf765dc6c31c71d51cf1b7da6b7feb'

def derive(build_id,negative=False):
    if type(build_id) is not int or not 0<build_id<1<<64:raise ValueError('explicit nonzero 64bit build ID required')
    data=SOURCE.read_bytes()
    if hashlib.sha256(data).hexdigest()!=SHA:raise ValueError('unreviewed C33 oracle')
    s=data.decode()
    def change(old,new):
        nonlocal s
        if s.count(old)!=1:raise ValueError('oracle shape changed: '+old)
        s=s.replace(old,new)
    change('module ualink_optical_dma_tb;','module ualink_optical_dma_mapped_tb;')
    change(' reg  rst=0;',' reg  rst=1;')
    change("ualink_optical_dma #(.BUILD_ID(64'h1020304050607080)) dut(.*);",'wire rst_n=!rst;\n ualink_optical_dma_routed dut(.*);')
    change("eq('h98,32'h50607080);eq('h9c,32'h10203040);",f"eq('h98,32'h{build_id&0xffffffff:08x});eq('h9c,32'h{build_id>>32:08x});")
    change(' initial begin\n  reset_epoch;',' initial begin\n  #250; // Allow original glbl/GSR before coordinated fixture reset.\n  reset_epoch;')
    change('if(!txmem_arvalid || !dut.tx_busy || !dut.tx_owned || !dut.tx_fault || dut.tx_result)',"rd('hc,data,0);if(!txmem_arvalid || (data&32'h3c)!==32'h34)")
    change('if(!app_tx_valid || !dut.rx_owned || !dut.rx_fault || !dut.rx_busy)',"rd('hc,data,0);if(!app_tx_valid || (data&32'h680)!==32'h680)")
    begin=s.index('  // Explicit test-only counter deposits')
    end=s.index('  $display(',begin)
    s=s[:begin]+s[end:]
    change('PASS OPTICAL_DMA actual_HIFM_register_DMA_writer_fence warmup_60_full_1514_unknown','PASS OPTICAL_MAPPED_FUNCTIONAL real_C39_parent_netlist_HIFM_clients explicit_DDR_model 6116_checked_bytes NOT_SDF')
    old="eq('h2c,3);eq('h6c,2);wr('h20,2,15,0,0);wr('h60,2,15,0,0);"
    change(old,old+'''
  // Three further full frames force real DMA FIFO pointers across wrap.
  for(integer frame=1;frame<=3;frame=frame+1)begin
   expected_source=64'h9fc001fc1+64'(frame*64);
   wr('h10,8129+frame*64,15,0,0);wr('h60,1,15,0,0);wr('h20,1,15,0,0);
   result_wait('h24,32'h1a500);result_wait('h64,32'h1b600);
   for(integer b=0;b<1536;b=b+1)if(memory[4096+b] !== (b<1514?octet(expected_source+64'(b)):8'b0))$fatal(1,"mapped repeat byte/padding mismatch");
   eq('h2c,3+frame);eq('h6c,2+frame);wr('h20,2,15,0,0);wr('h60,2,15,0,0);
  end
''')
    change('    tx_active<=1;tx_ptr<=txmem_araddr;', '''    if((^txmem_araddr)===1'bx || txmem_araddr<64'h9fc000000 ||
       65'(txmem_araddr)+((65'(txmem_arlen)+1)<<6)>65'h9fe000000 ||
       int'(txmem_araddr[11:0])+(int'(txmem_arlen)+1)*64>4096 || txmem_araddr[5:0]!=0)$fatal(1,"mapped full TX address guard");
    tx_active<=1;tx_ptr<=txmem_araddr;''')
    change('    aw_seen<=1;aw_base<=rxmem_awaddr;', '''    if((^rxmem_awaddr)===1'bx || rxmem_awaddr<64'h9fe000000 ||
       65'(rxmem_awaddr)+((65'(rxmem_awlen)+1)<<6)>65'h9fe004000 ||
       int'(rxmem_awaddr[11:0])+(int'(rxmem_awlen)+1)*64>4096 || rxmem_awaddr[5:0]!=0)$fatal(1,"mapped full RX address guard");
    aw_seen<=1;aw_base<=rxmem_awaddr;''')
    change('    fence_pending<=1;fence_address<=rxmem_araddr;', '''    if((^rxmem_araddr)===1'bx || rxmem_araddr!=aw_base+64'((aw_beats-1)*64))$fatal(1,"mapped fence must target actual last AW word");
    fence_pending<=1;fence_address<=rxmem_araddr;''')
    if negative:change("octet(64'h9fc001000+64'(b))","octet(64'h9fc001001+64'(b))")
    if 'dut.' in s or re.search(r'^\s*force\s',s,re.M):raise ValueError('internal implementation dependency remains')
    return s

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('output');p.add_argument('--build-id',required=True,type=lambda s:int(s,16));p.add_argument('--negative',action='store_true');a=p.parse_args()
    text=derive(a.build_id,a.negative);out=Path(a.output);out.parent.mkdir(parents=True,exist_ok=True)
    with out.open('x') as f:f.write(text)
    print(json.dumps(dict(source_tb_sha256=SHA,derived_sha256=hashlib.sha256(out.read_bytes()).hexdigest(),negative=a.negative,scope='PORT_ONLY_FUNCTIONAL_NOT_SDF_NOC_MAC_BOARD_OR_CORE')))
