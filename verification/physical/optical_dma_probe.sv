// Registered timing fixture only; deliberately not a bus-compatible wrapper.
module ualink_optical_dma_probe(
 input wire clk,rst,
 input wire [11:0] csr_awaddr,
 input wire [2:0] csr_awprot,
 input wire csr_awvalid,
 output wire csr_awready,
 input wire [31:0] csr_wdata,
 input wire [3:0] csr_wstrb,
 input wire csr_wvalid,
 output wire csr_wready,
 output wire [1:0] csr_bresp,
 output wire csr_bvalid,
 input wire csr_bready,
 input wire [11:0] csr_araddr,
 input wire [2:0] csr_arprot,
 input wire csr_arvalid,
 output wire csr_arready,
 output wire [31:0] csr_rdata,
 output wire [1:0] csr_rresp,
 output wire csr_rvalid,
 input wire csr_rready,
 input wire optical_ready,optical_fault,
 output wire app_tx_valid,input wire app_tx_ready,
 output wire [383:0] app_tx_data,output wire [47:0] app_tx_keep,output wire app_tx_last,
 input wire app_rx_valid,output wire app_rx_ready,
 input wire [383:0] app_rx_data,input wire [47:0] app_rx_keep,input wire app_rx_last,
 output wire [3:0] txmem_arid,
 output wire [63:0] txmem_araddr,
 output wire [7:0] txmem_arlen,
 output wire [2:0] txmem_arsize,
 output wire [1:0] txmem_arburst,
 output wire  txmem_arlock,
 output wire [3:0] txmem_arcache,
 output wire [2:0] txmem_arprot,
 output wire  txmem_arvalid,
 input wire  txmem_arready,
 input wire [3:0] txmem_rid,
 input wire [511:0] txmem_rdata,
 input wire [1:0] txmem_rresp,
 input wire  txmem_rlast,
 input wire  txmem_rvalid,
 output wire  txmem_rready,
 output wire [3:0] rxmem_awid,
 output wire [63:0] rxmem_awaddr,
 output wire [7:0] rxmem_awlen,
 output wire [2:0] rxmem_awsize,
 output wire [1:0] rxmem_awburst,
 output wire  rxmem_awlock,
 output wire [3:0] rxmem_awcache,
 output wire [2:0] rxmem_awprot,
 output wire  rxmem_awvalid,
 input wire  rxmem_awready,
 output wire [511:0] rxmem_wdata,
 output wire [63:0] rxmem_wstrb,
 output wire  rxmem_wlast,
 output wire  rxmem_wvalid,
 input wire  rxmem_wready,
 input wire [3:0] rxmem_bid,
 input wire [1:0] rxmem_bresp,
 input wire  rxmem_bvalid,
 output wire  rxmem_bready,
 output wire [3:0] rxmem_arid,
 output wire [63:0] rxmem_araddr,
 output wire [7:0] rxmem_arlen,
 output wire [2:0] rxmem_arsize,
 output wire [1:0] rxmem_arburst,
 output wire  rxmem_arlock,
 output wire [3:0] rxmem_arcache,
 output wire [2:0] rxmem_arprot,
 output wire  rxmem_arvalid,
 input wire  rxmem_arready,
 input wire [3:0] rxmem_rid,
 input wire [511:0] rxmem_rdata,
 input wire [1:0] rxmem_rresp,
 input wire  rxmem_rlast,
 input wire  rxmem_rvalid,
 output wire  rxmem_rready
);
 wire bclk;BUFG clock_buffer(.I(clk),.O(bclk));
 reg  rst_q;
 always @(posedge bclk) rst_q<=rst;
 reg [11:0] csr_awaddr_q;
 always @(posedge bclk) csr_awaddr_q<=csr_awaddr;
 reg [2:0] csr_awprot_q;
 always @(posedge bclk) csr_awprot_q<=csr_awprot;
 reg  csr_awvalid_q;
 always @(posedge bclk) csr_awvalid_q<=csr_awvalid;
 reg  csr_awready_q;
 wire  csr_awready_d;
 always @(posedge bclk) csr_awready_q<=csr_awready_d;
 assign csr_awready=csr_awready_q;
 reg [31:0] csr_wdata_q;
 always @(posedge bclk) csr_wdata_q<=csr_wdata;
 reg [3:0] csr_wstrb_q;
 always @(posedge bclk) csr_wstrb_q<=csr_wstrb;
 reg  csr_wvalid_q;
 always @(posedge bclk) csr_wvalid_q<=csr_wvalid;
 reg  csr_wready_q;
 wire  csr_wready_d;
 always @(posedge bclk) csr_wready_q<=csr_wready_d;
 assign csr_wready=csr_wready_q;
 reg [1:0] csr_bresp_q;
 wire [1:0] csr_bresp_d;
 always @(posedge bclk) csr_bresp_q<=csr_bresp_d;
 assign csr_bresp=csr_bresp_q;
 reg  csr_bvalid_q;
 wire  csr_bvalid_d;
 always @(posedge bclk) csr_bvalid_q<=csr_bvalid_d;
 assign csr_bvalid=csr_bvalid_q;
 reg  csr_bready_q;
 always @(posedge bclk) csr_bready_q<=csr_bready;
 reg [11:0] csr_araddr_q;
 always @(posedge bclk) csr_araddr_q<=csr_araddr;
 reg [2:0] csr_arprot_q;
 always @(posedge bclk) csr_arprot_q<=csr_arprot;
 reg  csr_arvalid_q;
 always @(posedge bclk) csr_arvalid_q<=csr_arvalid;
 reg  csr_arready_q;
 wire  csr_arready_d;
 always @(posedge bclk) csr_arready_q<=csr_arready_d;
 assign csr_arready=csr_arready_q;
 reg [31:0] csr_rdata_q;
 wire [31:0] csr_rdata_d;
 always @(posedge bclk) csr_rdata_q<=csr_rdata_d;
 assign csr_rdata=csr_rdata_q;
 reg [1:0] csr_rresp_q;
 wire [1:0] csr_rresp_d;
 always @(posedge bclk) csr_rresp_q<=csr_rresp_d;
 assign csr_rresp=csr_rresp_q;
 reg  csr_rvalid_q;
 wire  csr_rvalid_d;
 always @(posedge bclk) csr_rvalid_q<=csr_rvalid_d;
 assign csr_rvalid=csr_rvalid_q;
 reg  csr_rready_q;
 always @(posedge bclk) csr_rready_q<=csr_rready;
 reg  optical_ready_q;
 always @(posedge bclk) optical_ready_q<=optical_ready;
 reg  optical_fault_q;
 always @(posedge bclk) optical_fault_q<=optical_fault;
 reg  app_tx_valid_q;
 wire  app_tx_valid_d;
 always @(posedge bclk) app_tx_valid_q<=app_tx_valid_d;
 assign app_tx_valid=app_tx_valid_q;
 reg  app_tx_ready_q;
 always @(posedge bclk) app_tx_ready_q<=app_tx_ready;
 reg [383:0] app_tx_data_q;
 wire [383:0] app_tx_data_d;
 always @(posedge bclk) app_tx_data_q<=app_tx_data_d;
 assign app_tx_data=app_tx_data_q;
 reg [47:0] app_tx_keep_q;
 wire [47:0] app_tx_keep_d;
 always @(posedge bclk) app_tx_keep_q<=app_tx_keep_d;
 assign app_tx_keep=app_tx_keep_q;
 reg  app_tx_last_q;
 wire  app_tx_last_d;
 always @(posedge bclk) app_tx_last_q<=app_tx_last_d;
 assign app_tx_last=app_tx_last_q;
 reg  app_rx_valid_q;
 always @(posedge bclk) app_rx_valid_q<=app_rx_valid;
 reg  app_rx_ready_q;
 wire  app_rx_ready_d;
 always @(posedge bclk) app_rx_ready_q<=app_rx_ready_d;
 assign app_rx_ready=app_rx_ready_q;
 reg [383:0] app_rx_data_q;
 always @(posedge bclk) app_rx_data_q<=app_rx_data;
 reg [47:0] app_rx_keep_q;
 always @(posedge bclk) app_rx_keep_q<=app_rx_keep;
 reg  app_rx_last_q;
 always @(posedge bclk) app_rx_last_q<=app_rx_last;
 reg [3:0] txmem_arid_q;
 wire [3:0] txmem_arid_d;
 always @(posedge bclk) txmem_arid_q<=txmem_arid_d;
 assign txmem_arid=txmem_arid_q;
 reg [63:0] txmem_araddr_q;
 wire [63:0] txmem_araddr_d;
 always @(posedge bclk) txmem_araddr_q<=txmem_araddr_d;
 assign txmem_araddr=txmem_araddr_q;
 reg [7:0] txmem_arlen_q;
 wire [7:0] txmem_arlen_d;
 always @(posedge bclk) txmem_arlen_q<=txmem_arlen_d;
 assign txmem_arlen=txmem_arlen_q;
 reg [2:0] txmem_arsize_q;
 wire [2:0] txmem_arsize_d;
 always @(posedge bclk) txmem_arsize_q<=txmem_arsize_d;
 assign txmem_arsize=txmem_arsize_q;
 reg [1:0] txmem_arburst_q;
 wire [1:0] txmem_arburst_d;
 always @(posedge bclk) txmem_arburst_q<=txmem_arburst_d;
 assign txmem_arburst=txmem_arburst_q;
 reg  txmem_arlock_q;
 wire  txmem_arlock_d;
 always @(posedge bclk) txmem_arlock_q<=txmem_arlock_d;
 assign txmem_arlock=txmem_arlock_q;
 reg [3:0] txmem_arcache_q;
 wire [3:0] txmem_arcache_d;
 always @(posedge bclk) txmem_arcache_q<=txmem_arcache_d;
 assign txmem_arcache=txmem_arcache_q;
 reg [2:0] txmem_arprot_q;
 wire [2:0] txmem_arprot_d;
 always @(posedge bclk) txmem_arprot_q<=txmem_arprot_d;
 assign txmem_arprot=txmem_arprot_q;
 reg  txmem_arvalid_q;
 wire  txmem_arvalid_d;
 always @(posedge bclk) txmem_arvalid_q<=txmem_arvalid_d;
 assign txmem_arvalid=txmem_arvalid_q;
 reg  txmem_arready_q;
 always @(posedge bclk) txmem_arready_q<=txmem_arready;
 reg [3:0] txmem_rid_q;
 always @(posedge bclk) txmem_rid_q<=txmem_rid;
 reg [511:0] txmem_rdata_q;
 always @(posedge bclk) txmem_rdata_q<=txmem_rdata;
 reg [1:0] txmem_rresp_q;
 always @(posedge bclk) txmem_rresp_q<=txmem_rresp;
 reg  txmem_rlast_q;
 always @(posedge bclk) txmem_rlast_q<=txmem_rlast;
 reg  txmem_rvalid_q;
 always @(posedge bclk) txmem_rvalid_q<=txmem_rvalid;
 reg  txmem_rready_q;
 wire  txmem_rready_d;
 always @(posedge bclk) txmem_rready_q<=txmem_rready_d;
 assign txmem_rready=txmem_rready_q;
 reg [3:0] rxmem_awid_q;
 wire [3:0] rxmem_awid_d;
 always @(posedge bclk) rxmem_awid_q<=rxmem_awid_d;
 assign rxmem_awid=rxmem_awid_q;
 reg [63:0] rxmem_awaddr_q;
 wire [63:0] rxmem_awaddr_d;
 always @(posedge bclk) rxmem_awaddr_q<=rxmem_awaddr_d;
 assign rxmem_awaddr=rxmem_awaddr_q;
 reg [7:0] rxmem_awlen_q;
 wire [7:0] rxmem_awlen_d;
 always @(posedge bclk) rxmem_awlen_q<=rxmem_awlen_d;
 assign rxmem_awlen=rxmem_awlen_q;
 reg [2:0] rxmem_awsize_q;
 wire [2:0] rxmem_awsize_d;
 always @(posedge bclk) rxmem_awsize_q<=rxmem_awsize_d;
 assign rxmem_awsize=rxmem_awsize_q;
 reg [1:0] rxmem_awburst_q;
 wire [1:0] rxmem_awburst_d;
 always @(posedge bclk) rxmem_awburst_q<=rxmem_awburst_d;
 assign rxmem_awburst=rxmem_awburst_q;
 reg  rxmem_awlock_q;
 wire  rxmem_awlock_d;
 always @(posedge bclk) rxmem_awlock_q<=rxmem_awlock_d;
 assign rxmem_awlock=rxmem_awlock_q;
 reg [3:0] rxmem_awcache_q;
 wire [3:0] rxmem_awcache_d;
 always @(posedge bclk) rxmem_awcache_q<=rxmem_awcache_d;
 assign rxmem_awcache=rxmem_awcache_q;
 reg [2:0] rxmem_awprot_q;
 wire [2:0] rxmem_awprot_d;
 always @(posedge bclk) rxmem_awprot_q<=rxmem_awprot_d;
 assign rxmem_awprot=rxmem_awprot_q;
 reg  rxmem_awvalid_q;
 wire  rxmem_awvalid_d;
 always @(posedge bclk) rxmem_awvalid_q<=rxmem_awvalid_d;
 assign rxmem_awvalid=rxmem_awvalid_q;
 reg  rxmem_awready_q;
 always @(posedge bclk) rxmem_awready_q<=rxmem_awready;
 reg [511:0] rxmem_wdata_q;
 wire [511:0] rxmem_wdata_d;
 always @(posedge bclk) rxmem_wdata_q<=rxmem_wdata_d;
 assign rxmem_wdata=rxmem_wdata_q;
 reg [63:0] rxmem_wstrb_q;
 wire [63:0] rxmem_wstrb_d;
 always @(posedge bclk) rxmem_wstrb_q<=rxmem_wstrb_d;
 assign rxmem_wstrb=rxmem_wstrb_q;
 reg  rxmem_wlast_q;
 wire  rxmem_wlast_d;
 always @(posedge bclk) rxmem_wlast_q<=rxmem_wlast_d;
 assign rxmem_wlast=rxmem_wlast_q;
 reg  rxmem_wvalid_q;
 wire  rxmem_wvalid_d;
 always @(posedge bclk) rxmem_wvalid_q<=rxmem_wvalid_d;
 assign rxmem_wvalid=rxmem_wvalid_q;
 reg  rxmem_wready_q;
 always @(posedge bclk) rxmem_wready_q<=rxmem_wready;
 reg [3:0] rxmem_bid_q;
 always @(posedge bclk) rxmem_bid_q<=rxmem_bid;
 reg [1:0] rxmem_bresp_q;
 always @(posedge bclk) rxmem_bresp_q<=rxmem_bresp;
 reg  rxmem_bvalid_q;
 always @(posedge bclk) rxmem_bvalid_q<=rxmem_bvalid;
 reg  rxmem_bready_q;
 wire  rxmem_bready_d;
 always @(posedge bclk) rxmem_bready_q<=rxmem_bready_d;
 assign rxmem_bready=rxmem_bready_q;
 reg [3:0] rxmem_arid_q;
 wire [3:0] rxmem_arid_d;
 always @(posedge bclk) rxmem_arid_q<=rxmem_arid_d;
 assign rxmem_arid=rxmem_arid_q;
 reg [63:0] rxmem_araddr_q;
 wire [63:0] rxmem_araddr_d;
 always @(posedge bclk) rxmem_araddr_q<=rxmem_araddr_d;
 assign rxmem_araddr=rxmem_araddr_q;
 reg [7:0] rxmem_arlen_q;
 wire [7:0] rxmem_arlen_d;
 always @(posedge bclk) rxmem_arlen_q<=rxmem_arlen_d;
 assign rxmem_arlen=rxmem_arlen_q;
 reg [2:0] rxmem_arsize_q;
 wire [2:0] rxmem_arsize_d;
 always @(posedge bclk) rxmem_arsize_q<=rxmem_arsize_d;
 assign rxmem_arsize=rxmem_arsize_q;
 reg [1:0] rxmem_arburst_q;
 wire [1:0] rxmem_arburst_d;
 always @(posedge bclk) rxmem_arburst_q<=rxmem_arburst_d;
 assign rxmem_arburst=rxmem_arburst_q;
 reg  rxmem_arlock_q;
 wire  rxmem_arlock_d;
 always @(posedge bclk) rxmem_arlock_q<=rxmem_arlock_d;
 assign rxmem_arlock=rxmem_arlock_q;
 reg [3:0] rxmem_arcache_q;
 wire [3:0] rxmem_arcache_d;
 always @(posedge bclk) rxmem_arcache_q<=rxmem_arcache_d;
 assign rxmem_arcache=rxmem_arcache_q;
 reg [2:0] rxmem_arprot_q;
 wire [2:0] rxmem_arprot_d;
 always @(posedge bclk) rxmem_arprot_q<=rxmem_arprot_d;
 assign rxmem_arprot=rxmem_arprot_q;
 reg  rxmem_arvalid_q;
 wire  rxmem_arvalid_d;
 always @(posedge bclk) rxmem_arvalid_q<=rxmem_arvalid_d;
 assign rxmem_arvalid=rxmem_arvalid_q;
 reg  rxmem_arready_q;
 always @(posedge bclk) rxmem_arready_q<=rxmem_arready;
 reg [3:0] rxmem_rid_q;
 always @(posedge bclk) rxmem_rid_q<=rxmem_rid;
 reg [511:0] rxmem_rdata_q;
 always @(posedge bclk) rxmem_rdata_q<=rxmem_rdata;
 reg [1:0] rxmem_rresp_q;
 always @(posedge bclk) rxmem_rresp_q<=rxmem_rresp;
 reg  rxmem_rlast_q;
 always @(posedge bclk) rxmem_rlast_q<=rxmem_rlast;
 reg  rxmem_rvalid_q;
 always @(posedge bclk) rxmem_rvalid_q<=rxmem_rvalid;
 reg  rxmem_rready_q;
 wire  rxmem_rready_d;
 always @(posedge bclk) rxmem_rready_q<=rxmem_rready_d;
 assign rxmem_rready=rxmem_rready_q;
 ualink_optical_dma #(.BUILD_ID(64'h1020304050607080)) dut(
.clk(bclk),
.rst(rst_q),
.csr_awaddr(csr_awaddr_q),
.csr_awprot(csr_awprot_q),
.csr_awvalid(csr_awvalid_q),
.csr_awready(csr_awready_d),
.csr_wdata(csr_wdata_q),
.csr_wstrb(csr_wstrb_q),
.csr_wvalid(csr_wvalid_q),
.csr_wready(csr_wready_d),
.csr_bresp(csr_bresp_d),
.csr_bvalid(csr_bvalid_d),
.csr_bready(csr_bready_q),
.csr_araddr(csr_araddr_q),
.csr_arprot(csr_arprot_q),
.csr_arvalid(csr_arvalid_q),
.csr_arready(csr_arready_d),
.csr_rdata(csr_rdata_d),
.csr_rresp(csr_rresp_d),
.csr_rvalid(csr_rvalid_d),
.csr_rready(csr_rready_q),
.optical_ready(optical_ready_q),
.optical_fault(optical_fault_q),
.app_tx_valid(app_tx_valid_d),
.app_tx_ready(app_tx_ready_q),
.app_tx_data(app_tx_data_d),
.app_tx_keep(app_tx_keep_d),
.app_tx_last(app_tx_last_d),
.app_rx_valid(app_rx_valid_q),
.app_rx_ready(app_rx_ready_d),
.app_rx_data(app_rx_data_q),
.app_rx_keep(app_rx_keep_q),
.app_rx_last(app_rx_last_q),
.txmem_arid(txmem_arid_d),
.txmem_araddr(txmem_araddr_d),
.txmem_arlen(txmem_arlen_d),
.txmem_arsize(txmem_arsize_d),
.txmem_arburst(txmem_arburst_d),
.txmem_arlock(txmem_arlock_d),
.txmem_arcache(txmem_arcache_d),
.txmem_arprot(txmem_arprot_d),
.txmem_arvalid(txmem_arvalid_d),
.txmem_arready(txmem_arready_q),
.txmem_rid(txmem_rid_q),
.txmem_rdata(txmem_rdata_q),
.txmem_rresp(txmem_rresp_q),
.txmem_rlast(txmem_rlast_q),
.txmem_rvalid(txmem_rvalid_q),
.txmem_rready(txmem_rready_d),
.rxmem_awid(rxmem_awid_d),
.rxmem_awaddr(rxmem_awaddr_d),
.rxmem_awlen(rxmem_awlen_d),
.rxmem_awsize(rxmem_awsize_d),
.rxmem_awburst(rxmem_awburst_d),
.rxmem_awlock(rxmem_awlock_d),
.rxmem_awcache(rxmem_awcache_d),
.rxmem_awprot(rxmem_awprot_d),
.rxmem_awvalid(rxmem_awvalid_d),
.rxmem_awready(rxmem_awready_q),
.rxmem_wdata(rxmem_wdata_d),
.rxmem_wstrb(rxmem_wstrb_d),
.rxmem_wlast(rxmem_wlast_d),
.rxmem_wvalid(rxmem_wvalid_d),
.rxmem_wready(rxmem_wready_q),
.rxmem_bid(rxmem_bid_q),
.rxmem_bresp(rxmem_bresp_q),
.rxmem_bvalid(rxmem_bvalid_q),
.rxmem_bready(rxmem_bready_d),
.rxmem_arid(rxmem_arid_d),
.rxmem_araddr(rxmem_araddr_d),
.rxmem_arlen(rxmem_arlen_d),
.rxmem_arsize(rxmem_arsize_d),
.rxmem_arburst(rxmem_arburst_d),
.rxmem_arlock(rxmem_arlock_d),
.rxmem_arcache(rxmem_arcache_d),
.rxmem_arprot(rxmem_arprot_d),
.rxmem_arvalid(rxmem_arvalid_d),
.rxmem_arready(rxmem_arready_q),
.rxmem_rid(rxmem_rid_q),
.rxmem_rdata(rxmem_rdata_q),
.rxmem_rresp(rxmem_rresp_q),
.rxmem_rlast(rxmem_rlast_q),
.rxmem_rvalid(rxmem_rvalid_q),
.rxmem_rready(rxmem_rready_d));
endmodule
