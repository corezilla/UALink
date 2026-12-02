`timescale 1ns/1ps
// Engineering Ethernet payload framer; result success is local C27 QUEUED only.
module ualink_optical_ddr_tx(
 input wire clk,rst,lease_valid,
 input wire [63:0] lease_base,lease_bytes,
 input wire frame_valid,output wire frame_ready,
 input wire [63:0] frame_offset,input wire [10:0] frame_bytes,input wire [7:0] frame_tag,
 input wire app_qualified,app_fault,
 output wire app_valid,input wire app_ready,
 output wire [383:0] app_data,output wire [47:0] app_keep,output wire app_last,
 output reg result_valid,input wire result_ready,
 output reg [3:0] result_error,source_error,output reg result_unknown,
 output wire [7:0] result_tag,output wire busy,source_owned,output reg fault,
 output wire [3:0] arid,output wire [63:0] araddr,output wire [7:0] arlen,
 output wire [2:0] arsize,output wire [1:0] arburst,
 output wire arlock,output wire [3:0] arcache,output wire [2:0] arprot,
 output wire arvalid,input wire arready,
 input wire [3:0] rid,input wire [511:0] rdata,input wire [1:0] rresp,
 input wire rlast,rvalid,output wire rready
);
 localparam [3:0] IDLE=0,CHECK=1,ISSUE=2,PREPARE=3,STREAM=4,WAIT_DONE=5,DRAIN=6,RESULT=7,QUARANTINE=8;
 reg [3:0] state;
 reg [63:0] base_q,size_q,offset_q;
 reg [10:0] source_remaining,tx_remaining;
 reg [8:0] block_bytes,block_remaining;
 reg [7:0] tag_q;
 reg [6:0] fill;
 reg [767:0] reservoir;
 reg tx_offer;
 wire pre_req_ready,pre_prepared_valid,pre_data_valid,pre_last,pre_done_valid,pre_busy,pre_fault;
 wire [3:0] pre_error;
 wire [7:0] pre_tag;
 wire [511:0] pre_data;
 wire [63:0] pre_keep;
 wire active=state!=IDLE && state!=RESULT && state!=QUARANTINE;
 wire lease_changed=!lease_valid || lease_base!=base_q || lease_bytes!=size_q;
 wire [6:0] take_bytes=block_remaining>=64 ? 7'd64 : block_remaining[6:0];
 wire [63:0] expected_keep=~64'b0 >> (64-take_bytes);
 wire metadata_bad=state==STREAM && pre_data_valid &&
   (pre_keep!=expected_keep || pre_last!=(block_remaining<=64));
 wire source_bad=state==PREPARE && pre_prepared_valid && (pre_error!=0 || pre_tag!=tag_q);
 wire violation=pre_fault || (active && (lease_changed || !app_qualified || app_fault)) || metadata_bad || source_bad;
 wire pre_prepared_ready=state==PREPARE && !fault && !violation;
 wire pre_data_ready=state==STREAM && !tx_offer && fill<48 && !fault && !violation;
 wire pre_done_ready=state==WAIT_DONE && !fault && !violation;
 wire tx_fire=app_valid && app_ready;
 wire valid_range=tx_remaining>=60 && tx_remaining<=1514 && size_q!=0 &&
  base_q[5:0]==0 && size_q[5:0]==0 && base_q<=64'hffffffffffffffff-size_q &&
  offset_q<=size_q && {53'b0,tx_remaining}<=size_q-offset_q;
 assign frame_ready=!rst && state==IDLE && !fault && !pre_busy && !pre_fault && lease_valid && app_qualified && !app_fault;
 assign busy=state!=IDLE;
 assign source_owned=active || (state==QUARANTINE && result_unknown);
 assign result_tag=tag_q;
 // Never mask an existing AXIS offer with a fault or a local state transition.
 assign app_valid=!rst && tx_offer;
 assign app_data=reservoir[383:0];
 assign app_last=tx_remaining<=48;
 assign app_keep=app_last ? (~48'b0 >> (48-tx_remaining)) : ~48'b0;
 ualink_hifm_prefetch prefetch(
 .clk(clk),.rst(rst),.lease_valid(lease_valid),.lease_base(lease_base),.lease_bytes(lease_bytes),
 .req_valid(state==ISSUE && !rst && !fault && !violation),.req_ready(pre_req_ready),
 .req_offset(offset_q),.req_bytes(block_bytes),.req_tag(tag_q),
 .prepared_valid(pre_prepared_valid),.prepared_ready(pre_prepared_ready),.prepared_error(pre_error),.prepared_tag(pre_tag),
 .data_valid(pre_data_valid),.data_ready(pre_data_ready),.data(pre_data),.keep(pre_keep),.last(pre_last),
 .done_valid(pre_done_valid),.done_ready(pre_done_ready),.busy(pre_busy),.fault(pre_fault),
 .arid(arid),.araddr(araddr),.arlen(arlen),.arsize(arsize),.arburst(arburst),.arlock(arlock),.arcache(arcache),.arprot(arprot),
 .arvalid(arvalid),.arready(arready),.rid(rid),.rdata(rdata),.rresp(rresp),.rlast(rlast),.rvalid(rvalid),.rready(rready));
 // Payload is unreset. Fixed 16-byte append locations and 48-byte removal only.
 always @(posedge clk)begin
  if(!rst && pre_data_valid && pre_data_ready)case(fill)
   0:reservoir[511:0]<=pre_data;
   16:reservoir[639:128]<=pre_data;
   32:reservoir[767:256]<=pre_data;
   default:begin end // Control below quarantines an impossible append position.
  endcase
  if(!rst && tx_fire)reservoir[383:0]<=reservoir[767:384];
 end
 always @(posedge clk)begin
  if(rst)begin
   state<=IDLE;base_q<=0;size_q<=0;offset_q<=0;source_remaining<=0;tx_remaining<=0;
   block_bytes<=0;block_remaining<=0;tag_q<=0;fill<=0;tx_offer<=0;
   result_valid<=0;result_error<=0;source_error<=0;result_unknown<=0;fault<=0;
  end else begin
   if(result_valid && result_ready)result_valid<=0;
   // A held word may still be accepted during quarantine; that does not recover it.
   if(tx_fire)begin
    tx_offer<=0;
    if(tx_remaining>48)begin tx_remaining<=tx_remaining-11'd48;fill<=fill-7'd48;end
    else begin tx_remaining<=0;fill<=0;end
   end
   if(!fault && !violation && !tx_offer &&
      ((state==STREAM && fill>=48) || (state==DRAIN && fill!=0)))tx_offer<=1;
   if(!fault && violation)begin
    fault<=1;state<=QUARANTINE;
    // A later channel fault cannot rewrite an already offered known result or
    // reacquire a source lease released by QUEUED. Idle faults create no job.
    if(active)begin
     result_valid<=1;result_unknown<=1;
     if(pre_fault)result_error<=3;
     else if(lease_changed)result_error<=5;
     else if(!app_qualified || app_fault)result_error<=4;
     else if(source_bad)begin result_error<=2;source_error<=pre_error;end
     else result_error<=6;
    end
   end else if(!fault)case(state)
    IDLE:if(frame_valid && frame_ready)begin
     base_q<=lease_base;size_q<=lease_bytes;offset_q<=frame_offset;
     source_remaining<=frame_bytes;tx_remaining<=frame_bytes;tag_q<=frame_tag;
     fill<=0;result_error<=0;source_error<=0;result_unknown<=0;state<=CHECK;
    end
    CHECK:begin
     if(!valid_range)begin result_valid<=1;result_error<=1;state<=RESULT;end
     else begin block_bytes<=source_remaining>256?9'd256:source_remaining[8:0];state<=ISSUE;end
    end
    ISSUE:if(pre_req_ready)state<=PREPARE;
    PREPARE:if(pre_prepared_valid && pre_prepared_ready)begin block_remaining<=block_bytes;state<=STREAM;end
    STREAM:if(pre_data_valid && pre_data_ready)begin
     if(fill!=0 && fill!=16 && fill!=32)begin
      fault<=1;state<=QUARANTINE;result_valid<=1;result_error<=6;result_unknown<=1;
     end else begin
      fill<=fill+take_bytes;block_remaining<=block_remaining-{2'b0,take_bytes};
      if(pre_last)state<=WAIT_DONE;
     end
    end
    WAIT_DONE:if(pre_done_valid && pre_done_ready)begin
     if(source_remaining>{2'b0,block_bytes})begin
      source_remaining<=source_remaining-{2'b0,block_bytes};
      offset_q<=offset_q+{55'b0,block_bytes};
      block_bytes<=source_remaining-{2'b0,block_bytes}>256 ? 9'd256 : 9'(source_remaining-{2'b0,block_bytes});
      state<=ISSUE;
     end else state<=DRAIN;
    end
    DRAIN:if(tx_fire && app_last)begin result_valid<=1;result_error<=0;state<=RESULT;end
    RESULT:if(result_valid && result_ready)state<=IDLE;
    default:begin fault<=1;state<=QUARANTINE;result_valid<=1;result_error<=6;result_unknown<=1;end
   endcase
  end
 end
endmodule
