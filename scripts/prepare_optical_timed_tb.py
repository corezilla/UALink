#!/usr/bin/env python3
"""C43 phase-separated external BFMs; oracle remains the frozen C40 fixture."""
import argparse
import hashlib
import json
from pathlib import Path
import re
from prepare_optical_mapped_tb import derive as mapped

ROOT = Path(__file__).resolve().parents[1]
MAPPED_SHA = '0ebe6dbb93b0cfc618c37a08cc701dfb5b3cd2ecc641276e493be01e89c8458a'


def derive(build_id, negative=False, hifm_root=None):
    if hashlib.sha256((ROOT/'scripts/prepare_optical_mapped_tb.py').read_bytes()).hexdigest() != MAPPED_SHA:
        raise ValueError('unreviewed C40 oracle derivation')
    s = mapped(build_id, negative, hifm_root)

    def change(old, new):
        nonlocal s
        if s.count(old) != 1:
            raise ValueError('fixture shape changed: '+old)
        s = s.replace(old, new)

    change('module ualink_optical_dma_mapped_tb;', 'module ualink_optical_dma_timed_tb;')
    change('PASS OPTICAL_MAPPED_FUNCTIONAL real_C39_parent_netlist_HIFM_clients explicit_DDR_model 6116_checked_bytes NOT_SDF',
           'PASS OPTICAL_PHASED actual_routed_parent_netlist explicit_DDR_APP_models 6116_checked_bytes 92_padding_bytes')
    for name in ('app_tx_ready', 'app_rx_valid', 'app_rx_data', 'app_rx_keep', 'app_rx_last',
                 'txmem_arready', 'rxmem_awready', 'rxmem_wready', 'rxmem_arready'):
        s, n = re.subn(r' wire (\[[^\n]+?\] )? '+name+r';',
                       lambda m: ' reg '+(m[1] or '')+' '+name+'=0;', s)
        # Vector declarations have one space after the width, not two.
        if not n:
            s, n = re.subn(r' wire (\[[^\n]+?\]) '+name+r';',
                           lambda m: ' reg '+m[1]+' '+name+'=0;', s)
        if n != 1:
            raise ValueError('port declaration not unique: '+name)
    change(' assign app_tx_ready=allow_app && cycles%7!=3 && (dropping || app_rx_ready);\n'
           ' assign app_rx_valid=app_tx_valid && !dropping && allow_app && cycles%7!=3;\n'
           ' assign app_rx_data=app_tx_data;assign app_rx_keep=app_tx_keep;assign app_rx_last=app_tx_last;',
           ''' // Explicit external APP model, not the actual C27/native MAC path.
 reg [432:0] app_model[0:63];
 integer app_count=0,app_wr=0,app_rd=0;
 wire app_push=app_tx_valid && app_tx_ready && !warmup;
 wire app_pop=app_rx_valid && app_rx_ready;
 always @(posedge clk)begin
  if(rst)begin app_count<=0;app_wr<=0;app_rd<=0;end
  else begin
   if(app_push)begin
    if(app_count>=64)$fatal(1,"APP model overflow");
    app_model[app_wr]<={app_tx_last,app_tx_keep,app_tx_data};app_wr<=(app_wr+1)%64;
   end
   if(app_pop)begin
    if(app_count<=0)$fatal(1,"APP model underflow");
    app_rd<=(app_rd+1)%64;
   end
   case({app_push,app_pop})
    2'b10:app_count<=app_count+1;
    2'b01:app_count<=app_count-1;
    default:app_count<=app_count;
   endcase
  end
 end''')
    for line in ('assign txmem_arready=allow_tx_ar && !tx_active && cycles%5!=1;',
                 'assign rxmem_awready=allow_aw && !aw_seen && cycles%5!=2;',
                 'assign rxmem_wready=allow_w && !w_done && cycles%7!=3;',
                 'assign rxmem_arready=allow_fence && !fence_pending;'):
        change(' '+line, '')
    # Only LHS of posedge BFM response state updates changes. Handshake reads
    # always use the actual driven port; no speculative/duplicated acceptance.
    widths = {'txmem_rvalid':1, 'txmem_rlast':1, 'txmem_rdata':512,
              'rxmem_bvalid':1, 'rxmem_rvalid':1, 'rxmem_rlast':1, 'rxmem_rdata':512}
    declarations = ''
    for name, width in widths.items():
        declarations += f' reg [{width-1}:0] phase_{name}=0;\n'
        s, n = re.subn(r'\b'+name+r'(\[[^;]+?\])?<=',
                       lambda m: 'phase_'+name+(m[1] or '')+'<=', s)
        if not n:
            raise ValueError('response state not found: '+name)
    change('module ualink_optical_dma_timed_tb;', 'module ualink_optical_dma_timed_tb;\n'+declarations)
    phase = '''
 // The virtual clk denotes the actual APP BUFG output. Per-sink routed clock
 // insertion is supplied by SDF, not a made-up global clock offset.
 always @(negedge clk)begin
  txmem_arready<=!rst && allow_tx_ar && !tx_active && cycles%5!=1;
  rxmem_awready<=!rst && allow_aw && !aw_seen && cycles%5!=2;
  rxmem_wready<=!rst && allow_w && !w_done && cycles%7!=3;
  rxmem_arready<=!rst && allow_fence && !fence_pending;
  app_tx_ready<=!rst && allow_app && cycles%7!=3 && (warmup || app_count<64);
  app_rx_valid<=!rst && app_count>0;
  if(app_count>0){app_rx_last,app_rx_keep,app_rx_data}<=app_model[app_rd];
'''
    for name in widths:
        phase += f'  {name}<=phase_{name};\n'
    phase += ' end\n'
    change(' task automatic tick(input integer n);', phase+' task automatic tick(input integer n);')
    change('  optical_ready=0;wr(', '  @(negedge clk);optical_ready=0;wr(')
    change('eq(\'h68,0);optical_ready=1;wr(', 'eq(\'h68,0);@(negedge clk);optical_ready=1;wr(')
    return s


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('output'); p.add_argument('--build-id', required=True, type=lambda v:int(v,16))
    p.add_argument('--hifm-root', required=True); p.add_argument('--negative', action='store_true')
    a = p.parse_args()
    s = derive(a.build_id, a.negative, a.hifm_root)
    with Path(a.output).open('x') as f:
        f.write(s)
    print(json.dumps({'fixture_sha256':hashlib.sha256(s.encode()).hexdigest(),
                      'oracle_helper_sha256':MAPPED_SHA, 'negative':a.negative,
                      'scope':'PORT_ONLY_PHASED_BFM_NOT_NOC_NATIVE_MAC_OR_BOARD'}))
