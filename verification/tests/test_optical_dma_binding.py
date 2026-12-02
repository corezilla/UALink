"""Audit actual saved C34 Vivado BD; altered copies test the audit, never the DUT."""
import copy
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
SPEC=importlib.util.spec_from_file_location('optical_dma_bd_audit',ROOT/'scripts/check_optical_dma_bd.py')
AUDIT=importlib.util.module_from_spec(SPEC);SPEC.loader.exec_module(AUDIT)
BD=ROOT/'reports/implementation/optical_dma_binding_2026-12-02/actual/ualink_hifm_optical.bd'
class OpticalDmaBindingTests(unittest.TestCase):
    def test_actual_saved_BD_targets_and_connections(self):
        self.assertIn('SAVED_BD_DMA_MAPPING=PASS',AUDIT.audit(BD));print('PASS ACTUAL_SAVED_DMA_BD_AUDIT')
    def test_actual_first_candidate_missing_DDR_mapping_is_rejected(self):
        failed=BD.parents[1]/'failures/board1.bd'
        with self.assertRaisesRegex(ValueError,'actual DDR mapping missing'):
            AUDIT.audit(failed)
        print('PASS REJECT_ACTUAL_FIRST_DMA_BD_MISSING_DDR_MAPPING')
    def test_detect_mapping_wiring_mode_and_identity_mutants(self):
        base=json.loads(BD.read_text())
        def mapping(d):
            seg=next(s for s in d['addressing']['/cips']['address_spaces']['CPM_PCIE_NOC_1']['segments'].values() if s['address_block']=='/optical_dma/csr/reg0');seg['offset']='0x20100007000'
        def ddr(d):
            next(iter(d['addressing']['/optical_dma']['address_spaces']['txmem']['segments'].values()))['offset']='0x0'
        def app(d):
            next(n for n in d['interface_nets'].values() if 'optical_dma/app_tx' in n['interface_ports'])['interface_ports'].remove('optical_dma/app_tx')
        def mode(d):d['components']['optical_dma']['interface_ports']['rxmem']['parameters']['READ_WRITE_MODE']['value']='READ_ONLY'
        def qualification(d):
            next(n for n in d['nets'].values() if 'optical_dma/optical_ready' in n['ports'])['ports'].remove('optical_dma/optical_ready')
        def quiescent(d):d['components']['optical_zero1']={}
        def identity(d):d['components']['optical_dma']['parameters']['BUILD_ID_LO']['value']='0'
        def clock(d):
            next(n for n in d['nets'].values() if 'c2/aclk1' in n['ports'])['ports'].remove('c2/aclk1')
        for change in (mapping,ddr,app,mode,qualification,quiescent,identity,clock):
            with self.subTest(change=change.__name__),tempfile.TemporaryDirectory() as temp:
                candidate=copy.deepcopy(base);change(candidate['design']);path=Path(temp)/'changed.bd';path.write_text(json.dumps(candidate))
                with self.assertRaises(ValueError):AUDIT.audit(path)
                print('MUTATION DETECTED SAVED_DMA_BD',change.__name__)
