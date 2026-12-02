#!/usr/bin/env python3
"""Patch only a freshly generated AMD testbench copy for C16 integration."""
import argparse
import hashlib
import json
from pathlib import Path
import re


def prepare(text):
    pattern=r'`ifdef SIM_SPEED_UP\s+repeat \(30000\) @\(posedge pl_clk\);\s+`else\s+repeat \(200000\) @\(posedge pl_clk\);\s+`endif'
    text,count=re.subn(pattern,"wait(EXDES.i_mrmac_100g_gtm_DUT.stat_rx_aligned_0===1'b1 && EXDES.stat_rx_status_0===1'b1);\n        $display(\"NATIVE PCS aligned\");",text)
    if count!=1:raise ValueError('expected exactly one AMD alignment wait block')
    tx_config="axi_write(ADDR_CONFIG_TX_REG1_0, 32'h00000C03);"
    if text.count(tx_config)!=1:raise ValueError('expected exactly one AMD TX config write')
    text=text.replace(tx_config,"axi_write(ADDR_CONFIG_TX_REG1_0, 32'h00400C03);")
    marker="axi_write(ADDR_TICK_REG_0, 32'h00000001);"
    if text.count(marker)!=2:raise ValueError('expected AMD initialization and final statistic ticks')
    readback='''
        axi_read(ADDR_MODE_REG_0,axi_read_data);
        if(axi_read_data!==32'h40000a64)$fatal(1,"native MODE readback");
        axi_read(ADDR_CONFIG_RX_REG1_0,axi_read_data);
        if(axi_read_data!==32'h33)$fatal(1,"native RX config readback");
        axi_read(ADDR_CONFIG_TX_REG1_0,axi_read_data);
        if(axi_read_data!==32'h400c03)$fatal(1,"native TX config readback");
        $display("NATIVE configured");
'''
    text=text.replace(marker,marker+readback,1)
    text,count=re.subn(r'repeat \(500\) @\(posedge pl_clk\);',
        'wait(ualink_native_mrmac_gt_tb.client_done);\n        wait(1\'b0); // C16 top owns final real-MAC statistics and finish',text)
    if count!=1:raise ValueError('expected exactly one AMD post-trigger wait')
    return text


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('generated_tb');p.add_argument('manifest');a=p.parse_args()
    path=Path(a.generated_tb);original=path.read_bytes();updated=prepare(original.decode()).encode();path.write_bytes(updated)
    Path(a.manifest).write_text(json.dumps({'generated_tb':str(path),'before_sha256':hashlib.sha256(original).hexdigest(),
        'after_sha256':hashlib.sha256(updated).hexdigest(),'changes':['poll real RX alignment/status instead of fixed wait',
        'read back selected MAC config','defer finish/statistics to independent C12 client top']},indent=2)+'\n')


if __name__=='__main__':main()
