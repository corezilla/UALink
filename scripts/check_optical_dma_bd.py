#!/usr/bin/env python3
"""Audit saved Vivado BD target mappings, not guessed names of assigned segments."""
import argparse
import json
from pathlib import Path


def audit(path):
    design = json.loads(Path(path).read_text())['design']
    if design['design_info']['name'] != 'ualink_hifm_optical':
        raise ValueError('BD name must not collide with the diagnostic RTL module')
    expected = {
        '/c2/DDR_MC_PORTS/DDR_LOW1': (0, 8 << 30),
        '/c3/DDR_MC_PORTS/DDR_CH1': (8 << 30, 8 << 30),
        '/control/csr/reg0': (0x20100004000, 4096),
        '/optical_dma/csr/reg0': (0x20100006000, 4096),
        '/optical/uopt/reg0': (0x20100005000, 4096),
        '/optical/mac/reg0': (0x20100010000, 65536),
        '/optical/gt/reg0': (0x20100040000, 262144),
    }

    def size(value):
        return int(value[:-1]) * {'K': 1 << 10, 'M': 1 << 20, 'G': 1 << 30}[value[-1]] if value[-1] in 'KMG' else int(value, 0)

    for channel in (0, 1):
        segments = design['addressing']['/cips']['address_spaces'][f'CPM_PCIE_NOC_{channel}']['segments']
        actual = {seg['address_block']: (int(seg['offset'], 0), size(seg['range'])) for seg in segments.values()}
        if len(segments) != len(expected) or actual != expected:
            raise ValueError(f'actual CPM{channel} slave mapping differs: {actual}')
    interface_nets = [set(net['interface_ports']) for net in design['interface_nets'].values()]
    pairs = [('cpm_noc/M00_AXI', 'host_access/S00_AXI'), ('host_access/M00_AXI', 'control/csr'),
             ('host_access/M01_AXI', 'optical/uopt'), ('host_access/M02_AXI', 'optical/mac'),
             ('host_access/M03_AXI', 'optical/gt'), ('control/mem', 'c2/S00_AXI'),
             ('host_access/M04_AXI', 'optical_dma/csr'), ('optical_dma/txmem', 'c2/S01_AXI'),
             ('optical_dma/rxmem', 'c2/S02_AXI'), ('optical/app_tx', 'optical_dma/app_tx'),
             ('optical/app_rx', 'optical_dma/app_rx'), ('fiber100_refclk', 'optical/fiber100_refclk')]
    for pair in pairs:
        if sum(set(pair) <= net for net in interface_nets) != 1:
            raise ValueError(f'actual interface connection missing: {pair}')
    optical = design['components']['optical']
    if optical['reference_info']['ref_name'] != 'ualink_optical_platform_bd':
        raise ValueError('unexpected optical module')
    for name, width in [('uopt', 12), ('mac', 16), ('gt', 18)]:
        params = optical['interface_ports'][name]['parameters']
        if params['PROTOCOL']['value'] != 'AXI4LITE' or int(params['ADDR_WIDTH']['value']) != width or int(params['DATA_WIDTH']['value']) != 32:
            raise ValueError(f'actual native-control interface shape differs: {name}')
    dma = design['components']['optical_dma']
    if dma['reference_info']['ref_name'] != 'ualink_optical_dma_bd':
        raise ValueError('unexpected DMA module')
    for name, mode in [('txmem', 'READ_ONLY'), ('rxmem', 'READ_WRITE')]:
        p = dma['interface_ports'][name]['parameters']
        for key, expected in [('PROTOCOL','AXI4'), ('READ_WRITE_MODE',mode), ('DATA_WIDTH','512'), ('ADDR_WIDTH','64'), ('ID_WIDTH','4'), ('MAX_BURST_LENGTH','8')]:
            if str(p[key]['value']) != expected:
                raise ValueError(f'actual DMA interface mismatch {name} {key}')
        spaces = design['addressing'].get('/optical_dma', {}).get('address_spaces', {})
        if name not in spaces or 'segments' not in spaces[name]:
            raise ValueError(f'actual DDR mapping missing {name}')
        segments = spaces[name]['segments']
        actual = {seg['address_block']: (int(seg['offset'],0),size(seg['range'])) for seg in segments.values()}
        if actual != {'/c2/DDR_MC_PORTS/DDR_LOW1': (0x800000000,8<<30)} or len(segments)!=1:
            raise ValueError(f'actual DDR mapping differs {name}')
    nets = [set(n['ports']) for n in design['nets'].values()]
    for pins in [('optical/app_ready','optical_dma/optical_ready'), ('optical/app_fault','optical_dma/optical_fault'),
                 ('pl_clocks/clk_out2','optical_dma/clk','optical/clk','control/clk','c2/aclk1')]:
        if sum(set(pins)<=net for net in nets)!=1:
            raise ValueError(f'actual scalar/clock connection differs {pins}')
    if any(n in design['components'] for n in ('optical_zero1','optical_zero384','optical_zero48')):
        raise ValueError('quiescent APP constants remain')
    for part in ('HI', 'LO'):

        key = f'BUILD_ID_{part}'
        if any(optical['parameters'][key]['value'] != design['components'][n]['parameters'][key]['value'] for n in ('control','optical_dma')):
            raise ValueError('different diagnostic image fingerprints')
    return 'SAVED_BD_DMA_MAPPING=PASS both_CPM_spaces seven_targets three_real_NoC_sources_active_APP_connections'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('saved_bd')
    args = parser.parse_args()
    print(audit(args.saved_bd))
