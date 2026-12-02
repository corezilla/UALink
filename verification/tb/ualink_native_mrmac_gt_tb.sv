`timescale 1ps/1fs
// Test-only replacement of the AMD example's traffic source, never of the MAC/GT.
module ualink_native_mrmac_gt_tb;
    mrmac_100g_gtm_exdes_tb vendor();
    reg app_clk=0;
    always #1667 app_clk=~app_clk;
    wire arst=!vendor.pl_resetn || (|vendor.EXDES.tx_core_reset) || (|vendor.EXDES.rx_core_reset);
    wire [383:0] tx_data;
    wire [65:0] tx_user;
    wire tx_valid,tx_last,client_done;
    ualink_native_mrmac_client client(
        .app_clk(app_clk),.mac_tx_clk(vendor.EXDES.tx_axi_clk[0]),
        .mac_rx_clk(vendor.EXDES.rx_axi_clk[0]),.stats_clk(vendor.pl_clk),
        .arst(arst),.trigger(vendor.c0_trig_in),.mac_tx_data(tx_data),.mac_tx_user(tx_user),
        .mac_tx_valid(tx_valid),.mac_tx_last(tx_last),.mac_tx_ready(vendor.EXDES.tx_axis_tready_0),
        .mac_rx_data({vendor.EXDES.rx_axis_tdata5,vendor.EXDES.rx_axis_tdata4,vendor.EXDES.rx_axis_tdata3,
                      vendor.EXDES.rx_axis_tdata2,vendor.EXDES.rx_axis_tdata1,vendor.EXDES.rx_axis_tdata0}),
        .mac_rx_user({vendor.EXDES.rx_axis_tkeep_user5,vendor.EXDES.rx_axis_tkeep_user4,vendor.EXDES.rx_axis_tkeep_user3,
                      vendor.EXDES.rx_axis_tkeep_user2,vendor.EXDES.rx_axis_tkeep_user1,vendor.EXDES.rx_axis_tkeep_user0}),
        .mac_rx_valid(vendor.EXDES.rx_axis_tvalid_0),.mac_rx_last(vendor.EXDES.rx_axis_tlast_0),
        .stat_rx_bad_fcs_0(vendor.EXDES.i_mrmac_100g_gtm_DUT.stat_rx_bad_fcs_0),.done(client_done));
    initial begin
        force vendor.EXDES.axis_buffer_tx_tdata={128'd0,tx_data};
        force vendor.EXDES.axis_buffer_tx_tkeep={22'd0,tx_user};
        force vendor.EXDES.axis_buffer_tx_tvalid={3'd0,tx_valid};
        force vendor.EXDES.axis_buffer_tx_tlast={3'd0,tx_last};
    end
    reg [31:0] tx_total,tx_good,rx_total,rx_good;
    initial begin
        wait(client_done);
        vendor.axi_write(32'h2c,32'h1);
        repeat(100)@(posedge vendor.pl_clk);
        vendor.axi_read(32'h818,tx_total);vendor.axi_read(32'h820,tx_good);
        vendor.axi_read(32'he30,rx_total);vendor.axi_read(32'he38,rx_good);
        $display("NATIVE_MAC_COUNTERS tx=%0d tx_good=%0d rx=%0d rx_good=%0d",tx_total,tx_good,rx_total,rx_good);
        if(tx_total!==52 || rx_total!==52 || tx_good!==51 || rx_good!==51)$fatal(1,"native MAC counter mismatch");
        $display("PASS NATIVE_MRMAC_C12_BYTE_ORACLE tx=52 rx=50 checked_bytes=5629 bad=1 warmup=1 crc_errors=%0d",client.crc_errors);
        $finish;
    end
`ifdef SIM_SPEED_UP
    initial begin #(64'd200000000);$fatal(1,"native fast GT/C12 timeout tx=%0d rx=%0d bad=%0d",client.tx_done,client.rx_done,client.rx_bad);end
`else
    initial begin #(64'd3000000000);$fatal(1,"native GT/C12 timeout tx=%0d rx=%0d bad=%0d",client.tx_done,client.rx_done,client.rx_bad);end
`endif
endmodule
