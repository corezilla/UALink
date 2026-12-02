`timescale 1ns/1ps
// Whole-block preparation using the existing HIFM read DMA. Same clock domain.
module ualink_hifm_prefetch(
 input wire clk,rst,lease_valid,
 input wire [63:0] lease_base,lease_bytes,
 input wire req_valid,output wire req_ready,
 input wire [63:0] req_offset,input wire [8:0] req_bytes,input wire [7:0] req_tag,
 output wire prepared_valid,input wire prepared_ready,
 output wire [3:0] prepared_error,output wire [7:0] prepared_tag,
 output wire data_valid,input wire data_ready,
 output wire [511:0] data,output wire [63:0] keep,output wire last,
 output wire done_valid,input wire done_ready,output wire busy,output reg fault,
 output wire [3:0] arid,output wire [63:0] araddr,output wire [7:0] arlen,
 output wire [2:0] arsize,output wire [1:0] arburst,
 output wire arlock,output wire [3:0] arcache,output wire [2:0] arprot,
 output wire arvalid,input wire arready,
 input wire [3:0] rid,input wire [511:0] rdata,input wire [1:0] rresp,
 input wire rlast,rvalid,output wire rready
);
 localparam [3:0] IDLE=0,CHECK=1,ISSUE=2,FETCH=3,PREPARED=4,READ_FIRST=5,STREAM=6,DONE=7,ISOLATED=8;
 reg [3:0] state;
 reg [63:0] base_q,size_q,offset_q,address_q;
 reg [8:0] bytes_q;
 reg [7:0] tag_q;
 reg [3:0] error_q;
 reg [2:0] captured,expected;
 reg [1:0] read_index;
 reg status_seen,tail_seen,outstanding,ar_offer;
 reg [8:0] remaining;
 (* ram_style="distributed" *) reg [576:0] payload[0:3];
 reg [576:0] read_word;
 wire dma_desc_ready,dma_status_valid,dma_valid,dma_last,dma_arvalid,dma_arready;
 wire [63:0] dma_araddr;
 wire [7:0] dma_status_tag;
 wire [3:0] dma_status_error;
 wire [511:0] dma_data;
 wire [63:0] dma_keep;
 wire [63:0] expected_keep=bytes_q[5:0]==0 ? ~64'b0 : (~64'b0 >> (64-bytes_q[5:0]));
 wire [63:0] mask_for_beat=(captured+1==expected)?expected_keep:~64'b0;
 wire lease_changed=!lease_valid || lease_base!=base_q || lease_bytes!=size_q;
 wire valid_range=bytes_q>=1 && bytes_q<=256 && size_q!=0 &&
   base_q[5:0]==0 && size_q[5:0]==0 && base_q<=64'hffffffffffffffff-size_q &&
   offset_q<=size_q && {55'b0,bytes_q}<=size_q-offset_q;
 wire axi_bad=rvalid && rready && (!outstanding || rid!=0 || rlast!=(remaining==1));
 wire stream_bad=dma_valid && (state!=FETCH || captured>=expected ||
   dma_last!=(captured+1==expected) || dma_keep!=mask_for_beat);
 wire status_bad=dma_status_valid && (state!=FETCH || status_seen || dma_status_tag!=tag_q);
 wire violation=(state!=IDLE && lease_changed) || axi_bad || stream_bad || status_bad;
 assign busy=state!=IDLE;
 assign req_ready=!rst && !fault && state==IDLE && lease_valid;
 assign prepared_valid=!rst && !fault && !violation && state==PREPARED;
 assign prepared_error=error_q;
 assign prepared_tag=tag_q;
 assign data_valid=!rst && !fault && !violation && state==STREAM;
 assign {last,keep,data}=read_word;
 assign done_valid=!rst && !fault && !violation && state==DONE;
 // Once offered, AXI AR cannot be withdrawn even if the lease faults.
 // Keep the DMA's original address stable until this held offer is accepted.
 assign araddr={dma_araddr[63:6],6'b0};
 assign arvalid=!rst && ar_offer;
 assign dma_arready=!rst && ar_offer && arready;
 // RREADY remains the original DMA sink during quarantine; no fake completion.
 axi_dma_rd #(.AXI_DATA_WIDTH(512),.AXI_ADDR_WIDTH(64),.AXI_ID_WIDTH(4),
  .AXI_MAX_BURST_LEN(8),.AXIS_DATA_WIDTH(512),.AXIS_KEEP_ENABLE(1),.AXIS_KEEP_WIDTH(64),
  .AXIS_LAST_ENABLE(1),.AXIS_ID_ENABLE(0),.AXIS_DEST_ENABLE(0),.AXIS_USER_ENABLE(0),
  .LEN_WIDTH(16),.TAG_WIDTH(8),.ENABLE_SG(0),.ENABLE_UNALIGNED(1)) reader(
  .clk(clk),.rst(rst),.enable(1'b1),
  .s_axis_read_desc_addr(address_q),.s_axis_read_desc_len({7'b0,bytes_q}),
  .s_axis_read_desc_tag(tag_q),.s_axis_read_desc_id(8'b0),.s_axis_read_desc_dest(8'b0),.s_axis_read_desc_user(1'b0),
  .s_axis_read_desc_valid(state==ISSUE && !fault && !violation && !rst),.s_axis_read_desc_ready(dma_desc_ready),
  .m_axis_read_desc_status_tag(dma_status_tag),.m_axis_read_desc_status_error(dma_status_error),
  .m_axis_read_desc_status_valid(dma_status_valid),.m_axis_read_data_tdata(dma_data),
  .m_axis_read_data_tkeep(dma_keep),.m_axis_read_data_tvalid(dma_valid),.m_axis_read_data_tready(1'b1),
  .m_axis_read_data_tlast(dma_last),.m_axis_read_data_tid(),.m_axis_read_data_tdest(),.m_axis_read_data_tuser(),
  .m_axi_arid(arid),.m_axi_araddr(dma_araddr),.m_axi_arlen(arlen),.m_axi_arsize(arsize),
  .m_axi_arburst(arburst),.m_axi_arlock(arlock),.m_axi_arcache(arcache),.m_axi_arprot(arprot),
  .m_axi_arvalid(dma_arvalid),.m_axi_arready(dma_arready),.m_axi_rid(rid),.m_axi_rdata(rdata),
  .m_axi_rresp(rresp),.m_axi_rlast(rlast),.m_axi_rvalid(rvalid),.m_axi_rready(rready));
 always @(posedge clk)begin
  if(!rst && !fault && !violation && dma_valid && state==FETCH)
   payload[captured[1:0]]<={dma_last,dma_keep,dma_data};
  if(!rst && !fault && !violation && (state==READ_FIRST || (data_valid && data_ready && !last)))
   read_word<=payload[state==READ_FIRST?2'd0:read_index+2'd1];
 end
 always @(posedge clk)begin
  if(rst)begin
   state<=IDLE;fault<=0;base_q<=0;size_q<=0;offset_q<=0;address_q<=0;bytes_q<=0;tag_q<=0;
   error_q<=0;captured<=0;expected<=0;read_index<=0;status_seen<=0;tail_seen<=0;outstanding<=0;remaining<=0;ar_offer<=0;
  end else begin
   if(arvalid && arready)ar_offer<=0;
   else if(!ar_offer && !outstanding && dma_arvalid && !fault && !violation)ar_offer<=1;
   if(arvalid && arready)begin outstanding<=1;remaining<={1'b0,arlen}+1'b1;end
   if(rvalid && rready && outstanding)begin
    if(remaining==1)begin outstanding<=0;remaining<=0;end else remaining<=remaining-1'b1;
   end
   if(!fault && violation)begin fault<=1;state<=ISOLATED;end
   else if(!fault)case(state)
    IDLE:if(req_valid && req_ready)begin
     base_q<=lease_base;size_q<=lease_bytes;offset_q<=req_offset;bytes_q<=req_bytes;tag_q<=req_tag;
     status_seen<=0;tail_seen<=0;captured<=0;error_q<=0;read_index<=0;state<=CHECK;
    end
    CHECK:begin
     address_q<=base_q+offset_q;
     expected<=3'(({1'b0,bytes_q}+10'd63)>>6);
     if(!valid_range)begin error_q<=4'hf;state<=PREPARED;end else state<=ISSUE;
    end
    ISSUE:if(dma_desc_ready)state<=FETCH;
    FETCH:begin
     if(dma_status_valid)begin status_seen<=1;error_q<=dma_status_error;end
     if(dma_valid)begin captured<=captured+1'b1;if(dma_last)tail_seen<=1;end
     if(status_seen && tail_seen && !outstanding)state<=PREPARED;
    end
    PREPARED:if(prepared_valid && prepared_ready)state<=error_q==0?READ_FIRST:DONE;
    READ_FIRST:state<=STREAM;
    STREAM:if(data_valid && data_ready)begin
     if(last)state<=DONE;else read_index<=read_index+1'b1;
    end
    DONE:if(done_valid && done_ready)state<=IDLE;
    default:begin fault<=1;state<=ISOLATED;end
   endcase
  end
 end
endmodule
