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

CONST_FUNCTION = """
 // Only compiler-pruned Z pins with frozen RTL constants/alignment invariants.
 // X and every unmasked dynamic bit remain unchanged.
 function automatic [63:0] mapped_constant(input [63:0] raw,input [63:0] expected,input [63:0] mask);
  begin
   mapped_constant=raw;
   for(integer bit_index=0;bit_index<64;bit_index=bit_index+1)
    if(mask[bit_index] && raw[bit_index]===1'bz)mapped_constant[bit_index]=expected[bit_index];
  end
 endfunction
"""

def derive(build_id,negative=False,hifm_root=None):
    if type(build_id) is not int or not 0<build_id<1<<64:raise ValueError('explicit nonzero 64bit build ID required')
    hifm=Path(hifm_root) if hifm_root else ROOT.parent/'HIFM/DATA/hifm-system-main'
    refs={
        ROOT/'rtl/platform/ualink_hifm_prefetch.sv':'d471599c99d8d118a448b49be5043c02d82ea2cab18608c6e7dd50b77ca4e974',
        ROOT/'rtl/platform/ualink_optical_ddr_rx.sv':'585e1dabe9509a73214fd553f6bf670d0cb65257bdb5835bd31c67e93b309d4e',
        hifm/'firmware/acu-fpga/src/rtl/vendor/verilog-axi/axi_dma_rd.v':'8e3aa3b58d8a9d92bb1ce701064ed0faa1871fe31ac035221b152b1875098958',
        hifm/'firmware/acu-fpga/src/rtl/fc4/fc4_fcp_writer.sv':'e7b0f1030f82cd1ee6e95087adadfeaa1f5c335430428f6b2ed94a15cb4e51df'}
    for path,digest in refs.items():
        if hashlib.sha256(path.read_bytes()).hexdigest()!=digest:raise ValueError('constant source changed: '+str(path))
    data=SOURCE.read_bytes()
    if hashlib.sha256(data).hexdigest()!=SHA:raise ValueError('unreviewed C33 oracle')
    s=data.decode()
    def change(old,new):
        nonlocal s
        if s.count(old)!=1:raise ValueError('oracle shape changed: '+old)
        s=s.replace(old,new)
    change('module ualink_optical_dma_tb;','module ualink_optical_dma_mapped_tb;')
    change(' reg  rst=0;',' reg  rst=1;')
    fields={
        'txmem_araddr':(64,0,0x3f),'txmem_arid':(4,0,15),'txmem_arsize':(3,6,7),
        'txmem_arburst':(2,1,3),'txmem_arlock':(1,0,1),'txmem_arcache':(4,3,15),'txmem_arprot':(3,2,7),
        'rxmem_awaddr':(64,0,0x3f),'rxmem_awlen':(8,0,0xf8),'rxmem_awid':(4,0,15),
        'rxmem_awsize':(3,6,7),'rxmem_awburst':(2,1,3),'rxmem_awlock':(1,0,1),
        'rxmem_awcache':(4,3,15),'rxmem_awprot':(3,0,7),'rxmem_wstrb':(64,(1<<64)-1,(1<<64)-1),
        'rxmem_araddr':(64,0,0x3f),'rxmem_arlen':(8,0,255),'rxmem_arid':(4,0,15),
        'rxmem_arsize':(3,6,7),'rxmem_arburst':(2,1,3),'rxmem_arlock':(1,0,1),
        'rxmem_arcache':(4,3,15),'rxmem_arprot':(3,0,7)}
    adapter="wire rst_n=!rst;\n"+CONST_FUNCTION
    connections=[]
    for name,(width,value,mask) in fields.items():
        adapter+=f" wire [{width-1}:0] raw_{name};\n"
        adapter+=f" assign {name}=mapped_constant(raw_{name},64'h{value:016x},64'h{mask:016x});\n"
        connections.append(f'.{name}(raw_{name})')
    adapter+=' ualink_optical_dma_routed dut('+','.join(connections)+',.*);'
    change("ualink_optical_dma #(.BUILD_ID(64'h1020304050607080)) dut(.*);",adapter)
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
       int'(txmem_araddr[11:0])+(int'(txmem_arlen)+1)*64>4096 || txmem_araddr[5:0]!=0)$fatal(1,"mapped full TX address guard addr=%h len=%h id=%h size=%h",txmem_araddr,txmem_arlen,txmem_arid,txmem_arsize);
    tx_active<=1;tx_ptr<=txmem_araddr;''')
    change('    aw_seen<=1;aw_base<=rxmem_awaddr;', '''    if((^rxmem_awaddr)===1'bx || rxmem_awaddr<64'h9fe000000 ||
       65'(rxmem_awaddr)+((65'(rxmem_awlen)+1)<<6)>65'h9fe004000 ||
       int'(rxmem_awaddr[11:0])+(int'(rxmem_awlen)+1)*64>4096 || rxmem_awaddr[5:0]!=0)$fatal(1,"mapped full RX address guard");
    aw_seen<=1;aw_base<=rxmem_awaddr;''')
    change('    fence_pending<=1;fence_address<=rxmem_araddr;', '''    if((^rxmem_araddr)===1'bx || rxmem_araddr!=aw_base+64'((aw_beats-1)*64))$fatal(1,"mapped fence must target actual last AW word");
    fence_pending<=1;fence_address<=rxmem_araddr;''')
    s=s.replace("txmem_arid!=0 || txmem_arsize!=6 || txmem_arburst!=1","txmem_arid!==0 || txmem_arsize!==6 || txmem_arburst!==1")
    s=s.replace("rxmem_awid!=0 || rxmem_awsize!=6","rxmem_awid!==0 || rxmem_awsize!==6")
    s=s.replace("rxmem_arid!=0 || rxmem_arlen!=0","rxmem_arid!==0 || rxmem_arlen!==0")
    s=s.replace('   if(txmem_arvalid && txmem_arready)begin', '   if(txmem_arvalid && txmem_arready)begin\n    if($isunknown({txmem_arid,txmem_araddr,txmem_arlen,txmem_arsize,txmem_arburst,txmem_arcache,txmem_arprot,txmem_arlock}))$fatal(1,"undefined TX command");')
    s=s.replace('   if(rxmem_awvalid && rxmem_awready)begin', '   if(rxmem_awvalid && rxmem_awready)begin\n    if($isunknown({rxmem_awid,rxmem_awaddr,rxmem_awlen,rxmem_awsize,rxmem_awburst,rxmem_awcache,rxmem_awprot,rxmem_awlock}))$fatal(1,"undefined RX write command");')
    s=s.replace('   if(rxmem_arvalid && rxmem_arready)begin', '   if(rxmem_arvalid && rxmem_arready)begin\n    if($isunknown({rxmem_arid,rxmem_araddr,rxmem_arlen,rxmem_arsize,rxmem_arburst,rxmem_arcache,rxmem_arprot,rxmem_arlock}))$fatal(1,"undefined RX read command");')
    s=s.replace('   if(app_tx_valid && app_tx_ready)begin', '   if(app_tx_valid && app_tx_ready)begin\n    if($isunknown({app_tx_last,app_tx_keep}))$fatal(1,"undefined APP command");')
    if negative:change("octet(64'h9fc001000+64'(b))","octet(64'h9fc001001+64'(b))")
    if 'dut.' in s or re.search(r'^\s*force\s',s,re.M):raise ValueError('internal implementation dependency remains')
    return s

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('output');p.add_argument('--build-id',required=True,type=lambda s:int(s,16));p.add_argument('--negative',action='store_true');p.add_argument('--hifm-root',required=True);a=p.parse_args()
    text=derive(a.build_id,a.negative,a.hifm_root);out=Path(a.output);out.parent.mkdir(parents=True,exist_ok=True)
    with out.open('x') as f:f.write(text)
    print(json.dumps(dict(source_tb_sha256=SHA,derived_sha256=hashlib.sha256(out.read_bytes()).hexdigest(),negative=a.negative,scope='PORT_ONLY_FUNCTIONAL_NOT_SDF_NOC_MAC_BOARD_OR_CORE')))
