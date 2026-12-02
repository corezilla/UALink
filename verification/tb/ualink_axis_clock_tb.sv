`timescale 1ps/1ps
// Actual generated Clocking Wizard/Unisim only. Read model state, never force it.
module ualink_axis_clock_tb;
 reg clk=0;always #5000 clk=~clk;
 wire axis_clk;
 mrmac_100g_gtm_axis_clk_wiz_0 CW(.clk_in1(clk),.clk_out1(axis_clk));
 time previous,now;
 integer measured=0;
 initial begin
  #2000000;
  if(CW.inst.clock_primitive_inst.MMCME5_inst.BANDWIDTH_REG!="LOW")$fatal(1,"actual generated bandwidth is not LOW");
  if(CW.inst.clock_primitive_inst.MMCME5_inst.BANDWIDTH_REG==CW.inst.clock_primitive_inst.MMCME5_inst.BANDWIDTH_LOW)
   $fatal(1,"model no longer reproduces string-vs-enum warning condition; review tool version");
  @(posedge axis_clk);previous=$time;
  repeat(100)begin
   @(posedge axis_clk);now=$time;
   if(now-previous!=2560)$fatal(1,"actual axis clock period=%0t",now-previous);
   previous=now;measured=measured+1;
  end
  $display("PASS AXIS_CLOCK bandwidth=LOW fraction_model_warning_reproduced cycles=%0d period_ps=2560 no_model_patch",measured);
  $finish;
 end
 initial begin #100000000;$fatal(1,"axis clock timeout");end
endmodule
