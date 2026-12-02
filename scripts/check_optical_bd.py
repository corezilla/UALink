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
             ('fiber100_refclk', 'optical/fiber100_refclk')]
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
    for part in ('HI', 'LO'):
        key = f'BUILD_ID_{part}'
        if optical['parameters'][key]['value'] != design['components']['control']['parameters'][key]['value']:
            raise ValueError('different diagnostic image fingerprints')
    return 'SAVED_BD_SLAVE_TARGET_MAPPING=PASS both_CPM_spaces six_explicit_targets seven_interface_connections'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('saved_bd')
    args = parser.parse_args()
    print(audit(args.saved_bd))
