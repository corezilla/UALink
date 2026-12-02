`timescale 1ns/1ps
// Engineering capture. Known completion uses the unchanged HIFM writer/fence contract.
module ualink_optical_ddr_rx(
 input wire clk,rst,lease_valid,input wire [63:0] lease_base,lease_bytes,
 input wire capture_valid,output wire capture_ready,
 input wire [63:0] capture_offset,input wire [10:0] capture_bytes,input wire [7:0] capture_tag,
 input wire app_qualified,app_fault,
 input wire app_valid,output wire app_ready,
 input wire [383:0] app_data,input wire [47:0] app_keep,input wire app_last,
 output reg result_valid,input wire result_ready,output reg [3:0] result_error,output reg result_unknown,
 output wire [7:0] result_tag,output wire [10:0] result_bytes,
 output wire busy,ddr_owned,output reg fault,
 output wire [31:0] w_accepted_bytes,output wire [15:0] bursts_retired,output wire aw_pending,
 output wire [3:0] awid,output wire [63:0] awaddr,output wire [7:0] awlen,
 output wire [2:0] awsize,output wire [1:0] awburst,output wire awlock,output wire [3:0] awcache,output wire [2:0] awprot,
 output wire awvalid,input wire awready,
 output wire [511:0] wdata,output wire [63:0] wstrb,output wire wlast,wvalid,input wire wready,
 input wire [3:0] bid,input wire [1:0] bresp,input wire bvalid,output wire bready,
 output wire [3:0] arid,output wire [63:0] araddr,output wire [7:0] arlen,
 output wire [2:0] arsize,output wire [1:0] arburst,output wire arlock,output wire [3:0] arcache,output wire [2:0] arprot,
 output wire arvalid,input wire arready,
 input wire [3:0] rid,input wire [511:0] rdata,input wire [1:0] rresp,input wire rlast,rvalid,output wire rready
);
 localparam [2:0] IDLE=0,CHECK=1,CAPTURE=2,OFFER=3,WRITE=4,RESULT=5,QUARANTINE=6;
 reg [2:0] state;
 reg [63:0] base_q,size_q,offset_q,address_q,last_address;
 reg [10:0] bytes_q,remaining;
 reg [11:0] padded_q;
 reg [8:0] logical_words;
 reg [7:0] tag_q;
 reg [4:0] capture_row,read_row;
 reg [3:0] read_lane,lane_q;
 reg [11:0] next_word;
 (* ram_style="block" *) reg [383:0] scratch[0:31];
 reg [383:0] read_word;
 reg cb_v0,cb_v1,cb_zero;
 reg [31:0] callback_data;
 reg read_outstanding;
 wire writer_ready,writer_done,writer_abort_done,writer_fault,writer_busy;
 wire writer_bready,writer_event_error;
 wire y_valid;wire [11:0] y_address;
 wire fence_valid,fence_ready,fence_done,fence_error,fence_idle;
 wire [3:0] writer_phase;wire [17:0] writer_cause;
 wire writer_event_valid,writer_event_end,writer_event_visible,writer_wait;
 wire [6:0] writer_event_bytes;wire signed [2:0] writer_event_delta;
 wire active=state!=IDLE && state!=RESULT && state!=QUARANTINE;
 wire app_needed=state==CHECK || state==CAPTURE;
 wire lease_changed=!lease_valid || lease_base!=base_q || lease_bytes!=size_q;
 wire [47:0] expected_keep=remaining>=48 ? ~48'b0 : (~48'b0 >> (48-remaining));
 wire metadata_bad=state==CAPTURE && app_valid && (app_keep!=expected_keep || app_last!=(remaining<=48));
 wire read_bad=y_valid && (state!=WRITE || y_address!=next_word || {1'b0,y_address}>={3'b0,padded_q[11:2]});
 wire bad_b=bvalid && bready && bid!=0;
 wire bad_r=rvalid && rready && (!read_outstanding || rid!=0 || !rlast || rresp!=0);
 wire violation=(active && lease_changed) || (app_needed && (!app_qualified || app_fault)) || metadata_bad || read_bad ||
  bad_b || bad_r || writer_fault || writer_event_error;
 wire valid_range=bytes_q>=60 && bytes_q<=1514 && size_q!=0 &&
  base_q[5:0]==0 && size_q[5:0]==0 && offset_q[5:0]==0 && base_q<=64'hffffffffffffffff-size_q &&
  offset_q<=size_q && {52'b0,padded_q}<=size_q-offset_q;
 wire capture_fire=app_valid && app_ready;
 wire [383:0] masked_capture;
 for(genvar b=0;b<48;b=b+1)begin:mask_bytes
  assign masked_capture[b*8+:8]=app_keep[b]?app_data[b*8+:8]:8'b0;
 end
 assign capture_ready=!rst && state==IDLE && !fault && !violation && !writer_fault && !writer_busy && fence_idle && !cb_v0 && !cb_v1 && lease_valid && app_qualified && !app_fault;
 assign app_ready=!rst && state==CAPTURE && !fault && !violation;
 assign busy=state!=IDLE;
 assign ddr_owned=active || (state==QUARANTINE && result_unknown);
 assign result_tag=tag_q;assign result_bytes=bytes_q;
 assign awlock=0;assign awcache=3;assign awprot=0;
 assign arid=0;assign arlen=0;assign arsize=6;assign arburst=1;assign arlock=0;assign arcache=3;assign arprot=0;
 // Match IDs at the actual service boundary; a bad-ID response cannot retire the owner.
 assign bready=writer_bready;
 fc4_fcp_writer #(.READ_LATENCY(2)) writer(
 .clk_b(clk),.rst_b_n(!rst),.abort_i(fault),
 .start_valid(state==OFFER && !rst && !fault && !violation),.start_ready(writer_ready),.start_base(address_q),.start_bytes({20'b0,padded_q}),
 .y_rd_valid(y_valid),.y_rd_ready(1'b1),.y_rd_addr(y_address),.y_rsp_valid(cb_v1),.y_rsp_data(callback_data),
 .m_awvalid(awvalid),.m_awready(awready),.m_awaddr(awaddr),.m_awlen(awlen),.m_awid(awid),.m_awsize(awsize),.m_awburst(awburst),
 .m_wvalid(wvalid),.m_wready(wready),.m_wdata(wdata),.m_wstrb(wstrb),.m_wlast(wlast),
 .m_bvalid(bvalid && bid==0),.m_bready(writer_bready),.m_bid(bid),.m_bresp(bresp),
 .fence_valid(fence_valid),.fence_ready(fence_ready),.fence_done(fence_done),.fence_error(fence_error),
 .event_valid(writer_event_valid),.event_bytes(writer_event_bytes),.event_delta(writer_event_delta),
 .event_end(writer_event_end),.event_visible(writer_event_visible),.event_error(writer_event_error),
 .diag_wait(writer_wait),.diag_cause(writer_cause),.done(writer_done),.abort_done(writer_abort_done),
 .fault(writer_fault),.busy(writer_busy),.phase(writer_phase),.bytes_sent(w_accepted_bytes),.bursts_retired(bursts_retired),.aw_pending(aw_pending));
 fc4_axi_fence fence(
 .clk_b(clk),.rst_b_n(!rst),.req_valid(fence_valid),.req_ready(fence_ready),.req_address(last_address),
 .done(fence_done),.error(fence_error),.idle(fence_idle),
 .arvalid(arvalid),.arready(arready),.araddr(araddr),
 .rvalid(rvalid && rid==0),.rready(rready),.rid(rid),.rresp(rresp),.rlast(rlast));
 // Mutually exclusive scratch producer and reader. Only valid pipeline is reset.
 always @(posedge clk)begin
  if(capture_fire)scratch[capture_row]<=masked_capture;
  if(y_valid)read_word<=scratch[read_row];
  case(lane_q)
   0:callback_data<=cb_zero?0:read_word[31:0];
   1:callback_data<=cb_zero?0:read_word[63:32];
   2:callback_data<=cb_zero?0:read_word[95:64];
   3:callback_data<=cb_zero?0:read_word[127:96];
   4:callback_data<=cb_zero?0:read_word[159:128];
   5:callback_data<=cb_zero?0:read_word[191:160];
   6:callback_data<=cb_zero?0:read_word[223:192];
   7:callback_data<=cb_zero?0:read_word[255:224];
   8:callback_data<=cb_zero?0:read_word[287:256];
   9:callback_data<=cb_zero?0:read_word[319:288];
   10:callback_data<=cb_zero?0:read_word[351:320];
   11:callback_data<=cb_zero?0:read_word[383:352];
   default:callback_data<=0;
  endcase
 end
 always @(posedge clk)begin
  if(rst)begin
   state<=IDLE;base_q<=0;size_q<=0;offset_q<=0;address_q<=0;last_address<=0;
   bytes_q<=0;remaining<=0;padded_q<=0;logical_words<=0;tag_q<=0;
   capture_row<=0;read_row<=0;read_lane<=0;lane_q<=0;next_word<=0;cb_v0<=0;cb_v1<=0;cb_zero<=0;read_outstanding<=0;
   result_valid<=0;result_error<=0;result_unknown<=0;fault<=0;
  end else begin
   cb_v0<=y_valid;cb_v1<=cb_v0;
   if(y_valid)begin
    lane_q<=read_lane;cb_zero<=read_bad || {1'b0,y_address}>={4'b0,logical_words};next_word<=next_word+1'b1;
    if(read_lane==11)begin read_lane<=0;read_row<=read_row+1'b1;end else read_lane<=read_lane+1'b1;
   end
   // Same final-AW-last-word fence address as the original HIFM data plane.
   if(awvalid && awready)last_address<=awaddr+({56'b0,awlen}<<6);
   if(arvalid && arready)read_outstanding<=1;
   if(rvalid && rready && rid==0 && rlast)read_outstanding<=0;
   if(result_valid && result_ready)result_valid<=0;
   if(!fault && violation)begin
    fault<=1;state<=QUARANTINE;
    if(active)begin
     result_valid<=1;result_unknown<=1;
     if(lease_changed)result_error<=4;
     else if(app_needed && (!app_qualified || app_fault))result_error<=3;
     else if(metadata_bad)result_error<=2;
     else if(read_bad)result_error<=6;
     else result_error<=5;
    end
   end else if(!fault)case(state)
    IDLE:if(capture_valid && capture_ready)begin
     base_q<=lease_base;size_q<=lease_bytes;offset_q<=capture_offset;bytes_q<=capture_bytes;remaining<=capture_bytes;tag_q<=capture_tag;
     padded_q<=({1'b0,capture_bytes}+12'd63)&12'hfc0;
     logical_words<=9'(({1'b0,capture_bytes}+12'd3)>>2);
     capture_row<=0;read_row<=0;read_lane<=0;next_word<=0;
     result_error<=0;result_unknown<=0;state<=CHECK;
    end
    CHECK:begin
     address_q<=base_q+offset_q;
     if(!valid_range)begin result_valid<=1;result_error<=1;state<=RESULT;end else state<=CAPTURE;
    end
    CAPTURE:if(capture_fire)begin
     if(app_last)state<=OFFER;
     else begin capture_row<=capture_row+1'b1;remaining<=remaining-11'd48;end
    end
    OFFER:if(writer_ready)state<=WRITE;
    WRITE:if(writer_done)begin result_valid<=1;result_error<=0;state<=RESULT;end
    RESULT:if(result_valid && result_ready)state<=IDLE;
    default:begin fault<=1;state<=QUARANTINE;result_valid<=1;result_error<=6;result_unknown<=1;end
   endcase
  end
 end
 wire unused=^{rdata,writer_abort_done,writer_phase,writer_cause,writer_event_valid,writer_event_bytes,writer_event_delta,writer_event_end,writer_event_visible,writer_wait};
endmodule
