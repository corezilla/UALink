"""Fail-closed source transforms; native model tests remain a separate gate."""
from pathlib import Path
import sys
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'scripts'))
from prepare_mrmac_phy import prepare,write
from prepare_mrmac_phy_cosim import prepare as prepare_tb

def donor():
    text='''(* DowngradeIPIdentifiedWarnings="yes" *)
module mrmac_100g_gtm_exdes(input wire pl_clk);
mrmac_100g_gtm i_mrmac_100g_gtm_DUT(.clk(pl_clk));
mrmac_100g_gtm_gtwiz_versal gt(.clk(pl_clk));
mrmac_100g_gtm_axis_stream_mux i_mrmac_100g_gtm_axis_stream_mux(
 .m_tdata(axis_buffer_tx_tdata)
);
'''
    for suffix in ('all_0','25_10g_1','50g_2','25_10g_3'):
        text+='mrmac_100g_gtm_prbs_gen_crc_check_async_all i_mrmac_100g_gtm_pkt_gen_mon_'+suffix+'(\n .clk(pl_clk)\n);\n'
    return text+'endmodule\n'

class PhyPrepareTests(unittest.TestCase):
    def test_explicit_native_ports_and_no_test_source_or_warning_downgrade(self):
        result=prepare(donor())
        self.assertIn('module ualink_mrmac_phy(',result)
        self.assertIn("assign axis_buffer_tx_tdata={128'd0,port_tx_data};",result)
        self.assertIn('assign port_tx_ready=tx_axis_tready_0;',result)
        self.assertIn('assign port_core_tx_reset=|tx_core_reset;',result)
        self.assertIn('assign port_core_rx_reset=|rx_core_reset;',result)
        self.assertIn('.stat_rx_bad_fcs_0(stat_rx_bad_fcs_0)',result)
        self.assertNotIn('DowngradeIPIdentifiedWarnings',result)
        self.assertNotIn('mrmac_100g_gtm_axis_stream_mux',result)
        self.assertNotIn('prbs_gen_crc_check_async',result)
        self.assertIn('mrmac_100g_gtm_gtwiz_versal gt',result)
    def test_shape_drift_or_duplicate_native_driver_is_rejected(self):
        original=donor()
        for text in (original.replace('i_mrmac_100g_gtm_pkt_gen_mon_all_0','changed'),
                     original.replace('mrmac_100g_gtm_gtwiz_versal','unknown_gt'),
                     original+original,
                     original.replace('.clk(pl_clk));','.stat_rx_bad_fcs_0(x));',1)):
            with self.subTest(text=text[:60]),self.assertRaises(ValueError):prepare(text)
    def test_original_preserved_existing_output_and_invalid_input_rejected(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);source=p/'vendor.sv';source.write_text(donor());before=source.read_bytes()
            target=write(source,p/'output');self.assertTrue(target.is_file());self.assertEqual(source.read_bytes(),before)
            with self.assertRaises(ValueError):write(source,p/'output')
            source.write_text('bad shape')
            with self.assertRaises(ValueError):write(source,p/'bad')
            self.assertFalse((p/'bad').exists())
    def test_native_testbench_ports_and_vendor_serial_bridge_only(self):
        text='''module mrmac_100g_gtm_exdes_tb;
mrmac_100g_gtm_exdes EXDES(.clk(pl_clk));
`ifdef SIM_SPEED_UP
repeat (30000) @(posedge pl_clk);
`else
repeat (200000) @(posedge pl_clk);
`endif
axi_write(ADDR_MODE_REG_0, 32'h40000A24);
axi_write(ADDR_CONFIG_TX_REG1_0, 32'h00000C03);
axi_write(ADDR_TICK_REG_0, 32'h00000001);
axi_write(ADDR_TICK_REG_0, 32'h00000001);
repeat (500) @(posedge pl_clk);
endmodule
'''
        self.assertEqual(prepare_tb(text),prepare_tb(text.replace('mrmac_100g_gtm_exdes_tb;', 'mrmac_100g_gtm_exdes_tb(\n);')))
        result=prepare_tb(text)
        self.assertIn('ualink_mrmac_phy EXDES(',result)
        self.assertIn('.port_tx_data(native_tx_data)',result)
        self.assertIn('ualink_native_mrmac_client client(',result)
        self.assertIn('|| native_core_tx_reset || native_core_rx_reset',result)
        self.assertNotIn('force ',result)
        self.assertNotIn('ualink_native_mrmac_gt_tb',result)
        self.assertIn("if(axi_read_data!==32'h40000a24)",result)
        self.assertIn('native FEC disable readback',result)
        with self.assertRaises(ValueError):prepare_tb(text.replace('40000A24','40000A64'))
        with self.assertRaises(ValueError):prepare_tb(text.replace('EXDES','renamed'))
        with self.assertRaises(ValueError):prepare_tb(text+'force EXDES.tx_axis_tready_0=1;\n')
        bridge='force gt_loopback_p_0=EXDES.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH0_GTMTXP_integer;\n'
        self.assertIn(bridge,prepare_tb(text+bridge))
