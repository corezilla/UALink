`timescale 1ns/1ps
// C34 actual BD metadata and synchronized reset, no new datapath or service.
module ualink_optical_dma_bd #(parameter [31:0] BUILD_ID_LO=0,BUILD_ID_HI=0)(
 (* X_INTERFACE_INFO="xilinx.com:signal:clock:1.0 CLK CLK", X_INTERFACE_PARAMETER="ASSOCIATED_BUSIF csr:app_tx:app_rx:txmem:rxmem, ASSOCIATED_RESET rst_n" *)
 input wire  clk,
 (* X_INTERFACE_INFO="xilinx.com:signal:reset:1.0 RST_N RST", X_INTERFACE_PARAMETER="POLARITY ACTIVE_LOW" *)
 input wire  rst_n,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWADDR" *)
 input wire [11:0] csr_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWPROT" *)
 input wire [2:0] csr_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWVALID" *)
 input wire  csr_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWREADY" *)
 output wire  csr_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WDATA" *)
 input wire [31:0] csr_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WSTRB" *)
 input wire [3:0] csr_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WVALID" *)
 input wire  csr_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WREADY" *)
 output wire  csr_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr BRESP" *)
 output wire [1:0] csr_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr BVALID" *)
 output wire  csr_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr BREADY" *)
 input wire  csr_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12" *)
 input wire [11:0] csr_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARPROT" *)
 input wire [2:0] csr_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARVALID" *)
 input wire  csr_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARREADY" *)
 output wire  csr_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RDATA" *)
 output wire [31:0] csr_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RRESP" *)
 output wire [1:0] csr_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RVALID" *)
 output wire  csr_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RREADY" *)
 input wire  csr_rready,
 input wire  optical_ready,
 input wire  optical_fault,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TVALID" *)
 output wire  app_tx_valid,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TREADY" *)
 input wire  app_tx_ready,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TDATA" *)
 output wire [383:0] app_tx_data,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TKEEP" *)
 output wire [47:0] app_tx_keep,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TLAST" *)
 output wire  app_tx_last,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TVALID" *)
 input wire  app_rx_valid,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TREADY" *)
 output wire  app_rx_ready,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TDATA" *)
 input wire [383:0] app_rx_data,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TKEEP" *)
 input wire [47:0] app_rx_keep,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TLAST" *)
 input wire  app_rx_last,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARID" *)
 output wire [3:0] txmem_arid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4, READ_WRITE_MODE READ_ONLY, DATA_WIDTH 512, ADDR_WIDTH 64, ID_WIDTH 4, MAX_BURST_LENGTH 8" *)
 output wire [63:0] txmem_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARLEN" *)
 output wire [7:0] txmem_arlen,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARSIZE" *)
 output wire [2:0] txmem_arsize,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARBURST" *)
 output wire [1:0] txmem_arburst,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARLOCK" *)
 output wire  txmem_arlock,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARCACHE" *)
 output wire [3:0] txmem_arcache,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARPROT" *)
 output wire [2:0] txmem_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARVALID" *)
 output wire  txmem_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem ARREADY" *)
 input wire  txmem_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem RID" *)
 input wire [3:0] txmem_rid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem RDATA" *)
 input wire [511:0] txmem_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem RRESP" *)
 input wire [1:0] txmem_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem RLAST" *)
 input wire  txmem_rlast,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem RVALID" *)
 input wire  txmem_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 txmem RREADY" *)
 output wire  txmem_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWID" *)
 output wire [3:0] rxmem_awid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWADDR" *)
 output wire [63:0] rxmem_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWLEN" *)
 output wire [7:0] rxmem_awlen,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWSIZE" *)
 output wire [2:0] rxmem_awsize,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWBURST" *)
 output wire [1:0] rxmem_awburst,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWLOCK" *)
 output wire  rxmem_awlock,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWCACHE" *)
 output wire [3:0] rxmem_awcache,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWPROT" *)
 output wire [2:0] rxmem_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWVALID" *)
 output wire  rxmem_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem AWREADY" *)
 input wire  rxmem_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem WDATA" *)
 output wire [511:0] rxmem_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem WSTRB" *)
 output wire [63:0] rxmem_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem WLAST" *)
 output wire  rxmem_wlast,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem WVALID" *)
 output wire  rxmem_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem WREADY" *)
 input wire  rxmem_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem BID" *)
 input wire [3:0] rxmem_bid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem BRESP" *)
 input wire [1:0] rxmem_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem BVALID" *)
 input wire  rxmem_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem BREADY" *)
 output wire  rxmem_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARID" *)
 output wire [3:0] rxmem_arid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4, READ_WRITE_MODE READ_WRITE, DATA_WIDTH 512, ADDR_WIDTH 64, ID_WIDTH 4, MAX_BURST_LENGTH 8" *)
 output wire [63:0] rxmem_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARLEN" *)
 output wire [7:0] rxmem_arlen,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARSIZE" *)
 output wire [2:0] rxmem_arsize,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARBURST" *)
 output wire [1:0] rxmem_arburst,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARLOCK" *)
 output wire  rxmem_arlock,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARCACHE" *)
 output wire [3:0] rxmem_arcache,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARPROT" *)
 output wire [2:0] rxmem_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARVALID" *)
 output wire  rxmem_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem ARREADY" *)
 input wire  rxmem_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem RID" *)
 input wire [3:0] rxmem_rid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem RDATA" *)
 input wire [511:0] rxmem_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem RRESP" *)
 input wire [1:0] rxmem_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem RLAST" *)
 input wire  rxmem_rlast,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem RVALID" *)
 input wire  rxmem_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 rxmem RREADY" *)
 output wire  rxmem_rready
);
 wire reset;
 xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1)) reset_boundary(
 .src_rst(!rst_n),.dest_clk(clk),.dest_rst(reset));
 ualink_optical_dma #(.BUILD_ID({BUILD_ID_HI,BUILD_ID_LO})) engine(
 .clk(clk),
 .rst(reset),
 .csr_awaddr(csr_awaddr),
 .csr_awprot(csr_awprot),
 .csr_awvalid(csr_awvalid),
 .csr_awready(csr_awready),
 .csr_wdata(csr_wdata),
 .csr_wstrb(csr_wstrb),
 .csr_wvalid(csr_wvalid),
 .csr_wready(csr_wready),
 .csr_bresp(csr_bresp),
 .csr_bvalid(csr_bvalid),
 .csr_bready(csr_bready),
 .csr_araddr(csr_araddr),
 .csr_arprot(csr_arprot),
 .csr_arvalid(csr_arvalid),
 .csr_arready(csr_arready),
 .csr_rdata(csr_rdata),
 .csr_rresp(csr_rresp),
 .csr_rvalid(csr_rvalid),
 .csr_rready(csr_rready),
 .optical_ready(optical_ready),
 .optical_fault(optical_fault),
 .app_tx_valid(app_tx_valid),
 .app_tx_ready(app_tx_ready),
 .app_tx_data(app_tx_data),
 .app_tx_keep(app_tx_keep),
 .app_tx_last(app_tx_last),
 .app_rx_valid(app_rx_valid),
 .app_rx_ready(app_rx_ready),
 .app_rx_data(app_rx_data),
 .app_rx_keep(app_rx_keep),
 .app_rx_last(app_rx_last),
 .txmem_arid(txmem_arid),
 .txmem_araddr(txmem_araddr),
 .txmem_arlen(txmem_arlen),
 .txmem_arsize(txmem_arsize),
 .txmem_arburst(txmem_arburst),
 .txmem_arlock(txmem_arlock),
 .txmem_arcache(txmem_arcache),
 .txmem_arprot(txmem_arprot),
 .txmem_arvalid(txmem_arvalid),
 .txmem_arready(txmem_arready),
 .txmem_rid(txmem_rid),
 .txmem_rdata(txmem_rdata),
 .txmem_rresp(txmem_rresp),
 .txmem_rlast(txmem_rlast),
 .txmem_rvalid(txmem_rvalid),
 .txmem_rready(txmem_rready),
 .rxmem_awid(rxmem_awid),
 .rxmem_awaddr(rxmem_awaddr),
 .rxmem_awlen(rxmem_awlen),
 .rxmem_awsize(rxmem_awsize),
 .rxmem_awburst(rxmem_awburst),
 .rxmem_awlock(rxmem_awlock),
 .rxmem_awcache(rxmem_awcache),
 .rxmem_awprot(rxmem_awprot),
 .rxmem_awvalid(rxmem_awvalid),
 .rxmem_awready(rxmem_awready),
 .rxmem_wdata(rxmem_wdata),
 .rxmem_wstrb(rxmem_wstrb),
 .rxmem_wlast(rxmem_wlast),
 .rxmem_wvalid(rxmem_wvalid),
 .rxmem_wready(rxmem_wready),
 .rxmem_bid(rxmem_bid),
 .rxmem_bresp(rxmem_bresp),
 .rxmem_bvalid(rxmem_bvalid),
 .rxmem_bready(rxmem_bready),
 .rxmem_arid(rxmem_arid),
 .rxmem_araddr(rxmem_araddr),
 .rxmem_arlen(rxmem_arlen),
 .rxmem_arsize(rxmem_arsize),
 .rxmem_arburst(rxmem_arburst),
 .rxmem_arlock(rxmem_arlock),
 .rxmem_arcache(rxmem_arcache),
 .rxmem_arprot(rxmem_arprot),
 .rxmem_arvalid(rxmem_arvalid),
 .rxmem_arready(rxmem_arready),
 .rxmem_rid(rxmem_rid),
 .rxmem_rdata(rxmem_rdata),
 .rxmem_rresp(rxmem_rresp),
 .rxmem_rlast(rxmem_rlast),
 .rxmem_rvalid(rxmem_rvalid),
 .rxmem_rready(rxmem_rready));
endmodule
