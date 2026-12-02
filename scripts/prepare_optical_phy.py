#!/usr/bin/env python3
"""C30 derivative: expose actual Clock Wizard lock without altering C26 generator."""
import argparse
import hashlib
import json
from pathlib import Path
from prepare_mrmac_phy import prepare, replace_once


def write(source, out):
    source, out = Path(source), Path(out)
    if out.exists():
        raise ValueError('fresh output required')
    original = source.read_bytes()
    if hashlib.sha256(original).hexdigest() != 'caaf53944ee64863e9825134ddafffb160b9941ed38dce4c627eab260685b606':
        raise ValueError('unreviewed native exdes donor')
    base = prepare(original.decode())
    text = replace_once(base, r'module ualink_mrmac_phy\(', 'module ualink_mrmac_phy(\n output wire port_axis_locked,')
    text = replace_once(text, r'mrmac_100g_gtm_axis_clk_wiz_0\s+i_mrmac_100g_gtm_axis_clk_wiz_0\s*\(',
                        'mrmac_100g_gtm_axis_clk_wiz_0 i_mrmac_100g_gtm_axis_clk_wiz_0(\n .locked(port_axis_locked),')
    out.mkdir(parents=True)
    target = out / 'ualink_mrmac_phy.sv'
    target.write_text(text)
    (out / 'phy_source_manifest.json').write_text(json.dumps({
        'source_sha256': hashlib.sha256(original).hexdigest(),
        'C26_base_sha256': hashlib.sha256(base.encode()).hexdigest(),
        'output_sha256': hashlib.sha256(text.encode()).hexdigest(),
        'change': 'actual axis Clock Wizard locked exported; C30 imported XCI USE_LOCKED=true required',
        'scope': 'real native ports plus clock lock, no extra CIPS or traffic/standard codec'
    }, indent=2) + '\n')
    return target


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('vendor_source')
    parser.add_argument('fresh_output')
    args = parser.parse_args()
    print(write(args.vendor_source, args.fresh_output))
