`timescale 1ps/1ps
module timing_library_probe;
 reg c=0,d=0;
 wire q;
 FDRE #(.INIT(1'b0),.LOC("UNPLACED")) dut(.Q(q),.C(c),.CE(1'b1),.D(d),.R(1'b0));
 always #5000 c=~c;
 always @(q) if($time>200000 && $isunknown(q))
  $display("TIMING_LIBRARY_NOTIFIER_X_OBSERVED t=%0t",$time);
 initial begin
  // Wait for original vendor GSR; do not suppress notifier or timing checks.
  #200000;
`ifdef VIOLATE
  #4900 d=1;
  #200 d=0;
`else
  #2500 d=1;
  #5000 d=0;
`endif
  #20000;
  $display("TIMING_LIBRARY_PROBE_FINISHED q=%b",q);
  $finish;
 end
endmodule
