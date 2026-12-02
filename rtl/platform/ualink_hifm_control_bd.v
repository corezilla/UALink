`timescale 1ns/1ps
// HIFM management/DDR diagnostic binding. Not the job ABI or UALink Core.
module ualink_hifm_control_bd #(parameter [31:0] BUILD_ID_LO=0,parameter [31:0] BUILD_ID_HI=0)(
 (* X_INTERFACE_INFO="xilinx.com:signal:clock:1.0 CLK CLK", X_INTERFACE_PARAMETER="ASSOCIATED_BUSIF csr:mem, ASSOCIATED_RESET rst_n" *)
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
 ualink_hifm_control #(.BUILD_ID({BUILD_ID_HI,BUILD_ID_LO})) control(
 .clk(clk),
 .rst_n(rst_n),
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
 .mem_arid(mem_arid),
 .mem_araddr(mem_araddr),
 .mem_arlen(mem_arlen),
 .mem_arsize(mem_arsize),
 .mem_arburst(mem_arburst),
 .mem_arlock(mem_arlock),
 .mem_arcache(mem_arcache),
 .mem_arprot(mem_arprot),
 .mem_arvalid(mem_arvalid),
 .mem_arready(mem_arready),
 .mem_rid(mem_rid),
 .mem_rdata(mem_rdata),
 .mem_rresp(mem_rresp),
 .mem_rlast(mem_rlast),
 .mem_rvalid(mem_rvalid),
 .mem_rready(mem_rready)
 );
endmodule
