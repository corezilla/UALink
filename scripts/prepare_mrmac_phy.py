#!/usr/bin/env python3
"""Expose the real generated MRMAC/GTM user port; preserve the vendor original."""
import argparse
import hashlib
import json
from pathlib import Path
import re

PORTS = '''
    input wire [383:0] port_tx_data,
    input wire [65:0] port_tx_user,
    input wire port_tx_valid,port_tx_last,
    output wire port_tx_ready,
    output wire [383:0] port_rx_data,
    output wire [65:0] port_rx_user,
    output wire port_rx_valid,port_rx_last,
    output wire port_tx_clk,port_rx_clk,port_tx_resetn,port_rx_resetn,
    output wire port_core_tx_reset,port_core_rx_reset,
    output wire port_bad_fcs,port_rx_aligned,port_rx_status,port_rx_overflow,port_tx_underflow,
'''

def replace_once(text, pattern, replacement):
    text, count = re.subn(pattern, lambda _: replacement, text, flags=re.S)
    if count != 1:
        raise ValueError('generated source shape mismatch: '+pattern)
    return text

def prepare(text):
    if 'module mrmac_100g_gtm_exdes' not in text or 'module ualink_mrmac_phy' in text:
        raise ValueError('expected original generated exdes')
    for ip in ('mrmac_100g_gtm i_mrmac_100g_gtm_DUT', 'mrmac_100g_gtm_gtwiz_versal'):
        if not re.search(r'\s+'.join(map(re.escape,ip.split())), text):
            raise ValueError('missing native IP '+ip)
    text = replace_once(text, r'module\s+mrmac_100g_gtm_exdes\s*\(', 'module ualink_mrmac_phy(\n'+PORTS)
    # Do not inherit a blanket downgrade attribute into the new wrapper.
    text = re.sub(r'\(\*\s*DowngradeIPIdentifiedWarnings\s*=\s*"yes"\s*\*\)', '', text)
    for suffix in ('all_0','25_10g_1','50g_2','25_10g_3'):
        pattern = r'mrmac_100g_gtm_prbs_gen_crc_check_async_\w+\s+i_mrmac_100g_gtm_pkt_gen_mon_'+suffix+r'\s*\(.*?\n\s*\);'
        text = replace_once(text, pattern, '// Removed example traffic generator '+suffix)
    for name in ('stat_rx_bad_fcs_0','stat_rx_aligned_0','stat_rx_axis_fifo_overflow_0','stat_tx_axis_unf_0'):
        if re.search(r'\.'+name+r'\s*\(',text):
            raise ValueError('unexpected pre-existing status port '+name)
        text = replace_once(text, r'mrmac_100g_gtm\s+i_mrmac_100g_gtm_DUT\s*\(',
            'mrmac_100g_gtm i_mrmac_100g_gtm_DUT(\n .'+name+'('+name+'),')
    text = replace_once(text, r'mrmac_100g_gtm_axis_stream_mux\s+i_mrmac_100g_gtm_axis_stream_mux\s*\(.*?\n\s*\);', '''
  // Single fixed 100G Independent-384b port, wired to the actual native MAC.
  assign axis_buffer_tx_tdata={128'd0,port_tx_data};
  assign axis_buffer_tx_tkeep={22'd0,port_tx_user};
  assign axis_buffer_tx_tvalid={3'd0,port_tx_valid};
  assign axis_buffer_tx_tlast={3'd0,port_tx_last};
  assign axis_buffer_tx_tready={3'd0,tx_axis_tready_0};
  assign port_tx_ready=tx_axis_tready_0;
  assign port_tx_clk=tx_axi_clk[0];
  assign port_rx_clk=rx_axi_clk[0];
  assign port_tx_resetn=tx_client0_axi_rstn;
  assign port_rx_resetn=rx_client0_axi_rstn;
  assign port_core_tx_reset=|tx_core_reset;
  assign port_core_rx_reset=|rx_core_reset;
  assign port_rx_data={rx_axis_tdata5,rx_axis_tdata4,rx_axis_tdata3,rx_axis_tdata2,rx_axis_tdata1,rx_axis_tdata0};
  assign port_rx_user={rx_axis_tkeep_user5,rx_axis_tkeep_user4,rx_axis_tkeep_user3,rx_axis_tkeep_user2,rx_axis_tkeep_user1,rx_axis_tkeep_user0};
  assign port_rx_valid=rx_axis_tvalid_0;
  assign port_rx_last=rx_axis_tlast_0;
  assign port_bad_fcs=stat_rx_bad_fcs_0;
  assign port_rx_aligned=stat_rx_aligned_0;
  assign port_rx_status=stat_rx_status_0;
  assign port_rx_overflow=stat_rx_axis_fifo_overflow_0;
  assign port_tx_underflow=stat_tx_axis_unf_0;
''')
    if re.search(r'\bforce\b|\bmrmac_100g_gtm_cips_wrapper\b|\bmrmac_100g_gtm_prbs_gen_crc_check_async_\w+\s+i_',text):
        raise ValueError('unexpected test/extra CIPS driver in native wrapper')
    return text

def write(source, out):
    source, out = Path(source), Path(out)
    if out.exists():
        raise ValueError('fresh output required')
    original = source.read_bytes()
    updated = prepare(original.decode()).encode()
    out.mkdir(parents=True)
    target = out/'ualink_mrmac_phy.sv'; target.write_bytes(updated)
    manifest = {'source':str(source.resolve()),'source_sha256':hashlib.sha256(original).hexdigest(),
        'output_sha256':hashlib.sha256(updated).hexdigest(),'scope':'real MAC/GTM user boundary; no CIPS, traffic source, UALink codec or board pin signoff',
        'changes':['four vendor traffic sources removed','example stream mux replaced with explicit native 384b port','native clocks/resets/status exported','blanket warning downgrade removed']}
    (out/'phy_source_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    return target

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source');p.add_argument('fresh_output');a=p.parse_args()
    print(write(a.source,a.fresh_output))
