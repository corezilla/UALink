`timescale 1ns/1ps
// Common2.0 4.1..4.3. Local synchronous role, not a PHY/clock gating block.
module ualink_upli_connect #(
 parameter integer ORIGINATOR=1,
 parameter integer WAIT_FOR_ORIGINATOR=0
)(
 input wire clk,rst,start,rx_prepared,peer_clk_req,peer_clk_ack,
 output reg local_clk_req,local_clk_ack,
 output wire credit_tx_enable,credit_rx_enable,beat_enable,
 output reg fault
);
 reg armed,seen_req,seen_ack;
 reg credit_tx_q,beat_q;
 assign credit_tx_enable=!rst && !fault && credit_tx_q;
 assign credit_rx_enable=!rst && !fault && local_clk_ack;
 assign beat_enable=!rst && !fault && beat_q;
 always @(posedge clk) begin
  if(rst) begin
   armed<=0;seen_req<=0;seen_ack<=0;fault<=0;
   local_clk_req<=0;local_clk_ack<=0;
   credit_tx_q<=0;beat_q<=0;
  end else begin
   armed<=1;
   seen_req<=seen_req|peer_clk_req;
   seen_ack<=seen_ack|peer_clk_ack;
   if((seen_req && !peer_clk_req) || (seen_ack && !peer_clk_ack) ||
      (local_clk_ack && !rx_prepared))fault<=1;
   if(armed && !fault) begin
    if(start && (ORIGINATOR || !WAIT_FOR_ORIGINATOR || peer_clk_req))local_clk_req<=1;
    if(peer_clk_req && rx_prepared)local_clk_ack<=1;
   end
   credit_tx_q<=local_clk_req && peer_clk_ack;
   beat_q<=local_clk_req && peer_clk_ack && local_clk_ack && peer_clk_req;
  end
 end
 // synthesis translate_off
 initial if((ORIGINATOR!=0 && ORIGINATOR!=1) ||
            (WAIT_FOR_ORIGINATOR!=0 && WAIT_FOR_ORIGINATOR!=1))$fatal(1,"invalid connection role");
 // synthesis translate_on
endmodule
