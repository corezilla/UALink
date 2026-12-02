`timescale 1ns/1ps
// Registered external boundary; 250 MHz is a leaf measurement target only.
module upli_credit_probe(
 input wire clk, rst,
 input wire credit_valid, credit_pool, credit_init_done,
 input wire [1:0] credit_vc, credit_num,
 input wire issue_valid, issue_pool,
 input wire [1:0] issue_vc,
 output reg can_issue, init_complete, fault,
 output reg [7:0] pool_credits,
 output reg [31:0] vc_credits
);
 reg rst_q, cv_q, cp_q, done_q, iv_q, ip_q;
 reg [1:0] cvc_q, num_q, ivc_q;
 wire can_d, init_d, fault_d;
 wire [7:0] pool_d;
 wire [31:0] vcs_d;
 always @(posedge clk) begin
  rst_q<=rst; cv_q<=credit_valid; cp_q<=credit_pool; done_q<=credit_init_done;
  cvc_q<=credit_vc; num_q<=credit_num; iv_q<=issue_valid; ip_q<=issue_pool; ivc_q<=issue_vc;
  can_issue<=can_d; init_complete<=init_d; fault<=fault_d;
  pool_credits<=pool_d; vc_credits<=vcs_d;
 end
 ualink_upli_tx_credit dut(
  .clk(clk),.rst(rst_q),.credit_valid(cv_q),.credit_pool(cp_q),
  .credit_vc(cvc_q),.credit_num(num_q),.credit_init_done(done_q),
  .issue_valid(iv_q),.issue_pool(ip_q),.issue_vc(ivc_q),
  .can_issue(can_d),.pool_credits(pool_d),.vc_credits(vcs_d),
  .init_complete(init_d),.fault(fault_d)
 );
endmodule
