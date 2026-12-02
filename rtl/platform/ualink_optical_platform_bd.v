`timescale 1ns/1ps
// Real native MAC/GTM plus management and C27 frame ownership; no standard Core codec.
module ualink_optical_platform_bd #(parameter [31:0] BUILD_ID_LO=0,parameter [31:0] BUILD_ID_HI=0)(
 (* X_INTERFACE_INFO="xilinx.com:signal:clock:1.0 CLK CLK", X_INTERFACE_PARAMETER="ASSOCIATED_BUSIF uopt:mac:gt:app_tx:app_rx, ASSOCIATED_RESET rst_n" *)
 input wire clk,
 (* X_INTERFACE_INFO="xilinx.com:signal:reset:1.0 RST_N RST", X_INTERFACE_PARAMETER="POLARITY ACTIVE_LOW" *)
 input wire rst_n,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWADDR" *)
 input wire [11:0] local_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWPROT" *)
 input wire [2:0] local_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWVALID" *)
 input wire local_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWREADY" *)
 output wire local_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WDATA" *)
 input wire [31:0] local_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WSTRB" *)
 input wire [3:0] local_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WVALID" *)
 input wire local_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WREADY" *)
 output wire local_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt BRESP" *)
 output wire [1:0] local_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt BVALID" *)
 output wire local_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt BREADY" *)
 input wire local_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12" *)
 input wire [11:0] local_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARPROT" *)
 input wire [2:0] local_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARVALID" *)
 input wire local_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARREADY" *)
 output wire local_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RDATA" *)
 output wire [31:0] local_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RRESP" *)
 output wire [1:0] local_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RVALID" *)
 output wire local_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RREADY" *)
 input wire local_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWADDR" *)
 input wire [15:0] mac_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWPROT" *)
 input wire [2:0] mac_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWVALID" *)
 input wire mac_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWREADY" *)
 output wire mac_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WDATA" *)
 input wire [31:0] mac_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WSTRB" *)
 input wire [3:0] mac_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WVALID" *)
 input wire mac_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WREADY" *)
 output wire mac_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac BRESP" *)
 output wire [1:0] mac_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac BVALID" *)
 output wire mac_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac BREADY" *)
 input wire mac_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 16" *)
 input wire [15:0] mac_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARPROT" *)
 input wire [2:0] mac_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARVALID" *)
 input wire mac_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARREADY" *)
 output wire mac_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RDATA" *)
 output wire [31:0] mac_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RRESP" *)
 output wire [1:0] mac_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RVALID" *)
 output wire mac_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RREADY" *)
 input wire mac_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWADDR" *)
 input wire [17:0] gt_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWPROT" *)
 input wire [2:0] gt_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWVALID" *)
 input wire gt_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWREADY" *)
 output wire gt_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WDATA" *)
 input wire [31:0] gt_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WSTRB" *)
 input wire [3:0] gt_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WVALID" *)
 input wire gt_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WREADY" *)
 output wire gt_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt BRESP" *)
 output wire [1:0] gt_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt BVALID" *)
 output wire gt_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt BREADY" *)
 input wire gt_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 18" *)
 input wire [17:0] gt_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARPROT" *)
 input wire [2:0] gt_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARVALID" *)
 input wire gt_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARREADY" *)
 output wire gt_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RDATA" *)
 output wire [31:0] gt_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RRESP" *)
 output wire [1:0] gt_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RVALID" *)
 output wire gt_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RREADY" *)
 input wire gt_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TDATA" *)
 input wire [383:0] app_tx_data,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TKEEP" *)
 input wire [47:0] app_tx_keep,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TVALID" *)
 input wire app_tx_valid,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TLAST" *)
 input wire app_tx_last,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TREADY" *)
 output wire app_tx_ready,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TDATA" *)
 output wire [383:0] app_rx_data,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TKEEP" *)
 output wire [47:0] app_rx_keep,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TVALID" *)
 output wire app_rx_valid,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TLAST" *)
 output wire app_rx_last,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TREADY" *)
 input wire app_rx_ready,
 output wire app_ready,
 output wire app_fault,
 (* X_INTERFACE_INFO="xilinx.com:interface:diff_clock:1.0 fiber100_refclk CLK_P", X_INTERFACE_PARAMETER="FREQ_HZ 156250000" *)
 input wire fiber100_refclk_p,
 (* X_INTERFACE_INFO="xilinx.com:interface:diff_clock:1.0 fiber100_refclk CLK_N", X_INTERFACE_PARAMETER="FREQ_HZ 156250000" *)
 input wire fiber100_refclk_n,
 input wire [3:0] fiber100_rxp,
 input wire [3:0] fiber100_rxn,
 output wire [3:0] fiber100_txp,
 output wire [3:0] fiber100_txn,
 input wire [1:0] PRESENT,
 input wire [1:0] LOS,
 output wire [1:0] LPMODE,
 output wire [1:0] Fiber_RST
);
 ualink_optical_platform #(.BUILD_ID({BUILD_ID_HI,BUILD_ID_LO})) platform(
 .clk(clk),
 .rst_n(rst_n),
 .local_awaddr(local_awaddr),
 .local_awprot(local_awprot),
 .local_awvalid(local_awvalid),
 .local_awready(local_awready),
 .local_wdata(local_wdata),
 .local_wstrb(local_wstrb),
 .local_wvalid(local_wvalid),
 .local_wready(local_wready),
 .local_bresp(local_bresp),
 .local_bvalid(local_bvalid),
 .local_bready(local_bready),
 .local_araddr(local_araddr),
 .local_arprot(local_arprot),
 .local_arvalid(local_arvalid),
 .local_arready(local_arready),
 .local_rdata(local_rdata),
 .local_rresp(local_rresp),
 .local_rvalid(local_rvalid),
 .local_rready(local_rready),
 .mac_awaddr(mac_awaddr),
 .mac_awprot(mac_awprot),
 .mac_awvalid(mac_awvalid),
 .mac_awready(mac_awready),
 .mac_wdata(mac_wdata),
 .mac_wstrb(mac_wstrb),
 .mac_wvalid(mac_wvalid),
 .mac_wready(mac_wready),
 .mac_bresp(mac_bresp),
 .mac_bvalid(mac_bvalid),
 .mac_bready(mac_bready),
 .mac_araddr(mac_araddr),
 .mac_arprot(mac_arprot),
 .mac_arvalid(mac_arvalid),
 .mac_arready(mac_arready),
 .mac_rdata(mac_rdata),
 .mac_rresp(mac_rresp),
 .mac_rvalid(mac_rvalid),
 .mac_rready(mac_rready),
 .gt_awaddr(gt_awaddr),
 .gt_awprot(gt_awprot),
 .gt_awvalid(gt_awvalid),
 .gt_awready(gt_awready),
 .gt_wdata(gt_wdata),
 .gt_wstrb(gt_wstrb),
 .gt_wvalid(gt_wvalid),
 .gt_wready(gt_wready),
 .gt_bresp(gt_bresp),
 .gt_bvalid(gt_bvalid),
 .gt_bready(gt_bready),
 .gt_araddr(gt_araddr),
 .gt_arprot(gt_arprot),
 .gt_arvalid(gt_arvalid),
 .gt_arready(gt_arready),
 .gt_rdata(gt_rdata),
 .gt_rresp(gt_rresp),
 .gt_rvalid(gt_rvalid),
 .gt_rready(gt_rready),
 .app_tx_data(app_tx_data),
 .app_tx_keep(app_tx_keep),
 .app_tx_valid(app_tx_valid),
 .app_tx_last(app_tx_last),
 .app_tx_ready(app_tx_ready),
 .app_rx_data(app_rx_data),
 .app_rx_keep(app_rx_keep),
 .app_rx_valid(app_rx_valid),
 .app_rx_last(app_rx_last),
 .app_rx_ready(app_rx_ready),
 .app_ready(app_ready),
 .app_fault(app_fault),
 .fiber100_refclk_p(fiber100_refclk_p),
 .fiber100_refclk_n(fiber100_refclk_n),
 .fiber100_rxp(fiber100_rxp),
 .fiber100_rxn(fiber100_rxn),
 .fiber100_txp(fiber100_txp),
 .fiber100_txn(fiber100_txn),
 .PRESENT(PRESENT),
 .LOS(LOS),
 .LPMODE(LPMODE),
 .Fiber_RST(Fiber_RST)
 );
endmodule
