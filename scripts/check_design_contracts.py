#!/usr/bin/env python3
"""Portable static/spec-example checks. Does not execute an RTL or host DUT."""
import hashlib
import json
import plistlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(name):
    return json.loads((ROOT / name).read_text())


def check():
    abi = read('sw/abi/shell_abi_v0_4.json')
    old = read('sw/abi/shell_abi_v0_3.json')
    assert abi['abi_version'] == int(abi['abi_version_hex'], 16) == 0x10004
    # New semantics must not accidentally move any previously reviewed fields.
    for key in ('registers', 'descriptor', 'result', 'regions', 'reserved_regions', 'core_view'):
        if key == 'registers':
            by_name = {x['name']: x for x in abi[key]}
            assert len(by_name) == len(abi[key])
            for entry in old[key]:
                assert by_name[entry['name']] == entry
        else:
            assert abi[key] == old[key]
    spans = [(v['offset'], v['offset'] + v['bits'] // 8) for v in abi['registers']]
    for key in ('descriptor', 'result'):
        v = abi[key]
        covered = [b for f in v['fields'] for b in range(f['offset'], f['offset'] + f['bytes'])]
        assert sorted(covered) == list(range(v['bytes']))
        spans.append((v['offset'], v['offset'] + v['bytes']))
    for v in abi['regions'] + abi['reserved_regions']:
        spans.append((v['offset'], v['offset'] + v['bytes']))
    v = abi['core_view']
    spans.append((v['base'], v['base'] + v['bytes']))
    spans.sort()
    assert all(a[1] <= b[0] for a, b in zip(spans, spans[1:]))
    assert max(e for _, e in spans) <= abi['minimum_management_bytes']
    assert list(abi['result_error_codes'].values()) == list(range(9))
    assert sorted(abi['descriptor_flag_bits'].values()) == list(range(3))
    assert sorted(abi['result_flag_bits'].values()) == list(range(5))
    catalog = read('docs/interfaces/UALINK_INTERFACE_CATALOG.json')
    assert catalog['interfaces']['IF-JOB-ABI']['authority'] == 'sw/abi/shell_abi_v0_4.json'
    assert 'response_order' in catalog['application_contract']
    assert 'malformed_stream' in catalog['application_contract']

    matrix = read('docs/operations/coding_start_matrix.json')
    assert len({u['id'] for u in matrix['units']}) == len(matrix['units'])
    ready = [u for u in matrix['units'] if u['coding'] == 'STARTABLE']
    blocked = [u for u in matrix['units'] if u['coding'] == 'BLOCKED']
    assert {u['id'] for u in ready} == {'C01', 'C02', 'C03', 'C04', 'C05', 'C06', 'C11', 'C12', 'C20', 'C21', 'C22', 'C25', 'C26', 'C27', 'C28', 'C29', 'C30', 'C31', 'C32', 'C33', 'C34', 'C35', 'C36'}
    assert {u['id'] for u in blocked} == {f'B{i:02d}' for i in range(1, 8)}
    assert all(u['scope'] == 'engineering_leaf_only' for u in ready)
    assert all(u.get('dependencies') for u in blocked)
    assert all(u['runtime_acceptance'] == 'NOT_RUN' for u in blocked)
    for u in ready:
        allowed = ('NOT_RUN', 'REAL_NATIVE_IP_FAST_SIM_PASS') if u['id'] in ('C26', 'C30', 'C35') else ('NOT_RUN', 'REAL_XPM_SIM_PASS') if u['id'] in ('C11', 'C12', 'C27', 'C28', 'C29', 'C34') else ('NOT_RUN', 'HOST_UNIT_PASS', 'RTL_UNIT_PASS')
        assert u['runtime_acceptance'] in allowed
        if u['runtime_acceptance'] != 'NOT_RUN':
            assert (ROOT / u['evidence']).exists()
        if u['id'] != 'C11':
            if u['id'] in ('C20', 'C21', 'C22'):
                boundaries = {'C20': 'single_port_channel_UPLI_tx_credit_only_no_connection_codec_or_TL_credit',
                              'C21': 'local_synchronous_connection_only_no_PHY_clock_gating_or_RAS',
                              'C22': 'single_port_prepared_write_atomic_no_full_codec_TDM_or_board'}
                assert u['boundary'] == boundaries[u['id']]
                assert (ROOT / u['contract']).exists()
                assert u['physical_acceptance'] in ('NOT_RUN', 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD', 'OOC_INTERNAL_TIMING_FAIL_NOT_BOARD')
                if u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD':
                    assert u['runtime_acceptance'] == 'RTL_UNIT_PASS'
                    confirmation = read(u['physical_evidence'])
                    physical = confirmation['physical']
                    assert physical['setup_slack_ns'] >= 0 and physical['hold_slack_ns'] >= 0
                    assert physical['scope'] == 'registered_fixture_internal_only'
                    assert physical['clock_period_ns'] == 4.0
                    if u['id'] in ('C21', 'C22'):
                        assert physical['explicit_global_clock_buffer']
                        assert '[Timing 38-242]' not in (ROOT / confirmation['console']).read_text()
                        timing = (ROOT / confirmation['timing']).read_text()
                        if u['id'] == 'C22':
                            assert physical['payload_logical_bits'] == 2344
                            assert physical['lutram_luts'] > 0
                            console = (ROOT / confirmation['console']).read_text()
                            assert '[Synth 8-7186]' not in console
                            assert '[Synth 8-7071]' not in console
                        assert 'checking no_clock (0)' in timing
                        assert 'checking unconstrained_internal_endpoints (0)' in timing
                    inputs = {
                        'C20': {'rtl/endpoint/ualink_upli_tx_credit.sv', 'verification/physical/upli_credit_probe.sv', 'scripts/ma_x3_upli_credit_ooc.tcl'},
                        'C21': {'rtl/endpoint/ualink_upli_connect.sv', 'verification/physical/upli_connect_probe.sv', 'scripts/ma_x3_upli_connect_ooc.tcl'},
                        'C22': {'rtl/endpoint/ualink_upli_connect.sv', 'rtl/endpoint/ualink_upli_tx_credit.sv', 'rtl/endpoint/ualink_upli_write_tx.sv', 'verification/physical/upli_write_probe.sv', 'scripts/ma_x3_upli_write_ooc.tcl'}}
                    assert {source['path'] for source in confirmation['sources']} == inputs[u['id']]
                    for source in confirmation['sources']:
                        assert hashlib.sha256((ROOT / source['path']).read_bytes()).hexdigest() == source['sha256'] == source['remote_sha256']
                    assert confirmation['artifacts']
                    for artifact in confirmation['artifacts']:
                        assert hashlib.sha256((ROOT / artifact['path']).read_bytes()).hexdigest() == artifact['stored_sha256']
                    result = (ROOT / confirmation['result']).read_text()
                    assert 'INTERNAL_SETUP_HOLD=PASS' in result
                    assert float(re.search(r'^max SLACK=([-0-9.]+)$', result, re.M)[1]) == physical['setup_slack_ns']
                    assert float(re.search(r'^min SLACK=([-0-9.]+)$', result, re.M)[1]) == physical['hold_slack_ns']
            elif u['id'] == 'C25':
                assert u['boundary'] == 'read_only_prefetch_not_full_lease_enforcement_target_UPLI_lane_codec_or_board'
                assert (ROOT / u['contract']).exists()
                assert u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD'
                confirmation = read(u['physical_evidence'])
                assert confirmation['physical_state'] == 'OOC_INTERNAL_SETUP_HOLD_PASS_NOT_BOARD'
                assert confirmation['setup_slack_ns'] >= 0 and confirmation['hold_slack_ns'] >= 0
                for path, sha in confirmation['source_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                for path, sha in confirmation['physical_source_remote_sha256'].items():
                    assert sha == confirmation['source_sha256'][path]
                for path, sha in confirmation['artifact_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                timing = (ROOT / confirmation['timing']).read_text()
                assert 'checking no_clock (0)' in timing
                assert 'checking unconstrained_internal_endpoints (0)' in timing
                result = (ROOT / confirmation['result']).read_text()
                assert 'CLOCK_NS=4.000 SCOPE=registered_DMA_prefetch_leaf_not_full_board' in result
                assert float(re.search(r'^max SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation['setup_slack_ns']
                assert float(re.search(r'^min SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation['hold_slack_ns']
            elif u['id'] == 'C30':
                assert u['boundary'] == 'actual_optical_control_no_DDR_frame_engine_host_initializer_or_standard_Core'
                assert (ROOT / u['contract']).exists()
                tb = (ROOT / 'verification/tb/ualink_optical_platform_tb.sv').read_text()
                bridge_path = 'EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.'
                allowed_forces = set()
                for lane in range(4):
                    for pin in 'pn':
                        var = f'gt_loopback_{pin}_{lane}'
                        allowed_forces.add(f'force{var}={bridge_path}CH{lane}_GTMTX{pin.upper()}_integer;')
                        allowed_forces.add(f'force{bridge_path}CH{lane}_GTMRX{pin.upper()}_integer={var};')
                forces = [re.sub(r'\s+', '', line) for line in tb.splitlines() if re.match(r'\s*force\b', line)]
                assert len(forces) == 16 and set(forces) == allowed_forces
                profile = read('fpga/targets/ma_x3/optical_platform_binding.json')
                assert profile['optical_id'] == 0x554f5054 and profile['capabilities'] == 15
                assert profile['native_profile']['mode_register'] == 0x40000a24
                assert profile['native_profile']['tx_register'] == 0x00400c03
                assert profile['native_profile']['axis_clock_locked_output']
                assert not profile['ddr_frame_engine_implemented'] and not profile['standard_core_implemented']
                base = read(profile['base_binding'])
                consumed = profile['consumes_base_reserved_windows']
                for reserved in base['reserved_bar_regions']:
                    if reserved['name'] in consumed:
                        window = profile['windows'][consumed[reserved['name']]]
                        assert (window['offset'], window['bytes']) == (reserved['offset'], reserved['bytes'])
                assert set(consumed) == {'MRMAC_control', 'GTM_control'}
                spans = [(r['offset'], r['offset'] + r['bytes']) for r in base['reserved_bar_regions'] if r['name'] not in consumed]
                spans.append((base['diagnostic_offset'], base['diagnostic_offset'] + base['diagnostic_bytes']))
                spans += [(r['offset'], r['offset'] + r['bytes']) for r in profile['windows'].values()]
                spans.sort()
                assert all(a[1] <= b[0] for a, b in zip(spans, spans[1:])) and spans[-1][1] <= base['bar2_bytes']
                if u['runtime_acceptance'] != 'NOT_RUN':
                    confirmation = read(u['runtime_evidence'])
                    assert confirmation['runtime_acceptance'] == 'REAL_NATIVE_IP_FAST_SIM_PASS'
                    assert confirmation['physical_acceptance'] == u['physical_acceptance']
                    for path, sha in confirmation['source_sha256'].items():
                        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                    assert confirmation['source_sha256'] == confirmation['remote_source_sha256']
                    for path, sha in confirmation['artifact_sha256'].items():
                        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                    native = (ROOT / confirmation['native_log']).read_text()
                    assert not re.search(r'Fatal:|Error:|ERROR:|Input port \'wr_en\' has unknown', native)
                    assert 'PASS OPTICAL_PLATFORM real_MAC_GTM' in native
                    assert 'checked_bytes=60 C27_warmup_resync=1 held_RX backpressure partial_buffer_retained_on_real_MAC_reset' in native
                    bank = (ROOT / confirmation['bank_log']).read_text()
                    assert 'PASS OPTICAL_CONTROL real_XPM_HIFM hold400' in bank
                    assert bank.count('MUTATION DETECTED OPTICAL_CONTROL') == 4
                    audit = (ROOT / confirmation['board_audit']).read_text()
                    assert 'SAVED_BD_SLAVE_TARGET_MAPPING=PASS' in audit
                    assert 'ACTUAL_BD_OPTICAL_MANAGEMENT_AUDIT=PASS AXI_CONNECTIONS=6 CLK_M_HZ=99999001' in audit
                    assert u['physical_acceptance'] in ('NOT_RUN', 'WHOLE_CONTROL_SETUP_HOLD_PASS_NOT_ACTIVE_DDR_BOARD')
                    if u['physical_acceptance'] != 'NOT_RUN':
                        assert confirmation['setup_slack_ns'] >= 0 and confirmation['hold_slack_ns'] >= 0
                        result = (ROOT / confirmation['physical_result']).read_text()
                        for field, key in [('SETUP', 'setup_slack_ns'), ('HOLD', 'hold_slack_ns')]:
                            assert float(re.search(r'\b'+field+r'=([-0-9.]+)', result)[1]) == confirmation[key]
                        assert 'TIMING_ACCEPTANCE=SETUP_HOLD_PASS_NOT_FULL_SIGNOFF' in result
                        assert 'CAPTURE_ASSIGNMENTS_VERIFIED=2961 FULLY_ROUTED=1 OPTICAL_PACKAGE_PINS_VERIFIED=26' in result
                        assert 'GTM=X0Y9 REFCLK=X0Y18 MRMAC=X0Y3' in result
                        timing = (ROOT / confirmation['physical_timing']).read_text()
                        assert 'All user specified timing constraints are met.' in timing
            elif u['id'] == 'C36':
                assert u['boundary'] == 'HIFM_services_with_software_CSR_fixture_file_DMA_not_device_or_Core'
                assert u['physical_acceptance'] == 'NOT_RUN'
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'HOST_UNIT_PASS'
                assert confirmation['device_access'] is False
                assert set(confirmation['source_sha256']) == {'sw/lib/ualtest/optical.py', 'sw/lib/ualtest/__main__.py', 'verification/tests/test_optical_host.py'}
                for group in ('source_sha256', 'artifact_sha256'):
                    for path, sha in confirmation[group].items():
                        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                tests = (ROOT / confirmation['test_log']).read_text()
                assert 'Ran 12 tests' in tests and '\nOK\n' in tests
                assert confirmation['HIFM_tools_sha256'] == '2f8bf2dcaf6643f00aa85e909b40eb9e857529af39cb9de9b2d75911258d51c4'
            elif u['id'] == 'C35':
                assert u['boundary'] == 'actual_MAC_GTM_DDR_clients_with_memory_model_no_NoC_host_STA_board_or_Core'
                assert u['physical_acceptance'] == 'NOT_RUN'
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'REAL_NATIVE_IP_FAST_SIM_PASS'
                assert confirmation['full_AM_acceptance'] == 'NOT_RUN'
                assert set(confirmation['source_sha256']) == {
                    'verification/tb/ualink_optical_dma_native_tb.sv', 'scripts/ma_x3_optical_dma_native_sim.tcl',
                    'scripts/prepare_optical_dma_native_negative.py', 'verification/tests/test_optical_dma_native.py'}
                for group in ('source_sha256', 'inherited_source_sha256', 'artifact_sha256'):
                    for path, sha in confirmation[group].items():
                        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert confirmation['source_sha256'] == confirmation['remote_source_sha256']
                assert confirmation['inherited_source_sha256'] == confirmation['remote_inherited_source_sha256']
                log = (ROOT / confirmation['native_log']).read_text()
                assert 'native_frames=4 native_good=4 APP_RX_bytes=1634 DDR_checked_bytes=1634' in log
                assert 'blocked_writer_held_next_frame fence_wait real_MAC_reset_unknown_retained' in log
                assert not re.search(r'Fatal:|Error:|ERROR:', log)
                negative = (ROOT / confirmation['negative_log']).read_text()
                assert negative.count('Fatal:') == 1 and 'Fatal: real native RX byte mismatch 0' in negative
                assert 'PASS OPTICAL_DMA_NATIVE' not in negative and not re.search(r'Error:|ERROR:', negative)
                fixture = read(confirmation['negative_receipt'])
                tb = (ROOT / 'verification/tb/ualink_optical_dma_native_tb.sv').read_text()
                assert fixture['source_tb_sha256'] == hashlib.sha256(tb.encode()).hexdigest()
                change = fixture['changed_tb_exactly']
                assert (ROOT / confirmation['negative_tb']).read_text() == tb.replace(change['old'],change['new'])
                assert len(re.findall(r'^force .*;$', tb, re.M)) == 16
                tests = (ROOT / confirmation['test_log']).read_text()
                assert 'PASS VERIFICATION_MODEL_FULL_64BIT_ADDRESS_GUARDS' in tests and '\nOK\n' in tests
            elif u['id'] == 'C34':
                assert u['boundary'] == 'actual_BD_and_real_XPM_APP_model_no_native_data_host_STA_board_or_Core'
                assert u['physical_acceptance'] == 'NOT_RUN'
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'REAL_XPM_SIM_PASS'
                assert confirmation['bd_acceptance'] == 'ACTUAL_GENERATED_COMPILED_AUDITED_PASS'
                assert set(confirmation['source_sha256']) == {
                    'rtl/platform/ualink_optical_dma_bd.v', 'scripts/ma_x3_optical_dma_bd.tcl',
                    'scripts/check_optical_dma_bd.py', 'scripts/ma_x3_optical_dma_audit.tcl',
                    'scripts/ma_x3_optical_dma_bd_sim.tcl', 'scripts/prepare_optical_dma_bd_tb.py',
                    'verification/tests/test_optical_dma_binding.py'}
                for group in ('source_sha256', 'inherited_source_sha256', 'artifact_sha256'):
                    for path, sha in confirmation[group].items():
                        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert confirmation['source_sha256'] == confirmation['remote_source_sha256']
                assert confirmation['inherited_source_sha256'] == confirmation['remote_inherited_source_sha256']
                actual = (ROOT / confirmation['bd_console']).read_text()
                final = actual.split('# create_bd_cell -type module -reference ualink_optical_dma_bd optical_dma', 1)[1]
                assert 'NoC Compiler Finished Successfully' in final
                assert 'ACTUAL_HIFM_OPTICAL_DMA_BD_GENERATED_NOT_IMPLEMENTED' in final
                assert 'ERROR:' not in actual and '41-2670' not in final
                audit = (ROOT / confirmation['audit_receipt']).read_text()
                assert 'ACTUAL_DMA_BD_AUDIT=PASS CLOCK_HZ=99999001 SI=3 HOST_MI=5' in audit
                sim = (ROOT / confirmation['wrapper_log']).read_text()
                assert 'PASS OPTICAL_DMA_BD real_XPM_HIFM_register_DMA_writer_fence' in sim
                assert not re.search(r'Fatal:|Error:|ERROR:', sim)
                tests = (ROOT / confirmation['test_log']).read_text()
                assert tests.count('MUTATION DETECTED SAVED_DMA_BD') == 8 and '\nOK\n' in tests
                assert 'PASS REJECT_ACTUAL_FIRST_DMA_BD_MISSING_DDR_MAPPING' in tests
                manifest = ROOT / confirmation['build_manifest']
                assert hashlib.sha256(manifest.read_bytes()).hexdigest()[:16] == confirmation['build_id']
                sys.path.insert(0, str(ROOT / 'scripts'))
                from check_optical_dma_bd import audit as dma_bd_audit
                assert 'SAVED_BD_DMA_MAPPING=PASS' in dma_bd_audit(ROOT / confirmation['saved_bd'])
            elif u['id'] == 'C33':
                assert u['boundary'] == 'actual_HIFM_CSR_DMA_writer_fence_APP_model_no_NoC_MAC_host_binding'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'RTL_UNIT_PASS'
                assert confirmation['physical_acceptance'] == u['physical_acceptance']
                assert set(confirmation['source_sha256']) == {
                    'rtl/platform/ualink_optical_dma.sv', 'rtl/platform/ualink_optical_ddr_tx.sv',
                    'rtl/platform/ualink_optical_ddr_rx.sv', 'rtl/platform/ualink_hifm_prefetch.sv',
                    'verification/tb/ualink_optical_dma_tb.sv', 'verification/tests/test_optical_dma.py',
                    'verification/physical/optical_dma_probe.sv', 'scripts/ma_x3_optical_dma_ooc.tcl',
                    'scripts/ma_x3_optical_dma_hold_audit.tcl', 'scripts/ma_x3_optical_dma_hold_pair.tcl',
                    'scripts/ma_x3_cpm_hold_audit.tcl'}
                for group in ('source_sha256', 'artifact_sha256'):
                    for path, sha in confirmation[group].items():
                        assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert confirmation['source_sha256'] == confirmation['remote_source_sha256']
                log = (ROOT / confirmation['test_log']).read_text()
                assert 'PASS OPTICAL_DMA actual_HIFM_register_DMA_writer_fence' in log
                assert log.count('MUTATION DETECTED OPTICAL_DMA') == 10 and '\nOK\n' in log
                if u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD':
                    result = (ROOT / confirmation['physical_result']).read_text()
                    assert 'CLOCK_NS=10.000 SETUP_HOLD_UNCERTAINTY_NS=0.100' in result
                    assert 'FULLY_ROUTED=1' in result
                    for kind, key in [('max', 'setup_slack_ns'), ('min', 'hold_slack_ns')]:
                        assert confirmation[key] >= 0
                        assert float(re.search(r'^'+kind+r' SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation[key]
            elif u['id'] == 'C32':
                assert u['boundary'] == 'actual_HIFM_capture_writer_fence_no_NoC_MAC_host_system_binding'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'RTL_UNIT_PASS'
                assert confirmation['physical_acceptance'] == u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD'
                assert confirmation['primitive_acceptance'] == 'MAPPED_CELL_FUNCTIONAL_PASS_NO_SDF'
                expected = {'rtl/platform/ualink_optical_ddr_rx.sv', 'verification/tb/ualink_optical_ddr_rx_tb.sv',
                            'verification/tests/test_optical_ddr_rx.py', 'verification/physical/optical_ddr_rx_probe.sv',
                            'scripts/ma_x3_optical_ddr_rx_ooc.tcl', 'scripts/ma_x3_optical_ddr_rx_primitive.tcl',
                            'scripts/prepare_rx_primitive_wrapper.py', 'scripts/run_rx_primitive.py'}
                assert set(confirmation['source_sha256']) == expected
                assert confirmation['source_sha256'] == confirmation['remote_source_sha256']
                assert confirmation['hifm_source_sha256'] == {
                    'fc4_fcp_writer.sv': 'e7b0f1030f82cd1ee6e95087adadfeaa1f5c335430428f6b2ed94a15cb4e51df',
                    'fc4_ram_stream.sv': 'c39d539a58606d2048bf6a79b91e44049a7e1654107fd00d74b5a648dbf0514f',
                    'fc4_read_queue.sv': '7695c0431fbf0c79168ff66d8f967acf244c015407de01f1d4a0a34a02fa96f8',
                    'fc4_axi_fence.sv': '56e7b2027cceb5ab908383cf271f2258614bc1462448c49aa25bcb32357237a8'}
                for path, sha in confirmation['source_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                for path, sha in confirmation['artifact_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                log = (ROOT / confirmation['test_log']).read_text()
                assert 'PASS OPTICAL_DDR_RX real_HIFM_writer_fence frames=87' in log
                assert log.count('MUTATION DETECTED OPTICAL_DDR_RX') == 12 and '\nOK\n' in log
                result = (ROOT / confirmation['physical_result']).read_text()
                assert 'CLOCK_NS=10.000 SETUP_HOLD_UNCERTAINTY_NS=0.100' in result and 'FULLY_ROUTED=1' in result
                for kind, key in [('max', 'setup_slack_ns'), ('min', 'hold_slack_ns')]:
                    assert confirmation[key] >= 0
                    assert float(re.search(r'^'+kind+r' SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation[key]
                primitive = (ROOT / confirmation['primitive_log']).read_text()
                assert 'PASS OPTICAL_DDR_RX real_HIFM_writer_fence frames=87' in primitive
                assert 'SCOPE MAPPED_PRIMITIVE_FUNCTIONAL no_SDF' in primitive
                assert not re.search(r'Fatal:|FATAL:|ERROR:|Error:', primitive)
                assert confirmation['primitive_source_tb_sha256'] == confirmation['source_sha256']['verification/tb/ualink_optical_ddr_rx_tb.sv']
                boundary = read(confirmation['primitive_boundary'])
                assert len(boundary['cuts']) == 1390 and boundary['wrapper_sha256'] == confirmation['derived_functional_boundary_sha256']
                assert boundary['raw_core_sha256'] == confirmation['raw_core_netlist_sha256']
                assert boundary['raw_parent_sha256'] == confirmation['raw_parent_netlist_sha256']
            elif u['id'] == 'C31':
                assert u['boundary'] == 'actual_HIFM_DDR_to_C27_APP_framer_no_capture_host_or_system_binding'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'RTL_UNIT_PASS'
                assert confirmation['physical_acceptance'] == u['physical_acceptance']
                assert confirmation['hifm_dma_sha256'] == '8e3aa3b58d8a9d92bb1ce701064ed0faa1871fe31ac035221b152b1875098958'
                expected = {'rtl/platform/ualink_optical_ddr_tx.sv', 'rtl/platform/ualink_hifm_prefetch.sv',
                            'verification/tb/ualink_optical_ddr_tx_tb.sv', 'verification/tests/test_optical_ddr_tx.py',
                            'verification/physical/optical_ddr_tx_probe.sv', 'scripts/ma_x3_optical_ddr_tx_ooc.tcl',
                            'scripts/ma_x3_cpm_hold_audit.tcl', 'scripts/ma_x3_optical_ddr_tx_hold_audit.tcl',
                            'scripts/ma_x3_optical_ddr_tx_hold_pair.tcl'}
                assert set(confirmation['source_sha256']) == expected
                for path, sha in confirmation['source_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert confirmation['remote_source_sha256'] == confirmation['source_sha256']
                for path, sha in confirmation['artifact_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                log = (ROOT / confirmation['test_log']).read_text()
                assert 'PASS OPTICAL_DDR_TX real_HIFM_DMA frames=199' in log
                assert log.count('MUTATION DETECTED OPTICAL_DDR_TX') == 8 and '\nOK\n' in log
                assert u['physical_acceptance'] in ('NOT_RUN', 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD')
                if u['physical_acceptance'] != 'NOT_RUN':
                    assert confirmation['setup_slack_ns'] >= 0 and confirmation['hold_slack_ns'] >= 0
                    result = (ROOT / confirmation['physical_result']).read_text()
                    assert 'CLOCK_NS=10.000 SETUP_HOLD_UNCERTAINTY_NS=0.100' in result
                    assert 'FULLY_ROUTED=1' in result
                    for kind, key in [('max', 'setup_slack_ns'), ('min', 'hold_slack_ns')]:
                        assert float(re.search(r'^'+kind+r' SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation[key]
            elif u['id'] == 'C29':
                assert u['boundary'] == 'fullword_guard_and_clock_diagnostic_not_native_platform_binding'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'REAL_XPM_SIM_PASS'
                assert confirmation['physical_acceptance'] == u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD'
                assert confirmation['source_sha256'] == confirmation['remote_source_sha256']
                for path, sha in confirmation['source_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                for path, sha in confirmation['artifact_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert confirmation['clock_ns'] == 10.0 and confirmation['production_timeout_cycles'] == 65536
                assert confirmation['setup_slack_ns'] >= 0 and confirmation['hold_slack_ns'] >= 0
                result = (ROOT / confirmation['result']).read_text()
                assert 'SCOPE=registered_fullword_leaf_not_native_IP_or_board' in result
                for kind, key in [('max','setup_slack_ns'),('min','hold_slack_ns')]:
                    assert float(re.search(r'^'+kind+r' SLACK=([-0-9.]+)$',result,re.M)[1]) == confirmation[key]
                timing = (ROOT / confirmation['timing']).read_text()
                assert 'checking no_clock (0)' in timing and 'checking unconstrained_internal_endpoints (0)' in timing
                log = (ROOT / 'reports/implementation/optical_control_2026-12-02/guard-tests.log').read_text()
                for width in (16,18):
                    assert f'PASS AXIL_FULLWORD WIDTH={width}' in log
                assert log.count('MUTATION DETECTED AXIL_FULLWORD') == 6
                clock = (ROOT / 'reports/implementation/optical_control_2026-12-02/clock/simulate.log').read_text()
                assert 'PASS AXIS_CLOCK bandwidth=LOW fraction_model_warning_reproduced cycles=100 period_ps=2560 no_model_patch' in clock
                assert not re.search(r'Fatal:|Error:|ERROR:',clock)
            elif u['id'] == 'C28':
                assert u['boundary'] == 'diagnostic_control_and_read_probe_no_capture_optical_job_ABI_or_standard_Core'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'REAL_XPM_SIM_PASS'
                assert confirmation['physical_acceptance'] == u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD'
                for path, sha in confirmation['source_sha256'].items():
                    # Only the old CLI is superseded by C36; keep its receipt immutable.
                    source = 'reports/implementation/optical_host_2026-12-02/historical-c28-cli.py' if path == 'sw/lib/ualtest/__main__.py' else path
                    assert hashlib.sha256((ROOT / source).read_bytes()).hexdigest() == sha
                for path, sha in confirmation['remote_source_sha256'].items():
                    assert confirmation['source_sha256'][path] == sha
                for path, sha in confirmation['artifact_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert confirmation['setup_slack_ns'] >= 0 and confirmation['hold_slack_ns'] >= 0
                assert confirmation['clock_ns'] == 10.0
                result = (ROOT / confirmation['result']).read_text()
                assert 'SCOPE=registered_control_leaf_not_full_HIFM_system' in result
                for kind, key in [('max','setup_slack_ns'),('min','hold_slack_ns')]:
                    assert float(re.search(r'^'+kind+r' SLACK=([-0-9.]+)$',result,re.M)[1]) == confirmation[key]
                timing = (ROOT / confirmation['timing']).read_text()
                assert 'checking no_clock (0)' in timing and 'checking unconstrained_internal_endpoints (0)' in timing
                console = (ROOT / confirmation['board_console']).read_text()
                assert 'NoC Compiler Finished Successfully' in console
                assert 'UALINK_HIFM_CONTROL_BD_VALIDATED_GENERATED_NOT_IMPLEMENTED' in console
                assert 'ERROR:' not in console
                audit = (ROOT / confirmation['board_audit']).read_text()
                assert 'CONNECTED control/mem c2/S00_AXI' in audit
                assert 'control/clk FREQ_HZ=99999001' in audit
                profile = read('fpga/targets/ma_x3/hifm_control_binding.json')
                assert profile['diagnostic_id'] == 0x55444247 and profile['bar2_bytes'] == 1<<20
                assert profile['bar2_axi_base'] == 0x20100000000
                assert profile['diagnostic_offset'] == 0x4000 and profile['diagnostic_bytes'] == 4096
                tx, rx = profile['ddr']['staged'], profile['ddr']['capture']
                assert tx['host_base'] == 0x1fc000000 and tx['pl_base'] == 0x9fc000000
                assert tx['bytes'] == rx['bytes'] == 32*1024*1024
                assert rx['host_base'] == tx['host_base']+tx['bytes'] and rx['pl_base'] == tx['pl_base']+tx['bytes']
                assert rx['host_base']+rx['bytes'] == 8*1024**3
                spans = [(x['offset'],x['offset']+x['bytes']) for x in profile['reserved_bar_regions']]
                spans.append((0x4000,0x5000));spans.sort()
                assert all(a[1]<=b[0] for a,b in zip(spans,spans[1:])) and spans[-1][1]<=profile['bar2_bytes']
                assert not rx['pl_write_implemented'] and not profile['standard_core_implemented']
            elif u['id'] == 'C27':
                assert u['boundary'] == 'reset_indicated_fault_local_ownership_not_link_up_or_HIFM_system'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'REAL_XPM_SIM_PASS'
                assert confirmation['remote_source_sha256'] == confirmation['source_sha256']
                assert confirmation['clock_period_ns'] == {'app': 4, 'tx': 2.56, 'rx': 2.56, 'ctrl': 10}
                assert confirmation['cdc']['full_signoff'] is False
                log = (ROOT / 'reports/implementation/optical_session_2026-12-02/session_simulation.log').read_text()
                assert not re.search(r'Fatal:|Error:|ERROR:', log)
                for slots in (2, 16):
                    assert f'PASS OPTICAL_SESSION SLOTS={slots}' in log
                assert 'PASS OPTICAL_SESSION real_XPM_HIFM_FIFO_interface_only_NOT_MAC_GT' in log
                for path, sha in confirmation['source_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                for path, sha in confirmation['artifact_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                assert u['physical_acceptance'] == confirmation['physical_acceptance']
                if u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD':
                    assert confirmation['setup_slack_ns'] >= 0 and confirmation['hold_slack_ns'] >= 0
                    result = (ROOT / confirmation['result']).read_text()
                    assert 'SCOPE=registered_session_leaf_not_board' in result
                    assert float(re.search(r'^max SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation['setup_slack_ns']
                    assert float(re.search(r'^min SLACK=([-0-9.]+)$', result, re.M)[1]) == confirmation['hold_slack_ns']
                    timing = (ROOT / confirmation['timing']).read_text()
                    assert 'checking no_clock (0)' in timing
                    assert 'checking unconstrained_internal_endpoints (0)' in timing
            elif u['id'] == 'C26':
                assert u['boundary'] == 'native_100G_MAC_GTM_ports_no_runtime_owner_or_full_system'
                assert u['physical_acceptance'] == 'NOT_RUN'
                assert (ROOT / u['contract']).exists()
                confirmation = read(u['runtime_evidence'])
                assert confirmation['runtime_acceptance'] == 'REAL_NATIVE_IP_FAST_SIM_PASS'
                for path, sha in confirmation['source_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                for path, sha in confirmation['remote_helper_sha256'].items():
                    assert sha == confirmation['source_sha256'][path]
                for path, sha in confirmation['evidence_sha256'].items():
                    assert hashlib.sha256((ROOT / path).read_bytes()).hexdigest() == sha
                log = (ROOT / confirmation['simulation_log']).read_text()
                assert 'Input port \'wr_en\' has unknown' not in log
                assert not re.search(r'Fatal:|Error:|ERROR:', log)
                assert 'PASS MRMAC_PHY_PORTS tx=52 tx_good=51 rx=52 rx_good=51 checked_bytes=5629 crc_errors=3' in log
                assert 'NATIVE Narrow MODE=40000a24 FEC=00000000 verified' in log
            elif u['id'] == 'C12':
                assert u['boundary'] == 'standalone_MRMAC_user_interface_no_MAC_GT_Core_or_HIFM_binding'
                assert (ROOT / u['contract']).exists()
                assert u['physical_acceptance'] in ('NOT_RUN', 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD', 'OOC_INTERNAL_TIMING_FAIL_NOT_BOARD')
                if u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD':
                    assert u['runtime_acceptance'] == 'REAL_XPM_SIM_PASS'
                    physical = read(u['physical_evidence'])['physical']['duplex']
                    assert physical['setup_slack_ns'] >= 0 and physical['hold_slack_ns'] >= 0
                    assert physical['scope'] == 'registered_fixture_internal_only'
            else:
                assert u['physical_acceptance'] == 'NOT_RUN'
        else:
            assert u['boundary'] == 'standalone_debug_frame_leaf_no_Core_bearer_or_board_binding'
            assert (ROOT / u['contract']).exists()
            assert u['physical_acceptance'] in ('NOT_RUN', 'RUNNING_NOT_SIGNED_OFF', 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD', 'OOC_INTERNAL_TIMING_FAIL_NOT_BOARD')
            if u['physical_acceptance'] == 'OOC_INTERNAL_TIMING_PASS_NOT_BOARD':
                assert u['runtime_acceptance'] == 'REAL_XPM_SIM_PASS'
                physical = read(u['physical_evidence'])['physical']
                for direction in ('rx', 'tx'):
                    assert physical[direction]['setup_slack_ns'] >= 0
                    assert physical[direction]['hold_slack_ns'] >= 0
                    assert physical[direction]['scope'] == 'registered_fixture_internal_only'

    vectors = read('verification/vectors/coding_contract_vectors.json')
    examples = 0
    for v in vectors['patterns']:
        data = []
        for a in range(v['address'], v['address'] + v['bytes']):
            if v['id'] == 0:
                value = v['seed'] & 255
            elif v['id'] == 1:
                value = (v['seed'] + a - v['base']) & 255
            else:
                value = 0
                for b in a.to_bytes(8, 'little') + v['seed'].to_bytes(4, 'little'):
                    value ^= b
            data.append(value)
        assert bytes(data).hex() == v['expected_hex']
        examples += 1
    for v in vectors['timer_conversion']:
        assert (v['us'] * v['hz'] + 999999) // 1000000 == v['ticks']
        assert 1 <= v['ticks'] < 2**63
        examples += 1
    for v in vectors['timer_wrap']:
        elapsed = (v['now'] - v['start']) % 2**64
        assert elapsed == v['elapsed']
        assert (elapsed >= v['threshold']) == v['expired']
        examples += 1
    for v in vectors['byte_footprints']:
        assert (v['address'] % v['word_bytes'] + v['length'] + v['word_bytes'] - 1) // v['word_bytes'] == v['words']
        examples += 1
    for v in vectors['short_error_windows']:
        assert min(8, v['transaction_address'] + v['length'] - v['first_error_address']) == v['valid_bytes']
        examples += 1
    for v in vectors['transfer_count_bounds']:
        assert (v['count'] * v['bytes'] <= 2**64 - 1) == v['accepted']
        examples += 1
    assert all(v['status'] == 'NOT_RUN' for v in vectors['future_rtl_cases'])

    index = read('docs/modules/module_design_index.json')
    for name in index['documents']:
        heads = re.findall(r'^## (\d+)\. (.+)$', (ROOT / name).read_text(), re.M)
        assert [int(n) for n, _ in heads] == list(range(1, 13))
        assert [s for _, s in heads] == index['required_sections']
    for name in index['software_documents']:
        assert [int(n) for n in re.findall(r'^## (\d+)\.', (ROOT / name).read_text(), re.M)] == list(range(1, 16))
    metadata = list((ROOT / 'docs').rglob('*.metadata.json'))
    for path in metadata:
        m = json.loads(path.read_text())
        source = ROOT / m['source_path']
        assert source.exists()
        assert m['document_version'] in source.read_text()
        assert m['status'] == 'draft'
    # Native structure/hash checks are portable; font fit and actual export are not.
    atlas = read('docs/assets/atlas_manifest.json')
    native = (ROOT / 'docs/assets' / atlas['native_file']).resolve()
    assert hashlib.sha256(native.read_bytes()).hexdigest() == atlas['native_sha256']
    sheets = plistlib.loads(native.read_bytes())['Sheets']
    assert len(sheets) == len(atlas['canvases']) == 17
    for canvas, sheet in zip(atlas['canvases'], sheets):
        png = ROOT / 'docs/assets' / canvas['preview']
        assert hashlib.sha256(png.read_bytes()).hexdigest() == canvas['sha256']
        ids = {g['ID'] for g in sheet['GraphicsList']}
        if canvas['canvas'] >= 3:
            for g in sheet['GraphicsList']:
                if g['Class'] == 'LineGraphic':
                    assert g['Head']['ID'] in ids and g['Tail']['ID'] in ids

    links = 0
    external = set()
    files = [ROOT / 'README.md']
    for directory in ('docs', 'reports', 'sw'):
        files.extend((ROOT / directory).rglob('*.md'))
    for path in files:
        source = path.read_text()
        assert sum(line.startswith('```') for line in source.splitlines()) % 2 == 0, path
        for url in re.findall(r'\]\(([^)]+)\)', source):
            if url.startswith('#') or re.match(r'^[A-Za-z][A-Za-z0-9+.-]*:', url):
                continue
            target = (path.parent / url.split('#')[0]).resolve()
            if not target.is_relative_to(ROOT):
                external.add(str(target))
                continue
            assert target.exists(), (path.relative_to(ROOT), url)
            links += 1
    return {
        'scope': 'portable static/spec examples, no DUT execution',
        'abi_layout': 'PASS', 'module_structure': '7x12 FPGA + 1x15 host',
        'metadata_basic_consistency': len(metadata),
        'metadata_external_STD_schema': 'NOT_CHECKED_BY_THIS_SCRIPT',
        'literal_arithmetic_examples': examples, 'repository_links': links,
        'external_reference_targets_not_validated': sorted(external),
        'native_canvases_and_export_hashes': 17,
        'coding_units': {'STARTABLE_leaf_only': len(ready), 'BLOCKED': len(blocked)},
        'RTL_CDC_STA_board': 'NOT_RUN_BY_THIS_STATIC_SCRIPT', 'font_fit_and_native_app_export': 'NOT_RUN_BY_THIS_SCRIPT'
    }


if __name__ == '__main__':
    print(json.dumps(check(), ensure_ascii=False, indent=2))
