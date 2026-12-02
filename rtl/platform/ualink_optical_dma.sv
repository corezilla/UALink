`timescale 1ns/1ps
// C33 engineering DMA bank. Synchronous reset only; no local fault recovery.
module ualink_optical_dma #(
 parameter [63:0] BUILD_ID=0,
 parameter [63:0] TX_BASE=64'h9fc000000,RX_BASE=64'h9fe000000,BUF_BYTES=64'h2000000
)(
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
 wire [11:0] a_awaddr;
 wire [2:0] a_awprot;
 wire a_awvalid;
 wire a_awready;
 wire [31:0] a_wdata;
 wire [3:0] a_wstrb;
 wire a_wvalid;
 wire a_wready;
 wire [1:0] a_bresp;
 wire a_bvalid;
 wire a_bready;
 wire [11:0] a_araddr;
 wire [2:0] a_arprot;
 wire a_arvalid;
 wire a_arready;
 wire [31:0] a_rdata;
 wire [1:0] a_rresp;
 wire a_rvalid;
 wire a_rready;
 axil_register #(.DATA_WIDTH(32),.ADDR_WIDTH(12),.AW_REG_TYPE(2),.W_REG_TYPE(2),.B_REG_TYPE(2),.AR_REG_TYPE(2),.R_REG_TYPE(2)) boundary(
 .clk(clk),.rst(rst),
 .s_axil_awaddr(csr_awaddr),.m_axil_awaddr(a_awaddr),
 .s_axil_awprot(csr_awprot),.m_axil_awprot(a_awprot),
 .s_axil_awvalid(csr_awvalid),.m_axil_awvalid(a_awvalid),
 .s_axil_awready(csr_awready),.m_axil_awready(a_awready),
 .s_axil_wdata(csr_wdata),.m_axil_wdata(a_wdata),
 .s_axil_wstrb(csr_wstrb),.m_axil_wstrb(a_wstrb),
 .s_axil_wvalid(csr_wvalid),.m_axil_wvalid(a_wvalid),
 .s_axil_wready(csr_wready),.m_axil_wready(a_wready),
 .s_axil_bresp(csr_bresp),.m_axil_bresp(a_bresp),
 .s_axil_bvalid(csr_bvalid),.m_axil_bvalid(a_bvalid),
 .s_axil_bready(csr_bready),.m_axil_bready(a_bready),
 .s_axil_araddr(csr_araddr),.m_axil_araddr(a_araddr),
 .s_axil_arprot(csr_arprot),.m_axil_arprot(a_arprot),
 .s_axil_arvalid(csr_arvalid),.m_axil_arvalid(a_arvalid),
 .s_axil_arready(csr_arready),.m_axil_arready(a_arready),
 .s_axil_rdata(csr_rdata),.m_axil_rdata(a_rdata),
 .s_axil_rresp(csr_rresp),.m_axil_rresp(a_rresp),
 .s_axil_rvalid(csr_rvalid),.m_axil_rvalid(a_rvalid),
 .s_axil_rready(csr_rready),.m_axil_rready(a_rready)
 );
 reg [63:0] tx_offset,rx_offset;
 reg [10:0] tx_bytes,rx_bytes;
 reg [7:0] tx_tag,rx_tag;
 wire tx_ready,rx_ready,tx_result,rx_result,tx_unknown,rx_unknown;
 wire tx_busy,rx_busy,tx_fault,rx_fault,tx_owned,rx_owned;
 wire [3:0] tx_error,rx_error,tx_source_error;
 wire [7:0] tx_result_tag,rx_result_tag;
 wire [10:0] rx_result_bytes;
 wire [31:0] rx_wbytes;wire [15:0] rx_bursts;wire rx_aw_pending;
 wire tx_config=!tx_busy && !tx_result && !tx_fault;
 wire rx_config=!rx_busy && !rx_result && !rx_fault;
 reg write_rejected;
 reg [31:0] tx_go_count,rx_go_count,tx_tail_count,rx_tail_count;
 reg bvalid,rvalid;reg [1:0] bresp,rresp;reg [31:0] rdata;
 assign a_awready=!rst && a_wvalid && !bvalid;
 assign a_wready=!rst && a_awvalid && !bvalid;
 assign a_bvalid=bvalid;assign a_bresp=bresp;
 assign a_arready=!rst && !rvalid;
 assign a_rvalid=rvalid;assign a_rdata=rdata;assign a_rresp=rresp;
 wire write_fire=a_awvalid && a_awready;
 wire command_word=write_fire && a_wstrb==4'hf;
 wire tx_go=command_word && a_awaddr==12'h020 && a_wdata==1 && tx_config && tx_ready && optical_ready && !optical_fault;
 wire rx_go=command_word && a_awaddr==12'h060 && a_wdata==1 && rx_config && rx_ready && optical_ready && !optical_fault;
 wire tx_consume=command_word && a_awaddr==12'h020 && a_wdata==2 && tx_result;
 wire rx_consume=command_word && a_awaddr==12'h060 && a_wdata==2 && rx_result;
 wire [31:0] status={13'b0,rx_aw_pending,rx_ready,tx_ready,(app_rx_valid && !app_rx_ready),app_tx_valid,
 write_rejected,app_rx_valid,rx_config,rx_owned,rx_fault,rx_result,rx_busy,
 tx_config,tx_owned,tx_fault,tx_result,tx_busy,optical_fault,optical_ready};
 wire [31:0] tx_result_word={15'b0,tx_result,tx_result_tag,3'b0,tx_unknown,tx_error};
 wire [31:0] rx_result_word={15'b0,rx_result,rx_result_tag,3'b0,rx_unknown,rx_error};
 ualink_optical_ddr_tx tx_engine(
 .clk(clk),
 .rst(rst),
 .lease_valid(1'b1),
 .lease_base(TX_BASE),
 .lease_bytes(BUF_BYTES),
 .frame_valid(tx_go),
 .frame_ready(tx_ready),
 .frame_offset(tx_offset),
 .frame_bytes(tx_bytes),
 .frame_tag(tx_tag),
 .app_qualified(optical_ready),
 .app_fault(optical_fault),
 .app_valid(app_tx_valid),
 .app_ready(app_tx_ready),
 .app_data(app_tx_data),
 .app_keep(app_tx_keep),
 .app_last(app_tx_last),
 .result_valid(tx_result),
 .result_ready(tx_consume),
 .result_error(tx_error),
 .result_unknown(tx_unknown),
 .result_tag(tx_result_tag),
 .busy(tx_busy),
 .source_owned(tx_owned),
 .fault(tx_fault),
 .source_error(tx_source_error),
 .arid(txmem_arid),
 .araddr(txmem_araddr),
 .arlen(txmem_arlen),
 .arsize(txmem_arsize),
 .arburst(txmem_arburst),
 .arlock(txmem_arlock),
 .arcache(txmem_arcache),
 .arprot(txmem_arprot),
 .arvalid(txmem_arvalid),
 .arready(txmem_arready),
 .rid(txmem_rid),
 .rdata(txmem_rdata),
 .rresp(txmem_rresp),
 .rlast(txmem_rlast),
 .rvalid(txmem_rvalid),
 .rready(txmem_rready));
 ualink_optical_ddr_rx rx_engine(
 .clk(clk),
 .rst(rst),
 .lease_valid(1'b1),
 .lease_base(RX_BASE),
 .lease_bytes(BUF_BYTES),
 .capture_valid(rx_go),
 .capture_ready(rx_ready),
 .capture_offset(rx_offset),
 .capture_bytes(rx_bytes),
 .capture_tag(rx_tag),
 .app_qualified(optical_ready),
 .app_fault(optical_fault),
 .app_valid(app_rx_valid),
 .app_ready(app_rx_ready),
 .app_data(app_rx_data),
 .app_keep(app_rx_keep),
 .app_last(app_rx_last),
 .result_valid(rx_result),
 .result_ready(rx_consume),
 .result_error(rx_error),
 .result_unknown(rx_unknown),
 .result_tag(rx_result_tag),
 .busy(rx_busy),
 .ddr_owned(rx_owned),
 .fault(rx_fault),
 .result_bytes(rx_result_bytes),
 .w_accepted_bytes(rx_wbytes),
 .bursts_retired(rx_bursts),
 .aw_pending(rx_aw_pending),
 .awid(rxmem_awid),
 .awaddr(rxmem_awaddr),
 .awlen(rxmem_awlen),
 .awsize(rxmem_awsize),
 .awburst(rxmem_awburst),
 .awlock(rxmem_awlock),
 .awcache(rxmem_awcache),
 .awprot(rxmem_awprot),
 .awvalid(rxmem_awvalid),
 .awready(rxmem_awready),
 .wdata(rxmem_wdata),
 .wstrb(rxmem_wstrb),
 .wlast(rxmem_wlast),
 .wvalid(rxmem_wvalid),
 .wready(rxmem_wready),
 .bid(rxmem_bid),
 .bresp(rxmem_bresp),
 .bvalid(rxmem_bvalid),
 .bready(rxmem_bready),
 .arid(rxmem_arid),
 .araddr(rxmem_araddr),
 .arlen(rxmem_arlen),
 .arsize(rxmem_arsize),
 .arburst(rxmem_arburst),
 .arlock(rxmem_arlock),
 .arcache(rxmem_arcache),
 .arprot(rxmem_arprot),
 .arvalid(rxmem_arvalid),
 .arready(rxmem_arready),
 .rid(rxmem_rid),
 .rdata(rxmem_rdata),
 .rresp(rxmem_rresp),
 .rlast(rxmem_rlast),
 .rvalid(rxmem_rvalid),
 .rready(rxmem_rready));
 reg [1:0] write_response;
 always @* begin
  write_response=0;
  if(a_awaddr[1:0]!=0)write_response=3;
  else if(a_wstrb!=0)begin
   case(a_awaddr)
    12'h010,12'h014:if(a_wstrb!=15 || !tx_config)write_response=2;
    12'h018:if(a_wstrb!=15 || !tx_config || a_wdata>2047)write_response=2;
    12'h01c:if(a_wstrb!=15 || !tx_config || a_wdata>255)write_response=2;
    12'h050,12'h054:if(a_wstrb!=15 || !rx_config)write_response=2;
    12'h058:if(a_wstrb!=15 || !rx_config || a_wdata>2047)write_response=2;
    12'h05c:if(a_wstrb!=15 || !rx_config || a_wdata>255)write_response=2;
    12'h020:if(!tx_go && !tx_consume)write_response=2;
    12'h060:if(!rx_go && !rx_consume)write_response=2;
    12'h000,12'h004,12'h008,12'h00c,12'h024,12'h028,12'h02c,12'h030,
    12'h064,12'h068,12'h06c,12'h070,12'h074,12'h078,12'h07c,
    12'h080,12'h084,12'h088,12'h08c,12'h090,12'h094,12'h098,12'h09c:write_response=2;
    default:write_response=3;
   endcase
  end
 end
 always @(posedge clk)begin
  if(rst)begin
   tx_offset<=0;rx_offset<=0;tx_bytes<=60;rx_bytes<=60;tx_tag<=0;rx_tag<=0;
   bvalid<=0;rvalid<=0;bresp<=0;rresp<=0;rdata<=0;write_rejected<=0;
   tx_go_count<=0;rx_go_count<=0;tx_tail_count<=0;rx_tail_count<=0;
  end else begin
   if(tx_go && tx_go_count!=32'hffffffff)tx_go_count<=tx_go_count+1'b1;
   if(rx_go && rx_go_count!=32'hffffffff)rx_go_count<=rx_go_count+1'b1;
   if(app_tx_valid && app_tx_ready && app_tx_last && tx_tail_count!=32'hffffffff)tx_tail_count<=tx_tail_count+1'b1;
   if(app_rx_valid && app_rx_ready && app_rx_last && rx_tail_count!=32'hffffffff)rx_tail_count<=rx_tail_count+1'b1;
   if(bvalid && a_bready)bvalid<=0;
   if(rvalid && a_rready)rvalid<=0;
   if(write_fire)begin
    bvalid<=1;bresp<=write_response;
    if(write_response!=0)write_rejected<=1;
    if(write_response==0 && a_wstrb!=0)case(a_awaddr)
     12'h010:tx_offset[31:0]<=a_wdata;12'h014:tx_offset[63:32]<=a_wdata;
     12'h018:tx_bytes<=a_wdata[10:0];12'h01c:tx_tag<=a_wdata[7:0];
     12'h050:rx_offset[31:0]<=a_wdata;12'h054:rx_offset[63:32]<=a_wdata;
     12'h058:rx_bytes<=a_wdata[10:0];12'h05c:rx_tag<=a_wdata[7:0];
     default:begin end
    endcase
   end
   if(a_arvalid && a_arready)begin
    rvalid<=1;rresp<=0;rdata<=0;
    if(a_araddr[1:0]!=0)rresp<=3;
    else case(a_araddr)
     12'h000:rdata<=32'h55444d41;12'h004:rdata<=1;12'h008:rdata<=3;12'h00c:rdata<=status;
     12'h010:rdata<=tx_offset[31:0];12'h014:rdata<=tx_offset[63:32];
     12'h018:rdata<={21'b0,tx_bytes};12'h01c:rdata<={24'b0,tx_tag};12'h020:rdata<=0;
     12'h024:rdata<=tx_result_word;12'h028:rdata<=tx_go_count;12'h02c:rdata<=tx_tail_count;12'h030:rdata<={28'b0,tx_source_error};
     12'h050:rdata<=rx_offset[31:0];12'h054:rdata<=rx_offset[63:32];
     12'h058:rdata<={21'b0,rx_bytes};12'h05c:rdata<={24'b0,rx_tag};12'h060:rdata<=0;
     12'h064:rdata<=rx_result_word;12'h068:rdata<=rx_go_count;12'h06c:rdata<=rx_tail_count;
     12'h070:rdata<={21'b0,rx_result_bytes};12'h074:rdata<=rx_wbytes;12'h078:rdata<={16'b0,rx_bursts};12'h07c:rdata<={31'b0,rx_aw_pending};
     12'h080:rdata<=TX_BASE[31:0];12'h084:rdata<=TX_BASE[63:32];12'h088:rdata<=RX_BASE[31:0];12'h08c:rdata<=RX_BASE[63:32];
     12'h090:rdata<=BUF_BYTES[31:0];12'h094:rdata<=BUF_BYTES[63:32];12'h098:rdata<=BUILD_ID[31:0];12'h09c:rdata<=BUILD_ID[63:32];
     default:rresp<=3;
    endcase
   end
  end
 end
 // synthesis translate_off
 initial begin
  if(BUILD_ID==0 || BUF_BYTES==0 || |TX_BASE[5:0] || |RX_BASE[5:0] || |BUF_BYTES[5:0] ||
   TX_BASE>64'hffffffffffffffff-BUF_BYTES || RX_BASE>64'hffffffffffffffff-BUF_BYTES ||
   !(TX_BASE+BUF_BYTES<=RX_BASE || RX_BASE+BUF_BYTES<=TX_BASE))$fatal(1,"invalid explicit UDMA build/lease partition");
 end
 // synthesis translate_on
 wire unused=^{a_awprot,a_arprot};
endmodule
