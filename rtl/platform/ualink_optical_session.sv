`timescale 1ns/1ps
// Carrier-local fail-stop/ownership. Never reset frame storage on PHY loss.
module ualink_optical_session #(parameter integer SLOT_COUNT=16)(
 input wire isolation_reset,app_clk,mac_tx_clk,mac_rx_clk,start,
 input wire native_tx_resetn,native_rx_resetn,native_core_tx_reset,native_core_rx_reset,
 output wire session_ready,output reg fault,
 input wire app_tx_valid,app_tx_last,output wire app_tx_ready,
 input wire [383:0] app_tx_data,input wire [47:0] app_tx_keep,
 output wire app_rx_valid,app_rx_last,input wire app_rx_ready,
 output wire [383:0] app_rx_data,output wire [47:0] app_rx_keep,
 output wire mac_tx_valid,mac_tx_last,input wire mac_tx_ready,
 output wire [383:0] mac_tx_data,output wire [65:0] mac_tx_keep_user,
 input wire mac_rx_valid,mac_rx_last,input wire [383:0] mac_rx_data,input wire [65:0] mac_rx_keep_user,
 output wire tx_boundary_pending,
 output reg [31:0] tx_tail_handshakes,rx_tail_handshakes,
 output wire [31:0] tx_published,tx_dropped,tx_bad,tx_to_boundary,
 output wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_to_boundary
);
 wire ar,txr,rxr,txwatch,rxwatch,txaxiswatch,app_tx_watch,app_rx_watch;
 wire txwatch_async,rxwatch_async,txaxiswatch_async,app_tx_watch_async,app_rx_watch_async;
 wire phy_tx_reset=!native_tx_resetn || native_core_tx_reset;
 wire phy_rx_reset=!native_rx_resetn || native_core_rx_reset;
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) app_reset(.src_arst(isolation_reset),.dest_clk(app_clk),.dest_arst(ar));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) tx_reset(.src_arst(isolation_reset),.dest_clk(mac_tx_clk),.dest_arst(txr));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) rx_reset(.src_arst(isolation_reset),.dest_clk(mac_rx_clk),.dest_arst(rxr));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) tx_watch(.src_arst(phy_tx_reset),.dest_clk(mac_tx_clk),.dest_arst(txwatch_async));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) rx_watch(.src_arst(phy_rx_reset),.dest_clk(mac_rx_clk),.dest_arst(rxwatch_async));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) tx_axis_watch(.src_arst(!native_tx_resetn),.dest_clk(mac_tx_clk),.dest_arst(txaxiswatch_async));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) app_watch_tx(.src_arst(phy_tx_reset),.dest_clk(app_clk),.dest_arst(app_tx_watch_async));
 xpm_cdc_async_rst #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.RST_ACTIVE_HIGH(1)) app_watch_rx(.src_arst(phy_rx_reset),.dest_clk(app_clk),.dest_arst(app_rx_watch_async));
 // A reset watcher asserts asynchronously. Retiming it as DATA prevents an
 // asynchronous PHY event from changing an unrelated ready/CE at a clock edge.
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) sync_txwatch(.src_clk(mac_tx_clk),.src_in(txwatch_async),.dest_clk(mac_tx_clk),.dest_out(txwatch));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) sync_rxwatch(.src_clk(mac_rx_clk),.src_in(rxwatch_async),.dest_clk(mac_rx_clk),.dest_out(rxwatch));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) sync_txaxiswatch(.src_clk(mac_tx_clk),.src_in(txaxiswatch_async),.dest_clk(mac_tx_clk),.dest_out(txaxiswatch));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) sync_app_tx_watch(.src_clk(app_clk),.src_in(app_tx_watch_async),.dest_clk(app_clk),.dest_out(app_tx_watch));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) sync_app_rx_watch(.src_clk(app_clk),.src_in(app_rx_watch_async),.dest_clk(app_clk),.dest_out(app_rx_watch));
 reg requested,tx_qualified,rx_qualified,tx_armed,rx_armed,tx_fault,rx_fault,tx_cancelled;
 wire request_tx,request_rx,fault_tx,fault_rx;
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) start_tx(.src_clk(app_clk),.src_in(requested),.dest_clk(mac_tx_clk),.dest_out(request_tx));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) start_rx(.src_clk(app_clk),.src_in(requested),.dest_clk(mac_rx_clk),.dest_out(request_rx));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) fault_to_tx(.src_clk(app_clk),.src_in(fault),.dest_clk(mac_tx_clk),.dest_out(fault_tx));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) fault_to_rx(.src_clk(app_clk),.src_in(fault),.dest_clk(mac_rx_clk),.dest_out(fault_rx));
 wire ta,tm,rm,ra,tf,tmf,rf,raf;
 wire [3:0] tx_status,rx_status;
 xpm_cdc_array_single #(.WIDTH(4),.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) status_tx(.src_clk(mac_tx_clk),.src_in({tx_armed,tm,tx_fault,tmf}),.dest_clk(app_clk),.dest_out(tx_status));
 xpm_cdc_array_single #(.WIDTH(4),.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) status_rx(.src_clk(mac_rx_clk),.src_in({rx_armed,rm,rx_fault,rf}),.dest_clk(app_clk),.dest_out(rx_status));
 assign session_ready=!ar && requested && !fault && tx_qualified && rx_qualified && ta && ra &&
   tx_status[3:2]==2'b11 && rx_status[3:2]==2'b11 && !app_tx_watch && !app_rx_watch;
 always @(posedge app_clk)begin
  if(ar)begin requested<=0;tx_qualified<=0;rx_qualified<=0;fault<=0;end
  else begin
   if(start)requested<=1;
   if(requested && !app_tx_watch)tx_qualified<=1;
   if(requested && !app_rx_watch)rx_qualified<=1;
   if((tx_qualified && app_tx_watch) || (rx_qualified && app_rx_watch) ||
      (|tx_status[1:0]) || (|rx_status[1:0]) || tf || raf)fault<=1;
  end
 end
 always @(posedge mac_tx_clk or posedge txr)begin
  if(txr)begin tx_armed<=0;tx_fault<=0;tx_cancelled<=0;end
  else begin
   if(request_tx && !txwatch && !tx_fault)tx_armed<=1;
   if(tx_armed && txwatch)tx_fault<=1;
   if(tx_armed && txaxiswatch)tx_cancelled<=1;
  end
 end
 always @(posedge mac_rx_clk or posedge rxr)begin
  if(rxr)begin rx_armed<=0;rx_fault<=0;end
  else begin
   if(request_rx && !rxwatch && !rx_fault)rx_armed<=1;
   if(rx_armed && rxwatch)rx_fault<=1;
  end
 end
 // Accepted app word is retained independently of session fault.
 reg [432:0] app_hold;
 reg app_hold_valid;
 wire fifo_tx_ready,core_tx_valid,core_tx_ready,core_tx_last;
 wire [432:0] core_tx_word;
 assign app_tx_ready=session_ready && (!app_hold_valid || fifo_tx_ready);
 wire app_push=app_tx_valid && app_tx_ready;
 wire app_pop=app_hold_valid && fifo_tx_ready;
 always @(posedge app_clk)begin
  if(ar)app_hold_valid<=0;
  else if(app_push)app_hold_valid<=1;
  else if(app_pop)app_hold_valid<=0;
  if(app_push)app_hold<={app_tx_last,app_tx_keep,app_tx_data};
 end
 axis_fifo #(.DEPTH(2),.DATA_WIDTH(433),.KEEP_ENABLE(0),.KEEP_WIDTH(1),.LAST_ENABLE(0),
  .ID_ENABLE(0),.ID_WIDTH(1),.DEST_ENABLE(0),.DEST_WIDTH(1),.USER_ENABLE(0),.USER_WIDTH(1),
  .RAM_PIPELINE(1),.OUTPUT_FIFO_ENABLE(0),.FRAME_FIFO(0)) tx_queue(
  .clk(app_clk),.rst(ar),.s_axis_tdata(app_hold),.s_axis_tvalid(app_hold_valid),.s_axis_tready(fifo_tx_ready),
  .s_axis_tkeep(1'b1),.s_axis_tlast(1'b1),.s_axis_tid(1'b0),.s_axis_tdest(1'b0),.s_axis_tuser(1'b0),
  .m_axis_tdata(core_tx_word),.m_axis_tvalid(core_tx_valid),.m_axis_tready(core_tx_ready),
  .m_axis_tkeep(),.m_axis_tlast(),.m_axis_tid(),.m_axis_tdest(),.m_axis_tuser(),
  .pause_req(1'b0),.pause_ack(),.status_depth(),.status_depth_commit(),.status_overflow(),.status_bad_frame(),.status_good_frame());
 wire core_rx_valid,core_rx_ready,core_rx_last;
 wire [383:0] core_rx_data;wire [47:0] core_rx_keep;
 wire [432:0] app_rx_word;
 assign {app_rx_last,app_rx_keep,app_rx_data}=app_rx_word;
 axis_fifo #(.DEPTH(2),.DATA_WIDTH(433),.KEEP_ENABLE(0),.KEEP_WIDTH(1),.LAST_ENABLE(0),
  .ID_ENABLE(0),.ID_WIDTH(1),.DEST_ENABLE(0),.DEST_WIDTH(1),.USER_ENABLE(0),.USER_WIDTH(1),
  .RAM_PIPELINE(1),.OUTPUT_FIFO_ENABLE(0),.FRAME_FIFO(0)) rx_queue(
  .clk(app_clk),.rst(ar),.s_axis_tdata({core_rx_last,core_rx_keep,core_rx_data}),.s_axis_tvalid(core_rx_valid),.s_axis_tready(core_rx_ready),
  .s_axis_tkeep(1'b1),.s_axis_tlast(1'b1),.s_axis_tid(1'b0),.s_axis_tdest(1'b0),.s_axis_tuser(1'b0),
  .m_axis_tdata(app_rx_word),.m_axis_tvalid(app_rx_valid),.m_axis_tready(app_rx_ready),
  .m_axis_tkeep(),.m_axis_tlast(),.m_axis_tid(),.m_axis_tdest(),.m_axis_tuser(),
  .pause_req(1'b0),.pause_ack(),.status_depth(),.status_depth_commit(),.status_overflow(),.status_bad_frame(),.status_good_frame());
 wire native_valid,native_last,native_ready;
 wire [383:0] native_data;wire [65:0] native_user;
 reg hold_valid;reg [450:0] hold_word;
 wire tx_allow=tx_armed && !txwatch && !tx_fault && !fault_tx && !tmf;
 wire rx_allow=rx_armed && !rxwatch && !rx_fault && !fault_rx && !rf;
 // Asynchronous reset only reaches a reset pin, never a normal AXIS gate.
 // Core loss leaves an existing offer intact. User reset cancels the offer
 // permission without clearing its separately retained payload reference.
 reg offer_permitted;
 wire offer_reset=txr || txaxiswatch_async;
 always @(posedge mac_tx_clk or posedge offer_reset)begin
  if(offer_reset)offer_permitted<=0;
  else if(!txaxiswatch && !tx_cancelled && !tx_fault && !fault_tx)offer_permitted<=1;
 end
 assign mac_tx_valid=offer_permitted && hold_valid;
 assign {mac_tx_last,mac_tx_keep_user,mac_tx_data}=hold_word;
 assign tx_boundary_pending=hold_valid || tx_cancelled;
 wire native_pop=mac_tx_valid && mac_tx_ready;
 assign native_ready=tx_allow && (!hold_valid || native_pop);
 wire native_push=native_valid && native_ready;
 always @(posedge mac_tx_clk or posedge txr)begin
  if(txr)begin hold_valid<=0;tx_tail_handshakes<=0;end
  else begin
   if(native_push)hold_valid<=1;else if(native_pop)hold_valid<=0;
   if(native_pop && mac_tx_last)tx_tail_handshakes<=tx_tail_handshakes+1'b1;
  end
 end
 always @(posedge mac_tx_clk)if(native_push)hold_word<={native_last,native_user,native_data};
 always @(posedge app_clk)begin
  if(ar)rx_tail_handshakes<=0;
  else if(app_rx_valid && app_rx_ready && app_rx_last)rx_tail_handshakes<=rx_tail_handshakes+1'b1;
 end
 ualink_mrmac_debug_datapath #(.SLOT_COUNT(SLOT_COUNT)) path(
  .arst(isolation_reset),.app_clk(app_clk),.mac_tx_clk(mac_tx_clk),.mac_rx_clk(mac_rx_clk),
  .app_tx_valid(core_tx_valid),.app_tx_ready(core_tx_ready),.app_tx_data(core_tx_word[383:0]),.app_tx_keep(core_tx_word[431:384]),.app_tx_last(core_tx_word[432]),
  .app_rx_valid(core_rx_valid),.app_rx_ready(core_rx_ready),.app_rx_data(core_rx_data),.app_rx_keep(core_rx_keep),.app_rx_last(core_rx_last),
  .mac_tx_valid(native_valid),.mac_tx_ready(native_ready),.mac_tx_data(native_data),.mac_tx_keep_user(native_user),.mac_tx_last(native_last),
  .mac_rx_valid(mac_rx_valid && rx_allow),.mac_rx_data(mac_rx_data),.mac_rx_keep_user(mac_rx_keep_user),.mac_rx_last(mac_rx_last),
  .tx_app_active(ta),.tx_mac_active(tm),.rx_mac_active(rm),.rx_app_active(ra),.tx_app_fault(tf),.tx_mac_fault(tmf),.rx_mac_fault(rf),.rx_app_fault(raf),
  .tx_published(tx_published),.tx_dropped(tx_dropped),.tx_bad(tx_bad),.tx_delivered(tx_to_boundary),
  .rx_published(rx_published),.rx_dropped(rx_dropped),.rx_bad(rx_bad),.rx_no_slot(rx_no_slot),.rx_resync(rx_resync),.rx_delivered(rx_to_boundary));
endmodule
