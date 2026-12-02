#!/usr/bin/env python3
"""Build a native-port testbench; retain only the inherited GTM serial loopback bridge."""
from pathlib import Path
import argparse
import hashlib
import json
import re
from prepare_native_gt_cosim import prepare as prepare_initialization
from prepare_mrmac_phy import replace_once

DECL = '''
    reg app_clk=0;
    always #1667 app_clk=~app_clk;
    wire [383:0] native_tx_data,native_rx_data;
    wire [65:0] native_tx_user,native_rx_user;
    wire native_tx_valid,native_tx_last,native_tx_ready,native_rx_valid,native_rx_last;
    wire native_tx_clk,native_rx_clk,native_tx_resetn,native_rx_resetn,native_core_tx_reset,native_core_rx_reset;
    wire native_bad_fcs,native_rx_aligned,native_rx_status,native_rx_overflow,native_tx_underflow,client_done;
    wire client_arst=!pl_resetn || !native_tx_resetn || !native_rx_resetn || native_core_tx_reset || native_core_rx_reset;
    ualink_native_mrmac_client client(
      .app_clk(app_clk),.mac_tx_clk(native_tx_clk),.mac_rx_clk(native_rx_clk),.stats_clk(pl_clk),
      .arst(client_arst),.trigger(c0_trig_in),.mac_tx_data(native_tx_data),.mac_tx_user(native_tx_user),
      .mac_tx_valid(native_tx_valid),.mac_tx_last(native_tx_last),.mac_tx_ready(native_tx_ready),
      .mac_rx_data(native_rx_data),.mac_rx_user(native_rx_user),.mac_rx_valid(native_rx_valid),.mac_rx_last(native_rx_last),
      .stat_rx_bad_fcs_0(native_bad_fcs),.done(client_done));
    reg [31:0] measured_tx,measured_tx_good,measured_rx,measured_rx_good;
    initial begin
      wait(client_done);
      axi_write(32'h2c,32'h1);
      repeat(100)@(posedge pl_clk);
      axi_read(32'h818,measured_tx);axi_read(32'h820,measured_tx_good);
      axi_read(32'he30,measured_rx);axi_read(32'he38,measured_rx_good);
      if(measured_tx!==52 || measured_rx!==52 || measured_tx_good!==51 || measured_rx_good!==51)
        $fatal(1,"native port MAC counter mismatch");
      if(native_rx_aligned!==1 || native_rx_status!==1)$fatal(1,"real RX status not aligned");
      $display("PASS MRMAC_PHY_PORTS tx=%0d tx_good=%0d rx=%0d rx_good=%0d checked_bytes=%0d crc_errors=%0d",
        measured_tx,measured_tx_good,measured_rx,measured_rx_good,client.bytes_checked,client.crc_errors);
      $finish;
    end
`ifdef SIM_SPEED_UP
    initial begin #(64'd200000000);$fatal(1,"native port fast timeout");end
`else
    initial begin #(64'd3000000000);$fatal(1,"native port full timeout");end
`endif
'''
CONNECTIONS = '''ualink_mrmac_phy EXDES(
 .port_tx_data(native_tx_data),.port_tx_user(native_tx_user),.port_tx_valid(native_tx_valid),.port_tx_last(native_tx_last),.port_tx_ready(native_tx_ready),
 .port_rx_data(native_rx_data),.port_rx_user(native_rx_user),.port_rx_valid(native_rx_valid),.port_rx_last(native_rx_last),
 .port_tx_clk(native_tx_clk),.port_rx_clk(native_rx_clk),.port_tx_resetn(native_tx_resetn),.port_rx_resetn(native_rx_resetn),
 .port_core_tx_reset(native_core_tx_reset),.port_core_rx_reset(native_core_rx_reset),
 .port_bad_fcs(native_bad_fcs),.port_rx_aligned(native_rx_aligned),.port_rx_status(native_rx_status),
 .port_rx_overflow(native_rx_overflow),.port_tx_underflow(native_tx_underflow),
'''

def prepare(original):
    if not re.search(r"axi_write\s*\(ADDR_MODE_REG_0,\s*32'h40000[Aa]24\s*\)",original):
        raise ValueError('expected generated Narrow MODE write 0x40000A24')
    text=prepare_initialization(original)
    text=replace_once(text,r"if\(axi_read_data!==32'h40000a64\)\$fatal\(1,\"native MODE readback\"\);",
        "if(axi_read_data!==32'h40000a24)$fatal(1,\"native Narrow MODE readback got=%h\",axi_read_data);")
    marker='$display("NATIVE configured");'
    if text.count(marker)!=1:raise ValueError('expected one configuration readback marker')
    text=text.replace(marker, '''
        axi_read(ADDR_FEC_CONFIGURATION_REG1_0,axi_read_data);
        if(axi_read_data!==32'h0)$fatal(1,"native FEC disable readback got=%h",axi_read_data);
        $display("NATIVE Narrow MODE=40000a24 FEC=00000000 verified");
        '''+marker)
    text=replace_once(text,r'module\s+mrmac_100g_gtm_exdes_tb\s*(?:\(\s*\))?\s*;', 'module ualink_mrmac_phy_tb;\n'+DECL)
    text=replace_once(text,r'mrmac_100g_gtm_exdes\s+EXDES\s*\(', CONNECTIONS)
    text=text.replace('wait(ualink_native_mrmac_gt_tb.client_done);', 'wait(client_done);')
    if 'ualink_native_mrmac_gt_tb' in text:
        raise ValueError('old client hook remains')
    # AMD GTM uses an integer-valued serial model bridge. Preserve exactly
    # that inherited loopback; reject force on MAC data, ready or status.
    path='EXDES.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.'
    allowed=set()
    for lane in range(4):
        for pin in ('p','n'):
            bridge=f'gt_loopback_{pin}_{lane}'
            allowed.add(f'force{bridge}={path}CH{lane}_GTMTX{pin.upper()}_integer;')
            allowed.add(f'force{path}CH{lane}_GTMRX{pin.upper()}_integer={bridge};')
    for line in text.splitlines():
        if re.match(r'\s*force\b',line) and re.sub(r'\s+','',line) not in allowed:
            raise ValueError('unexpected force outside AMD serial model bridge')
    return text

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('vendor_tb');p.add_argument('new_tb');a=p.parse_args()
    target=Path(a.new_tb)
    if target.exists():raise ValueError('fresh testbench required')
    original=Path(a.vendor_tb).read_bytes();updated=prepare(original.decode()).encode();target.write_bytes(updated)
    target.with_suffix('.json').write_text(json.dumps({'source_sha256':hashlib.sha256(original).hexdigest(),'output_sha256':hashlib.sha256(updated).hexdigest(),'scope':'native MAC/GTM direct-port cosim; not board or standard UALink'},indent=2)+'\n')
