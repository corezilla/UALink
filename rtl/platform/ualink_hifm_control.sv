`timescale 1ns/1ps
// HIFM management/DDR diagnostic binding. Not the job ABI or UALink Core.
module ualink_hifm_control #(parameter [63:0] BUILD_ID=0)(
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
 // Both reset edges are retimed before normal control/CE use. Caller holds
 // global reset with the clock running and isolates all outstanding NoC work.
 wire local_reset;
 xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1)) reset_boundary(
  .src_rst(!rst_n),.dest_clk(clk),.dest_rst(local_reset));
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
 .clk(clk),.rst(local_reset),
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
 localparam [63:0] TX_HOST=64'h1fc000000,TX_PL=64'h9fc000000,TX_BYTES=64'h2000000;
 localparam [63:0] RX_HOST=TX_HOST+TX_BYTES,RX_PL=TX_PL+TX_BYTES;
 localparam [2:0] IDLE=0,OFFER=1,ACTIVE=2,RESULT=3,QUARANTINE=4;
 reg [2:0] state;
 reg [63:0] offset_q;
 reg [31:0] length_q,sequence_q,result_sequence;
 reg [3:0] error_q;
 reg [31:0] checksum,count;
 reg bvalid_q,rvalid_q;reg [1:0] bresp_q,rresp_q;reg [31:0] rdata_q;
 assign a_awready=!local_reset && a_wvalid && !bvalid_q;
 assign a_wready=!local_reset && a_awvalid && !bvalid_q;
 assign a_bvalid=bvalid_q;assign a_bresp=bresp_q;
 assign a_arready=!local_reset && !rvalid_q;
 assign a_rvalid=rvalid_q;assign a_rresp=rresp_q;assign a_rdata=rdata_q;
 wire write_take=a_awvalid && a_awready;
 wire start_cmd=write_take && a_awaddr==12'h020 && a_wstrb==4'hf && a_wdata==1 && state==IDLE &&
   length_q>=1 && length_q<=256 && offset_q<=TX_BYTES && {32'b0,length_q}<=TX_BYTES-offset_q;
 wire release_cmd=write_take && a_awaddr==12'h020 && a_wstrb==4'hf && a_wdata==2 && state==RESULT;
 wire pf_ready,pf_prepared,pf_done,pf_busy,pf_fault,pf_valid,pf_last;
 wire [3:0] pf_error;wire [7:0] pf_tag;
 wire [511:0] pf_data;wire [63:0] pf_keep;
 reg [3:0] sum_valid;
 reg [15:0] s0[0:7],s1[0:3],s2[0:1],s3;
 reg [6:0] c0,c1,c2,c3;
 wire finish=state==ACTIVE && pf_done && sum_valid==0;
 ualink_hifm_prefetch prefetch(.clk(clk),.rst(local_reset),.lease_valid(1'b1),.lease_base(TX_PL),.lease_bytes(TX_BYTES),
  .req_valid(state==OFFER),.req_ready(pf_ready),.req_offset(offset_q),.req_bytes(length_q[8:0]),.req_tag(sequence_q[7:0]),
  .prepared_valid(pf_prepared),.prepared_ready(state==ACTIVE),.prepared_error(pf_error),.prepared_tag(pf_tag),
  .data_valid(pf_valid),.data_ready(state==ACTIVE),.data(pf_data),.keep(pf_keep),.last(pf_last),
  .done_valid(pf_done),.done_ready(finish),.busy(pf_busy),.fault(pf_fault),
  .arid(mem_arid),.araddr(mem_araddr),.arlen(mem_arlen),.arsize(mem_arsize),.arburst(mem_arburst),
  .arlock(mem_arlock),.arcache(mem_arcache),.arprot(mem_arprot),.arvalid(mem_arvalid),.arready(mem_arready),
  .rid(mem_rid),.rdata(mem_rdata),.rresp(mem_rresp),.rlast(mem_rlast),.rvalid(mem_rvalid),.rready(mem_rready));
 // Four-stage byte-sum reduction; valid pipeline drains before result publish.
 always @(posedge clk)begin
  if(local_reset || start_cmd)sum_valid<=0;
  else sum_valid<={sum_valid[2:0],pf_valid && state==ACTIVE};
  if(pf_valid && state==ACTIVE)begin
   c0<=0;
   for(integer g=0;g<8;g=g+1)begin
    s0[g]<=16'(pf_keep[g*8+0]?pf_data[(g*8+0)*8+:8]:0)+16'(pf_keep[g*8+1]?pf_data[(g*8+1)*8+:8]:0)+
           16'(pf_keep[g*8+2]?pf_data[(g*8+2)*8+:8]:0)+16'(pf_keep[g*8+3]?pf_data[(g*8+3)*8+:8]:0)+
           16'(pf_keep[g*8+4]?pf_data[(g*8+4)*8+:8]:0)+16'(pf_keep[g*8+5]?pf_data[(g*8+5)*8+:8]:0)+
           16'(pf_keep[g*8+6]?pf_data[(g*8+6)*8+:8]:0)+16'(pf_keep[g*8+7]?pf_data[(g*8+7)*8+:8]:0);
   end
   // Count is metadata, not a second payload copy.
   c0<=$countones(pf_keep);
  end
  if(sum_valid[0])begin for(integer g=0;g<4;g=g+1)s1[g]<=s0[g*2]+s0[g*2+1];c1<=c0;end
  if(sum_valid[1])begin s2[0]<=s1[0]+s1[1];s2[1]<=s1[2]+s1[3];c2<=c1;end
  if(sum_valid[2])begin s3<=s2[0]+s2[1];c3<=c2;end
 end
 function automatic [31:0] merge_bytes(input [31:0] old,input [31:0] value,input [3:0] strb);
  for(integer i=0;i<4;i=i+1)merge_bytes[i*8+:8]=strb[i]?value[i*8+:8]:old[i*8+:8];
 endfunction
 always @(posedge clk)begin
  if(local_reset)begin
   state<=IDLE;offset_q<=0;length_q<=0;sequence_q<=0;result_sequence<=0;error_q<=0;checksum<=0;count<=0;
   bvalid_q<=0;rvalid_q<=0;bresp_q<=0;rresp_q<=0;rdata_q<=0;
  end else begin
   if(a_bvalid && a_bready)bvalid_q<=0;
   if(a_rvalid && a_rready)rvalid_q<=0;
   if(write_take)begin
    bvalid_q<=1;bresp_q<=0;
    if(a_awaddr[1:0]!=0)bresp_q<=3;
    else case(a_awaddr)
     12'h010,12'h014,12'h018,12'h01c:begin
      if(state!=IDLE)bresp_q<=2;
      else case(a_awaddr)
       12'h010:offset_q[31:0]<=merge_bytes(offset_q[31:0],a_wdata,a_wstrb);
       12'h014:offset_q[63:32]<=merge_bytes(offset_q[63:32],a_wdata,a_wstrb);
       12'h018:length_q<=merge_bytes(length_q,a_wdata,a_wstrb);
       12'h01c:sequence_q<=merge_bytes(sequence_q,a_wdata,a_wstrb);
      endcase
     end
     12'h020:if(a_wstrb!=0 && !start_cmd && !release_cmd)bresp_q<=2;
     12'h000,12'h004,12'h008,12'h00c,12'h024,12'h028,12'h02c,12'h030,
     12'h040,12'h044,12'h048,12'h04c,12'h050,12'h054,12'h058,12'h05c,12'h060,12'h064,12'h068,12'h06c:bresp_q<=2;
     default:bresp_q<=3;
    endcase
   end
   if(a_arvalid && a_arready)begin
    rvalid_q<=1;rresp_q<=0;rdata_q<=0;
    if(a_araddr[1:0]!=0)rresp_q<=3;
    else case(a_araddr)
     12'h000:rdata_q<=32'h55444247;
     12'h004:rdata_q<=1;
     12'h008:rdata_q<=1;
     12'h00c:rdata_q<={29'b0,state==QUARANTINE,state==RESULT,state!=IDLE};
     12'h010:rdata_q<=offset_q[31:0];12'h014:rdata_q<=offset_q[63:32];
     12'h018:rdata_q<=length_q;12'h01c:rdata_q<=sequence_q;
     12'h020:rdata_q<=0;12'h024:rdata_q<=result_sequence;
     12'h028:rdata_q<={28'b0,error_q};12'h02c:rdata_q<=count;12'h030:rdata_q<=checksum;
     12'h040:rdata_q<=TX_HOST[31:0];12'h044:rdata_q<=TX_HOST[63:32];
     12'h048:rdata_q<=TX_PL[31:0];12'h04c:rdata_q<=TX_PL[63:32];
     12'h050:rdata_q<=TX_BYTES[31:0];12'h054:rdata_q<=TX_BYTES[31:0];
     12'h058:rdata_q<=RX_HOST[31:0];12'h05c:rdata_q<=RX_HOST[63:32];
     12'h060:rdata_q<=RX_PL[31:0];12'h064:rdata_q<=RX_PL[63:32];
     12'h068:rdata_q<=BUILD_ID[31:0];12'h06c:rdata_q<=BUILD_ID[63:32];
     default:rresp_q<=3;
    endcase
   end
   if(start_cmd)begin state<=OFFER;checksum<=0;count<=0;error_q<=0;result_sequence<=sequence_q;end
   if(state==OFFER && pf_ready)state<=ACTIVE;
   if(state==ACTIVE && pf_prepared)error_q<=pf_error;
   if(sum_valid[3])begin checksum<=checksum+{16'b0,s3};count<=count+{25'b0,c3};end
   if(finish)state<=RESULT;
   if(release_cmd)state<=IDLE;
   if(pf_fault)state<=QUARANTINE;
  end
 end
 // synthesis translate_off
 initial if(BUILD_ID==0)$fatal(1,"explicit nonzero diagnostic build ID required");
 // synthesis translate_on
endmodule
