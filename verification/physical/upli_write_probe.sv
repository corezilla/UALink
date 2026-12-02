`timescale 1ns/1ps
// Default C22 plus real C20/C21, explicit global clock and registered IO.
module upli_write_probe(
 input wire clk,
 input wire response_reserved,
 input wire rst,
 input wire enable,
 input wire start,
 input wire rx_prepared,
 input wire peer_req,
 input wire peer_ack,
 input wire hdr_valid,
 input wire [127:0] hdr_fields,
 input wire hdr_atomic,
 input wire [2:0] hdr_beats,
 input wire [1:0] hdr_vc,
 input wire hdr_req_pool,
 input wire [3:0] hdr_data_pool,
 input wire load_valid,
 input wire [1:0] load_offset,
 input wire load_last,
 input wire load_poison,
 input wire [511:0] load_data,
 input wire [63:0] load_be,
 input wire req_credit_valid,
 input wire req_credit_pool,
 input wire [1:0] req_credit_vc,
 input wire [1:0] req_credit_num,
 input wire req_credit_init_done,
 input wire data_credit_valid,
 input wire data_credit_pool,
 input wire [1:0] data_credit_vc,
 input wire [1:0] data_credit_num,
 input wire data_credit_init_done,
 input wire sent_ready,
 output reg req_valid,
 output reg [127:0] request_fields,
 output reg request_atomic,
 output reg [1:0] req_num_beats,
 output reg [1:0] req_vc,
 output reg [1:0] req_port,
 output reg req_pool,
 output reg data_valid,
 output reg [511:0] data,
 output reg [63:0] byte_en,
 output reg data_error,
 output reg data_last,
 output reg [1:0] data_offset,
 output reg [1:0] data_vc,
 output reg [1:0] data_port,
 output reg data_pool,
 output reg [7:0] data_parity,
 output reg byte_en_parity,
 output reg fields_parity,
 output reg data_valid_parity,
 output reg sent_valid,
 output reg buffer_held,
 output reg uncertain,
 output reg fault,
 output reg [7:0] req_pool_available,
 output reg [7:0] data_pool_available,
 output reg [31:0] req_vc_available,
 output reg [31:0] data_vc_available,
 output reg local_req,local_ack,credit_tx,connection_fault,hdr_ready,load_ready
);
 reg response_reserved_q;
 wire clk_i;BUFG clock_buffer(.I(clk),.O(clk_i));
 reg rst_q;
 reg enable_q;
 reg start_q;
 reg rx_prepared_q;
 reg peer_req_q;
 reg peer_ack_q;
 reg hdr_valid_q;
 reg [127:0] hdr_fields_q;
 reg hdr_atomic_q;
 reg [2:0] hdr_beats_q;
 reg [1:0] hdr_vc_q;
 reg hdr_req_pool_q;
 reg [3:0] hdr_data_pool_q;
 reg load_valid_q;
 reg [1:0] load_offset_q;
 reg load_last_q;
 reg load_poison_q;
 reg [511:0] load_data_q;
 reg [63:0] load_be_q;
 reg req_credit_valid_q;
 reg req_credit_pool_q;
 reg [1:0] req_credit_vc_q;
 reg [1:0] req_credit_num_q;
 reg req_credit_init_done_q;
 reg data_credit_valid_q;
 reg data_credit_pool_q;
 reg [1:0] data_credit_vc_q;
 reg [1:0] data_credit_num_q;
 reg data_credit_init_done_q;
 reg sent_ready_q;
 wire req_valid_d;
 wire [127:0] request_fields_d;
 wire request_atomic_d;
 wire [1:0] req_num_beats_d;
 wire [1:0] req_vc_d;
 wire [1:0] req_port_d;
 wire req_pool_d;
 wire data_valid_d;
 wire [511:0] data_d;
 wire [63:0] byte_en_d;
 wire data_error_d;
 wire data_last_d;
 wire [1:0] data_offset_d;
 wire [1:0] data_vc_d;
 wire [1:0] data_port_d;
 wire data_pool_d;
 wire [7:0] data_parity_d;
 wire byte_en_parity_d;
 wire fields_parity_d;
 wire data_valid_parity_d;
 wire sent_valid_d;
 wire buffer_held_d;
 wire uncertain_d;
 wire fault_d;
 wire [7:0] req_pool_available_d;
 wire [7:0] data_pool_available_d;
 wire [31:0] req_vc_available_d;
 wire [31:0] data_vc_available_d;
 wire lreq,lack,ctx,crx,connected,cfault,hdr_ready_d,load_ready_d;
 always @(posedge clk_i)begin
  response_reserved_q<=response_reserved;
  rst_q<=rst;
  enable_q<=enable;
  start_q<=start;
  rx_prepared_q<=rx_prepared;
  peer_req_q<=peer_req;
  peer_ack_q<=peer_ack;
  hdr_valid_q<=hdr_valid;
  hdr_fields_q<=hdr_fields;
  hdr_atomic_q<=hdr_atomic;
  hdr_beats_q<=hdr_beats;
  hdr_vc_q<=hdr_vc;
  hdr_req_pool_q<=hdr_req_pool;
  hdr_data_pool_q<=hdr_data_pool;
  load_valid_q<=load_valid;
  load_offset_q<=load_offset;
  load_last_q<=load_last;
  load_poison_q<=load_poison;
  load_data_q<=load_data;
  load_be_q<=load_be;
  req_credit_valid_q<=req_credit_valid;
  req_credit_pool_q<=req_credit_pool;
  req_credit_vc_q<=req_credit_vc;
  req_credit_num_q<=req_credit_num;
  req_credit_init_done_q<=req_credit_init_done;
  data_credit_valid_q<=data_credit_valid;
  data_credit_pool_q<=data_credit_pool;
  data_credit_vc_q<=data_credit_vc;
  data_credit_num_q<=data_credit_num;
  data_credit_init_done_q<=data_credit_init_done;
  sent_ready_q<=sent_ready;
  req_valid<=req_valid_d;
  request_fields<=request_fields_d;
  request_atomic<=request_atomic_d;
  req_num_beats<=req_num_beats_d;
  req_vc<=req_vc_d;
  req_port<=req_port_d;
  req_pool<=req_pool_d;
  data_valid<=data_valid_d;
  data<=data_d;
  byte_en<=byte_en_d;
  data_error<=data_error_d;
  data_last<=data_last_d;
  data_offset<=data_offset_d;
  data_vc<=data_vc_d;
  data_port<=data_port_d;
  data_pool<=data_pool_d;
  data_parity<=data_parity_d;
  byte_en_parity<=byte_en_parity_d;
  fields_parity<=fields_parity_d;
  data_valid_parity<=data_valid_parity_d;
  sent_valid<=sent_valid_d;
  buffer_held<=buffer_held_d;
  uncertain<=uncertain_d;
  fault<=fault_d;
  req_pool_available<=req_pool_available_d;
  data_pool_available<=data_pool_available_d;
  req_vc_available<=req_vc_available_d;
  data_vc_available<=data_vc_available_d;
  hdr_ready<=hdr_ready_d;load_ready<=load_ready_d;
  local_req<=lreq;local_ack<=lack;credit_tx<=ctx;connection_fault<=cfault;
 end
 ualink_upli_connect connection(clk_i,rst_q,start_q,rx_prepared_q,peer_req_q,peer_ack_q,lreq,lack,ctx,crx,connected,cfault);
 ualink_upli_write_tx dut(
  .clk(clk_i),.beat_enable(connected),.credit_rx_enable(crx),.response_reserved(response_reserved_q),
  .hdr_ready(hdr_ready_d),.load_ready(load_ready_d),
  .rst(rst_q),
  .enable(enable_q),
  .hdr_valid(hdr_valid_q),
  .hdr_fields(hdr_fields_q),
  .hdr_atomic(hdr_atomic_q),
  .hdr_beats(hdr_beats_q),
  .hdr_vc(hdr_vc_q),
  .hdr_req_pool(hdr_req_pool_q),
  .hdr_data_pool(hdr_data_pool_q),
  .load_valid(load_valid_q),
  .load_offset(load_offset_q),
  .load_last(load_last_q),
  .load_poison(load_poison_q),
  .load_data(load_data_q),
  .load_be(load_be_q),
  .req_credit_valid(req_credit_valid_q),
  .req_credit_pool(req_credit_pool_q),
  .req_credit_vc(req_credit_vc_q),
  .req_credit_num(req_credit_num_q),
  .req_credit_init_done(req_credit_init_done_q),
  .data_credit_valid(data_credit_valid_q),
  .data_credit_pool(data_credit_pool_q),
  .data_credit_vc(data_credit_vc_q),
  .data_credit_num(data_credit_num_q),
  .data_credit_init_done(data_credit_init_done_q),
  .sent_ready(sent_ready_q),
  .req_valid(req_valid_d),
  .request_fields(request_fields_d),
  .request_atomic(request_atomic_d),
  .req_num_beats(req_num_beats_d),
  .req_vc(req_vc_d),
  .req_port(req_port_d),
  .req_pool(req_pool_d),
  .data_valid(data_valid_d),
  .data(data_d),
  .byte_en(byte_en_d),
  .data_error(data_error_d),
  .data_last(data_last_d),
  .data_offset(data_offset_d),
  .data_vc(data_vc_d),
  .data_port(data_port_d),
  .data_pool(data_pool_d),
  .data_parity(data_parity_d),
  .byte_en_parity(byte_en_parity_d),
  .fields_parity(fields_parity_d),
  .data_valid_parity(data_valid_parity_d),
  .sent_valid(sent_valid_d),
  .buffer_held(buffer_held_d),
  .uncertain(uncertain_d),
  .fault(fault_d),
  .req_pool_available(req_pool_available_d),
  .data_pool_available(data_pool_available_d),
  .req_vc_available(req_vc_available_d),
  .data_vc_available(data_vc_available_d)
);
endmodule
