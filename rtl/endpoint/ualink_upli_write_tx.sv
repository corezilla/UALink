`timescale 1ns/1ps
// Prepared standard WRITE/predefined-Atomic emission, N=1/Port0 only.
// request_fields is opaque validated control, NOT the standard ReqMetaData field.
module ualink_upli_write_tx #(
 parameter integer REQUEST_W=128,
 parameter integer MAX_CREDITS=255,
 parameter integer INIT_STABLE_CYCLES=2,
 localparam integer CW=(MAX_CREDITS<=1)?1:$clog2(MAX_CREDITS+1)
)(
 input wire clk,rst,enable,beat_enable,credit_rx_enable,response_reserved,
 input wire hdr_valid,
 output wire hdr_ready,
 input wire [REQUEST_W-1:0] hdr_fields,
 input wire hdr_atomic,
 input wire [2:0] hdr_beats,
 input wire [1:0] hdr_vc,
 input wire hdr_req_pool,
 input wire [3:0] hdr_data_pool,
 input wire load_valid,
 output wire load_ready,
 input wire [1:0] load_offset,
 input wire load_last,load_poison,
 input wire [511:0] load_data,
 input wire [63:0] load_be,
 input wire req_credit_valid,req_credit_pool,
 input wire [1:0] req_credit_vc,req_credit_num,
 input wire req_credit_init_done,
 input wire data_credit_valid,data_credit_pool,
 input wire [1:0] data_credit_vc,data_credit_num,
 input wire data_credit_init_done,
 output wire req_valid,
 output wire [REQUEST_W-1:0] request_fields,
 output wire request_atomic,
 output wire [1:0] req_num_beats,req_vc,req_port,
 output wire req_pool,
 output wire data_valid,
 output wire [511:0] data,
 output wire [63:0] byte_en,
 output wire data_error,data_last,
 output wire [1:0] data_offset,data_vc,data_port,
 output wire data_pool,
 output wire [7:0] data_parity,
 output wire byte_en_parity,fields_parity,data_valid_parity,
 output wire sent_valid,
 input wire sent_ready,
 output wire buffer_held,
 output reg uncertain,
 output wire fault,
 output wire [CW-1:0] req_pool_available,data_pool_available,
 output wire [4*CW-1:0] req_vc_available,data_vc_available
);
 localparam [3:0] IDLE=0,COLLECT=1,PREFETCH=2,WAIT_CREDIT=3,FIRST=4,BURST=5,SENT=6,ISOLATED=7;
 reg [3:0] state;
 reg [REQUEST_W-1:0] fields_q;
 reg atomic_q,req_pool_q;
 reg [1:0] vc_q,index;
 reg [3:0] pool_mask;
 reg [2:0] beats,collected,need_pool,need_vc;
 reg local_fault,issued;
 // Shallow single-writer distributed storage, synchronous registered read.
 (* ram_style="distributed" *) reg [585:0] payload[0:3];
 reg [585:0] read_word;
 wire [7:0] load_parity;
 for(genvar p=0;p<8;p=p+1)begin:parity
  assign load_parity[p]=^load_data[p*64+:64];
  assign data_parity[p]=^read_word[p*64+:64];
 end
 wire header_ok=hdr_beats>=1 && hdr_beats<=4 && (!hdr_atomic || hdr_beats==1) &&
                ((hdr_data_pool>>hdr_beats)==0);
 wire [2:0] header_pool_count={2'b0,hdr_data_pool[0]}+{2'b0,hdr_data_pool[1]}+
                              {2'b0,hdr_data_pool[2]}+{2'b0,hdr_data_pool[3]};
 wire frame_bad=load_offset!=collected[1:0] || load_last!=(collected==beats-1);
 wire req_init,data_init,req_fault,data_fault,unused_req_can,unused_data_can;
 assign fault=local_fault || req_fault || data_fault;
 assign hdr_ready=!rst && !fault && enable && state==IDLE;
 assign load_ready=!rst && !fault && state==COLLECT;
 assign buffer_held=state!=IDLE;
 wire read_active=state==WAIT_CREDIT || state==FIRST || state==BURST;
 wire control_bad=read_active && ((^{read_word[575:512],read_word[576]})!=read_word[585]);
 wire stray_data=load_valid && state!=COLLECT && !(state==IDLE && hdr_valid && hdr_ready);
 wire illegal_credit=(req_credit_valid || data_credit_valid) && !credit_rx_enable;
 wire connection_lost=(state==FIRST || state==BURST) && (!beat_enable || !response_reserved);
 wire [CW-1:0] req_vc_count=req_vc_available[vc_q*CW+:CW];
 wire [CW-1:0] data_vc_count=data_vc_available[vc_q*CW+:CW];
 wire all_credits=req_init && data_init && (req_pool_q ? req_pool_available!=0 : req_vc_count!=0) &&
                  data_pool_available>=need_pool && data_vc_count>=need_vc;
 // No downstream ready. The held buffer and exclusive banks guarantee each beat.
 assign data_valid=!rst && !fault && !control_bad && beat_enable && response_reserved && (state==FIRST || state==BURST);
 assign req_valid=data_valid && state==FIRST;
 assign request_fields=fields_q;
 assign request_atomic=atomic_q;
 assign req_num_beats=2'(beats-1);
 assign req_vc=vc_q;assign data_vc=vc_q;
 assign req_port=0;assign data_port=0;
 assign req_pool=req_pool_q;
 assign data_pool=pool_mask[index];
 assign data=read_word[511:0];
 assign byte_en=read_word[575:512];
 assign data_error=read_word[576] || (|(data_parity^read_word[584:577]));
 assign data_offset=index;
 assign data_last=({1'b0,index}==beats-1);
 assign byte_en_parity=^byte_en;
 assign fields_parity=^{data_last,data_error,data_offset,data_port,data_vc,data_pool};
 assign data_valid_parity=data_valid;
 assign sent_valid=!rst && !fault && state==SENT;
 ualink_upli_tx_credit #(.MAX_CREDITS(MAX_CREDITS),.INIT_STABLE_CYCLES(INIT_STABLE_CYCLES)) req_bank(
  .clk(clk),.rst(rst),.credit_valid(req_credit_valid && credit_rx_enable),.credit_pool(req_credit_pool),
  .credit_vc(req_credit_vc),.credit_num(req_credit_num),.credit_init_done(req_credit_init_done && credit_rx_enable),
  .issue_valid(req_valid),.issue_pool(req_pool_q),.issue_vc(vc_q),.can_issue(unused_req_can),
  .pool_credits(req_pool_available),.vc_credits(req_vc_available),.init_complete(req_init),.fault(req_fault));
 ualink_upli_tx_credit #(.MAX_CREDITS(MAX_CREDITS),.INIT_STABLE_CYCLES(INIT_STABLE_CYCLES)) data_bank(
  .clk(clk),.rst(rst),.credit_valid(data_credit_valid && credit_rx_enable),.credit_pool(data_credit_pool),
  .credit_vc(data_credit_vc),.credit_num(data_credit_num),.credit_init_done(data_credit_init_done && credit_rx_enable),
  .issue_valid(data_valid),.issue_pool(data_pool),.issue_vc(vc_q),.can_issue(unused_data_can),
  .pool_credits(data_pool_available),.vc_credits(data_vc_available),.init_complete(data_init),.fault(data_fault));
 wire memory_read_en=!rst && !fault && (state==PREFETCH || (data_valid && !data_last));
 wire [1:0] memory_read_address=state==PREFETCH ? 2'd0 : index+2'd1;
 // Payload never reset; one syntactic read port and one write port.
 always @(posedge clk)begin
  if(!rst && load_valid && load_ready && !frame_bad)
   payload[collected[1:0]]<={^{load_be,load_poison},load_parity,load_poison,load_be,load_data};
  if(memory_read_en)read_word<=payload[memory_read_address];
 end
 always @(posedge clk)begin
  if(rst)begin
   state<=IDLE;fields_q<=0;atomic_q<=0;req_pool_q<=0;vc_q<=0;index<=0;
   pool_mask<=0;beats<=0;collected<=0;need_pool<=0;need_vc<=0;
   local_fault<=0;issued<=0;uncertain<=0;
  end else begin
   if(fault)begin
    if(issued)uncertain<=1;
   end else if(stray_data || illegal_credit || control_bad || connection_lost)begin
    local_fault<=1;state<=ISOLATED;
    if(issued || req_valid)uncertain<=1;
   end else case(state)
    IDLE:if(hdr_valid && hdr_ready)begin
     fields_q<=hdr_fields;atomic_q<=hdr_atomic;req_pool_q<=hdr_req_pool;vc_q<=hdr_vc;
     pool_mask<=hdr_data_pool;beats<=hdr_beats;collected<=0;index<=0;issued<=0;
     need_pool<=header_pool_count;need_vc<=hdr_beats-header_pool_count;
     if(header_ok)state<=COLLECT;
     else begin local_fault<=1;state<=ISOLATED;end
    end
    COLLECT:if(load_valid && load_ready)begin
     if(frame_bad)begin local_fault<=1;state<=ISOLATED;end
     else begin
      collected<=collected+1'b1;
      if(collected==beats-1)state<=PREFETCH;
     end
    end
    PREFETCH:state<=WAIT_CREDIT;
    WAIT_CREDIT:if(enable && beat_enable && response_reserved && all_credits)state<=FIRST;
    FIRST,BURST:if(data_valid)begin
     if(req_valid)issued<=1;
     if(data_last)state<=SENT;
     else begin index<=index+1'b1;state<=BURST;end
    end
    SENT:if(sent_valid && sent_ready)begin state<=IDLE;issued<=0;end
    ISOLATED:state<=ISOLATED;
    default:begin local_fault<=1;state<=ISOLATED;if(issued)uncertain<=1;end
   endcase
  end
 end
 // synthesis translate_off
 initial if(REQUEST_W<1)$fatal(1,"invalid prepared request width");
 // synthesis translate_on
endmodule
