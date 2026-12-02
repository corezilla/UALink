`timescale 1ns/1ps
module ualink_optical_control_tb;
reg clk=0;always #5 clk=~clk;reg rst_n=0;
reg [11:0] csr_awaddr=0;
reg [2:0] csr_awprot=0;
reg csr_awvalid;
wire csr_awready;
reg [31:0] csr_wdata=0;
reg [3:0] csr_wstrb=0;
reg csr_wvalid;
wire csr_wready;
wire [1:0] csr_bresp;
wire csr_bvalid;
reg csr_bready=0;
reg [11:0] csr_araddr=0;
reg [2:0] csr_arprot=0;
reg csr_arvalid;
wire csr_arready;
wire [31:0] csr_rdata;
wire [1:0] csr_rresp;
wire csr_rvalid;
reg csr_rready=0;
reg [9:0] phy_raw=0;
reg axis_clock_locked=1,phy_por_done=1;
reg [1:0] native_error_events=0;
reg [1:0] present_raw=2,los_raw=1;
reg session_ready=0,session_fault=0,tx_pending=0;
reg mac_quarantined=0,gt_quarantined=0,mac_native_pending=0,gt_native_pending=0;
wire started,gt_reset,link_fault,app_ready,app_fault;
ualink_optical_control #(.BUILD_ID(64'h0123456789abcdef)) dut(.*);
 task automatic tick;begin @(posedge clk);#1;end endtask
 task automatic wr(input [11:0] addr,input [31:0] value,input [3:0] strb,input [1:0] resp);
  reg a,w;reg [1:0] held;
  begin
   @(negedge clk);csr_awaddr=addr;csr_awvalid=1;csr_wdata=value;csr_wstrb=strb;csr_wvalid=0;csr_bready=0;a=0;w=0;
   // AW deliberately arrives before W, including channel-register buffering.
   do begin @(posedge clk);if(csr_awready)a=1;end while(!a);
   @(negedge clk);csr_awvalid=0;repeat(3)tick();
   @(negedge clk);csr_wvalid=1;
   do begin @(posedge clk);if(csr_wready)w=1;end while(!w);
   @(negedge clk);csr_wvalid=0;
   while(!csr_bvalid)tick();held=csr_bresp;
   repeat(3)begin tick();if(!csr_bvalid || csr_bresp!==held)$fatal(1,"B response stalled instability");end
   if(held!==resp)$fatal(1,"write addr=%h got=%h expected=%h",addr,held,resp);
   @(negedge clk);csr_bready=1;tick();@(negedge clk);csr_bready=0;
  end
 endtask
 task automatic rd(input [11:0] addr,output [31:0] value,input [1:0] resp);
  reg [31:0] held;reg [1:0] heldresp;
  begin
   @(negedge clk);csr_araddr=addr;csr_arvalid=1;csr_rready=0;
   do @(posedge clk);while(!csr_arready);
   @(negedge clk);csr_arvalid=0;
   while(!csr_rvalid)tick();held=csr_rdata;heldresp=csr_rresp;
   repeat(2)begin tick();if(!csr_rvalid || csr_rdata!==held || csr_rresp!==heldresp)$fatal(1,"R response stalled instability");end
   if(heldresp!==resp)$fatal(1,"read response %h",addr);value=held;
   @(negedge clk);csr_rready=1;tick();@(negedge clk);csr_rready=0;
  end
 endtask
 reg [31:0] value;
 initial begin
  #1;csr_awvalid=0;csr_wvalid=0;csr_arvalid=0;
  repeat(8)tick();rst_n=1;repeat(8)tick();
  rd(0,value,0);if(value!=32'h554f5054)$fatal(1,"optical identity");
  rd('h30,value,0);if(value!=32'h89abcdef)$fatal(1,"optical build");
  if(!gt_reset || started || app_ready)$fatal(1,"initial safety state");
  wr('h10,0,15,2); // min hold not met, never release early.
  if(!gt_reset)$fatal(1,"early GT reset release");
  wr('h14,1,15,2);wr('h10,0,0,0);if(!gt_reset)$fatal(1,"zero strb changed reset");
  rd('h18,value,0);if(value!=2)$fatal(1,"PRESENT raw polarity changed");
  rd('h1c,value,0);if(value!=1)$fatal(1,"LOS raw polarity changed");
  rd('h20,value,0);if(value!=12)$fatal(1,"module static defaults");
  wr(0,0,15,2);rd('hffc,value,3);rd(1,value,3);wr(1,0,15,3);
  repeat(420)tick();
  mac_native_pending=1;wr('h10,0,15,2);if(!gt_reset)$fatal(1,"reset crossed native pending");mac_native_pending=0;
  wr('h10,0,1,2);wr('h10,2,15,2);wr('h10,0,15,0);if(gt_reset)$fatal(1,"GT release failed");
  phy_raw=10'h067;repeat(8)tick();
  gt_quarantined=1;wr('h14,1,15,2);wr('h10,1,15,2);if(started || gt_reset)$fatal(1,"guard quarantine bypass");gt_quarantined=0;
  session_fault=1;wr('h14,1,15,2);session_fault=0;
  gt_native_pending=1;wr('h14,1,15,2);gt_native_pending=0;
  wr('h14,1,1,2);wr('h14,1,0,0);if(started)$fatal(1,"partial/zero START executed");
  wr('h14,1,15,2); // post-GT settling interval still incomplete
  repeat(420)tick();rd('hc,value,0);if(!value[20])$fatal(1,"post GT settling flag missing");
  wr('h14,1,15,0);if(!started || app_ready)$fatal(1,"START reply pretended session ready");
  session_ready=1;repeat(4)tick();if(!app_ready || app_fault)$fatal(1,"actual session qualification missing");
  wr('h10,1,15,2);if(gt_reset)$fatal(1,"runtime GT reset allowed");
  phy_raw[7]=1;repeat(8)tick();phy_raw[7]=0;repeat(8)tick();
  rd('hc,value,0);if(!value[10] || !app_ready)$fatal(1,"observed error sample semantics");
  phy_raw[5]=0;repeat(8)tick();
  if(!link_fault || !app_fault || app_ready)$fatal(1,"link loss did not close new admission");
  phy_raw[5]=1;repeat(8)tick();wr('h14,1,15,2);
  if(!link_fault || app_ready)$fatal(1,"retraining/retry cleared sticky epoch");
  tx_pending=1;mac_native_pending=1;mac_quarantined=1;repeat(8)tick();
  rd('hc,value,0);if(!value[9] || !value[13] || !value[15])$fatal(1,"pending/quarantine disappeared from status");
  // Only a coordinated global epoch reset may clear state. Fixture resets all owners.
  rst_n=0;phy_raw=0;session_ready=0;session_fault=0;tx_pending=0;mac_native_pending=0;mac_quarantined=0;
  repeat(16)tick();rst_n=1;repeat(8)tick();
  if(started || link_fault || !gt_reset)$fatal(1,"coordinated epoch reset failed");
  wr('h10,0,15,2);
  repeat(420)tick();wr('h10,0,15,0);phy_raw=10'h067;repeat(420)tick();
  native_error_events=1;tick();native_error_events=0;repeat(4)tick();
  rd('hc,value,0);if(!value[23] || value[24] || !app_fault)$fatal(1,"native MAC posted error not retained");
  wr('h14,1,15,2);wr('h10,1,15,2);if(started)$fatal(1,"native error permitted START");
  native_error_events=2;tick();native_error_events=0;repeat(4)tick();
  rd('hc,value,0);if(!value[23] || !value[24])$fatal(1,"native GT posted error not retained");
  rst_n=0;phy_raw=0;repeat(16)tick();rst_n=1;repeat(8)tick();
  rd('hc,value,0);if(value[24:23]!=0 || app_fault)$fatal(1,"coordinated reset failed to clear native error epoch");
  $display("PASS OPTICAL_CONTROL real_XPM_HIFM hold400 native_owner_freeze START_request_not_done sticky_loss raw_GPIO_no_polarity_guess");$finish;
 end
 initial begin #1000000;$fatal(1,"optical control timeout");end
endmodule
