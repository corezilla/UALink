`timescale 1ns/1ps
// HIFM management/DDR diagnostic binding. Not the job ABI or UALink Core.
module hifm_control_probe #(parameter [63:0] BUILD_ID=64'hC2800001)(
 (* X_INTERFACE_INFO="xilinx.com:signal:clock:1.0 CLK CLK", X_INTERFACE_PARAMETER="ASSOCIATED_BUSIF csr:mem, ASSOCIATED_RESET rst_n, FREQ_HZ 100000000" *)
 input wire clk,
 (* X_INTERFACE_INFO="xilinx.com:signal:reset:1.0 RST_N RST", X_INTERFACE_PARAMETER="POLARITY ACTIVE_LOW" *)
 input wire rst_n,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWADDR" *)
 input wire [11:0] csr_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWPROT" *)
 input wire [2:0] csr_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWVALID" *)
 input wire csr_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr AWREADY" *)
 output wire csr_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WDATA" *)
 input wire [31:0] csr_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WSTRB" *)
 input wire [3:0] csr_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WVALID" *)
 input wire csr_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr WREADY" *)
 output wire csr_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr BRESP" *)
 output wire [1:0] csr_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr BVALID" *)
 output wire csr_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr BREADY" *)
 input wire csr_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12" *)
 input wire [11:0] csr_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARPROT" *)
 input wire [2:0] csr_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARVALID" *)
 input wire csr_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr ARREADY" *)
 output wire csr_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RDATA" *)
 output wire [31:0] csr_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RRESP" *)
 output wire [1:0] csr_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RVALID" *)
 output wire csr_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 csr RREADY" *)
 input wire csr_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARID" *)
 output wire [3:0] mem_arid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4, READ_WRITE_MODE READ_ONLY, DATA_WIDTH 512, ADDR_WIDTH 64, ID_WIDTH 4, MAX_BURST_LENGTH 8" *)
 output wire [63:0] mem_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARLEN" *)
 output wire [7:0] mem_arlen,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARSIZE" *)
 output wire [2:0] mem_arsize,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARBURST" *)
 output wire [1:0] mem_arburst,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARLOCK" *)
 output wire mem_arlock,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARCACHE" *)
 output wire [3:0] mem_arcache,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARPROT" *)
 output wire [2:0] mem_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARVALID" *)
 output wire mem_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem ARREADY" *)
 input wire mem_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem RID" *)
 input wire [3:0] mem_rid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem RDATA" *)
 input wire [511:0] mem_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem RRESP" *)
 input wire [1:0] mem_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem RLAST" *)
 input wire mem_rlast,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem RVALID" *)
 input wire mem_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mem RREADY" *)
 output wire mem_rready
);
 wire clock;BUFG buf_clk(.I(clk),.O(clock));
 reg rst_n_q;
 always @(posedge clock)rst_n_q<=rst_n;
 reg [11:0] csr_awaddr_q;
 always @(posedge clock)csr_awaddr_q<=csr_awaddr;
 reg [2:0] csr_awprot_q;
 always @(posedge clock)csr_awprot_q<=csr_awprot;
 reg csr_awvalid_q;
 always @(posedge clock)csr_awvalid_q<=csr_awvalid;
 reg csr_awready_q;
 wire csr_awready_d;
 always @(posedge clock)csr_awready_q<=csr_awready_d;
 assign csr_awready=csr_awready_q;
 reg [31:0] csr_wdata_q;
 always @(posedge clock)csr_wdata_q<=csr_wdata;
 reg [3:0] csr_wstrb_q;
 always @(posedge clock)csr_wstrb_q<=csr_wstrb;
 reg csr_wvalid_q;
 always @(posedge clock)csr_wvalid_q<=csr_wvalid;
 reg csr_wready_q;
 wire csr_wready_d;
 always @(posedge clock)csr_wready_q<=csr_wready_d;
 assign csr_wready=csr_wready_q;
 reg [1:0] csr_bresp_q;
 wire [1:0] csr_bresp_d;
 always @(posedge clock)csr_bresp_q<=csr_bresp_d;
 assign csr_bresp=csr_bresp_q;
 reg csr_bvalid_q;
 wire csr_bvalid_d;
 always @(posedge clock)csr_bvalid_q<=csr_bvalid_d;
 assign csr_bvalid=csr_bvalid_q;
 reg csr_bready_q;
 always @(posedge clock)csr_bready_q<=csr_bready;
 reg [11:0] csr_araddr_q;
 always @(posedge clock)csr_araddr_q<=csr_araddr;
 reg [2:0] csr_arprot_q;
 always @(posedge clock)csr_arprot_q<=csr_arprot;
 reg csr_arvalid_q;
 always @(posedge clock)csr_arvalid_q<=csr_arvalid;
 reg csr_arready_q;
 wire csr_arready_d;
 always @(posedge clock)csr_arready_q<=csr_arready_d;
 assign csr_arready=csr_arready_q;
 reg [31:0] csr_rdata_q;
 wire [31:0] csr_rdata_d;
 always @(posedge clock)csr_rdata_q<=csr_rdata_d;
 assign csr_rdata=csr_rdata_q;
 reg [1:0] csr_rresp_q;
 wire [1:0] csr_rresp_d;
 always @(posedge clock)csr_rresp_q<=csr_rresp_d;
 assign csr_rresp=csr_rresp_q;
 reg csr_rvalid_q;
 wire csr_rvalid_d;
 always @(posedge clock)csr_rvalid_q<=csr_rvalid_d;
 assign csr_rvalid=csr_rvalid_q;
 reg csr_rready_q;
 always @(posedge clock)csr_rready_q<=csr_rready;
 reg [3:0] mem_arid_q;
 wire [3:0] mem_arid_d;
 always @(posedge clock)mem_arid_q<=mem_arid_d;
 assign mem_arid=mem_arid_q;
 reg [63:0] mem_araddr_q;
 wire [63:0] mem_araddr_d;
 always @(posedge clock)mem_araddr_q<=mem_araddr_d;
 assign mem_araddr=mem_araddr_q;
 reg [7:0] mem_arlen_q;
 wire [7:0] mem_arlen_d;
 always @(posedge clock)mem_arlen_q<=mem_arlen_d;
 assign mem_arlen=mem_arlen_q;
 reg [2:0] mem_arsize_q;
 wire [2:0] mem_arsize_d;
 always @(posedge clock)mem_arsize_q<=mem_arsize_d;
 assign mem_arsize=mem_arsize_q;
 reg [1:0] mem_arburst_q;
 wire [1:0] mem_arburst_d;
 always @(posedge clock)mem_arburst_q<=mem_arburst_d;
 assign mem_arburst=mem_arburst_q;
 reg mem_arlock_q;
 wire mem_arlock_d;
 always @(posedge clock)mem_arlock_q<=mem_arlock_d;
 assign mem_arlock=mem_arlock_q;
 reg [3:0] mem_arcache_q;
 wire [3:0] mem_arcache_d;
 always @(posedge clock)mem_arcache_q<=mem_arcache_d;
 assign mem_arcache=mem_arcache_q;
 reg [2:0] mem_arprot_q;
 wire [2:0] mem_arprot_d;
 always @(posedge clock)mem_arprot_q<=mem_arprot_d;
 assign mem_arprot=mem_arprot_q;
 reg mem_arvalid_q;
 wire mem_arvalid_d;
 always @(posedge clock)mem_arvalid_q<=mem_arvalid_d;
 assign mem_arvalid=mem_arvalid_q;
 reg mem_arready_q;
 always @(posedge clock)mem_arready_q<=mem_arready;
 reg [3:0] mem_rid_q;
 always @(posedge clock)mem_rid_q<=mem_rid;
 reg [511:0] mem_rdata_q;
 always @(posedge clock)mem_rdata_q<=mem_rdata;
 reg [1:0] mem_rresp_q;
 always @(posedge clock)mem_rresp_q<=mem_rresp;
 reg mem_rlast_q;
 always @(posedge clock)mem_rlast_q<=mem_rlast;
 reg mem_rvalid_q;
 always @(posedge clock)mem_rvalid_q<=mem_rvalid;
 reg mem_rready_q;
 wire mem_rready_d;
 always @(posedge clock)mem_rready_q<=mem_rready_d;
 assign mem_rready=mem_rready_q;
 ualink_hifm_control #(.BUILD_ID(BUILD_ID)) dut(
 .clk(clock),
 .rst_n(rst_n_q),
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
 .mem_arid(mem_arid_d),
 .mem_araddr(mem_araddr_d),
 .mem_arlen(mem_arlen_d),
 .mem_arsize(mem_arsize_d),
 .mem_arburst(mem_arburst_d),
 .mem_arlock(mem_arlock_d),
 .mem_arcache(mem_arcache_d),
 .mem_arprot(mem_arprot_d),
 .mem_arvalid(mem_arvalid_d),
 .mem_arready(mem_arready_q),
 .mem_rid(mem_rid_q),
 .mem_rdata(mem_rdata_q),
 .mem_rresp(mem_rresp_q),
 .mem_rlast(mem_rlast_q),
 .mem_rvalid(mem_rvalid_q),
 .mem_rready(mem_rready_d)
 );
endmodule
