`timescale 1ns/1ps
module upli_connect_probe(
 input wire clk,rst,start,rx_prepared,peer_req,peer_ack,
 output reg local_req,local_ack,credit_tx,credit_rx,beat,fault
);
 wire clk_i;
 BUFG clock_buffer(.I(clk),.O(clk_i));
 reg [4:0] q;
 wire [5:0] d;
 always @(posedge clk_i)begin
  q<={rst,start,rx_prepared,peer_req,peer_ack};
  {local_req,local_ack,credit_tx,credit_rx,beat,fault}<=d;
 end
 ualink_upli_connect dut(clk_i,q[4],q[3],q[2],q[1],q[0],d[5],d[4],d[3],d[2],d[1],d[0]);
endmodule
