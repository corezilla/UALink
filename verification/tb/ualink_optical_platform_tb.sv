`timescale 1ns/1ps
// Actual vendor MAC/GTM models only. 16 forces below are the vendor integer serial bridge.
module ualink_optical_platform_tb;
reg clk=0;always #5 clk=~clk;reg rst_n=0;
reg fiber100_refclk_p=0;always #3.2 fiber100_refclk_p=~fiber100_refclk_p;
wire fiber100_refclk_n=~fiber100_refclk_p;
wire [3:0] fiber100_rxp,fiber100_rxn,fiber100_txp,fiber100_txn;
assign fiber100_rxp=fiber100_txp;assign fiber100_rxn=fiber100_txn;
reg [1:0] PRESENT=2,LOS=0;wire [1:0] LPMODE,Fiber_RST;
reg [383:0] app_tx_data=0;reg [47:0] app_tx_keep=0;
reg app_tx_valid=0,app_tx_last=0,app_rx_ready=0;
wire [383:0] app_rx_data;wire [47:0] app_rx_keep;
wire app_tx_ready,app_rx_valid,app_rx_last,app_ready,app_fault;
reg [17:0] awaddr[0:2],araddr[0:2];reg [31:0] wdata[0:2];reg [3:0] wstrb[0:2];
reg [2:0] awvalid=0,wvalid=0,bready=0,arvalid=0,rready=0;
wire [2:0] awready,wready,bvalid,arready,rvalid;
wire [1:0] bresp[0:2],rresp[0:2];wire [31:0] rdata[0:2];
ualink_optical_platform #(.BUILD_ID(64'hc300000000000001)) EXDES(
.clk(clk),
.rst_n(rst_n),
.local_awaddr(awaddr[0][11:0]),
.local_awprot(3'd0),
.local_awvalid(awvalid[0]),
.local_awready(awready[0]),
.local_wdata(wdata[0]),
.local_wstrb(wstrb[0]),
.local_wvalid(wvalid[0]),
.local_wready(wready[0]),
.local_bresp(bresp[0]),
.local_bvalid(bvalid[0]),
.local_bready(bready[0]),
.local_araddr(araddr[0][11:0]),
.local_arprot(3'd0),
.local_arvalid(arvalid[0]),
.local_arready(arready[0]),
.local_rdata(rdata[0]),
.local_rresp(rresp[0]),
.local_rvalid(rvalid[0]),
.local_rready(rready[0]),
.mac_awaddr(awaddr[1][15:0]),
.mac_awprot(3'd0),
.mac_awvalid(awvalid[1]),
.mac_awready(awready[1]),
.mac_wdata(wdata[1]),
.mac_wstrb(wstrb[1]),
.mac_wvalid(wvalid[1]),
.mac_wready(wready[1]),
.mac_bresp(bresp[1]),
.mac_bvalid(bvalid[1]),
.mac_bready(bready[1]),
.mac_araddr(araddr[1][15:0]),
.mac_arprot(3'd0),
.mac_arvalid(arvalid[1]),
.mac_arready(arready[1]),
.mac_rdata(rdata[1]),
.mac_rresp(rresp[1]),
.mac_rvalid(rvalid[1]),
.mac_rready(rready[1]),
.gt_awaddr(awaddr[2][17:0]),
.gt_awprot(3'd0),
.gt_awvalid(awvalid[2]),
.gt_awready(awready[2]),
.gt_wdata(wdata[2]),
.gt_wstrb(wstrb[2]),
.gt_wvalid(wvalid[2]),
.gt_wready(wready[2]),
.gt_bresp(bresp[2]),
.gt_bvalid(bvalid[2]),
.gt_bready(bready[2]),
.gt_araddr(araddr[2][17:0]),
.gt_arprot(3'd0),
.gt_arvalid(arvalid[2]),
.gt_arready(arready[2]),
.gt_rdata(rdata[2]),
.gt_rresp(rresp[2]),
.gt_rvalid(rvalid[2]),
.gt_rready(rready[2]),
.app_tx_data(app_tx_data),
.app_tx_keep(app_tx_keep),
.app_tx_valid(app_tx_valid),
.app_tx_last(app_tx_last),
.app_tx_ready(app_tx_ready),
.app_rx_data(app_rx_data),
.app_rx_keep(app_rx_keep),
.app_rx_valid(app_rx_valid),
.app_rx_last(app_rx_last),
.app_rx_ready(app_rx_ready),
.app_ready(app_ready),
.app_fault(app_fault),
.fiber100_refclk_p(fiber100_refclk_p),
.fiber100_refclk_n(fiber100_refclk_n),
.fiber100_rxp(fiber100_rxp),
.fiber100_rxn(fiber100_rxn),
.fiber100_txp(fiber100_txp),
.fiber100_txn(fiber100_txn),
.PRESENT(PRESENT),
.LOS(LOS),
.LPMODE(LPMODE),
.Fiber_RST(Fiber_RST));
integer gt_loopback_p_0;
integer gt_loopback_n_0;
integer gt_loopback_p_1;
integer gt_loopback_n_1;
integer gt_loopback_p_2;
integer gt_loopback_n_2;
integer gt_loopback_p_3;
integer gt_loopback_n_3;
initial begin
force gt_loopback_p_0=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH0_GTMTXP_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH0_GTMRXP_integer=gt_loopback_p_0;
force gt_loopback_n_0=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH0_GTMTXN_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH0_GTMRXN_integer=gt_loopback_n_0;
force gt_loopback_p_1=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH1_GTMTXP_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH1_GTMRXP_integer=gt_loopback_p_1;
force gt_loopback_n_1=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH1_GTMTXN_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH1_GTMRXN_integer=gt_loopback_n_1;
force gt_loopback_p_2=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH2_GTMTXP_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH2_GTMRXP_integer=gt_loopback_p_2;
force gt_loopback_n_2=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH2_GTMTXN_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH2_GTMRXN_integer=gt_loopback_n_2;
force gt_loopback_p_3=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH3_GTMTXP_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH3_GTMRXP_integer=gt_loopback_p_3;
force gt_loopback_n_3=EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH3_GTMTXN_integer;
force EXDES.phy.i_mrmac_100g_gtm_gtwiz_versal.inst.intf_quad_map_inst.quad_top_inst.gt_quad_base_0_inst.inst.quad_inst.CH3_GTMRXN_integer=gt_loopback_n_3;
end
task automatic tick;begin @(posedge clk);#1;end endtask
// Every channel handshake is observed independently; B/R are deliberately stalled.
task automatic wr(input integer b,input [17:0] addr,input [31:0] val,input [3:0] strb,input [1:0] expected);
 reg a,w;reg [1:0] held;
 begin
  @(negedge clk);awaddr[b]=addr;wdata[b]=val;wstrb[b]=strb;awvalid[b]=1;wvalid[b]=1;bready[b]=0;a=0;w=0;
  while(!a || !w)begin
   @(posedge clk);if(awvalid[b]&&awready[b])a=1;if(wvalid[b]&&wready[b])w=1;
   @(negedge clk);if(a)awvalid[b]=0;if(w)wvalid[b]=0;
  end
  while(!bvalid[b])tick();held=bresp[b];
  repeat(3)begin tick();if(!bvalid[b] || bresp[b]!==held)$fatal(1,"native B unstable");end
  if(held!==expected)$fatal(1,"bus%0d write %h resp=%h expected=%h",b,addr,held,expected);
  @(negedge clk);bready[b]=1;tick();@(negedge clk);bready[b]=0;
 end
endtask
task automatic rd(input integer b,input [17:0] addr,output [31:0] val,input [1:0] expected);
 reg [31:0] held;reg [1:0] resp;
 begin
  @(negedge clk);araddr[b]=addr;arvalid[b]=1;rready[b]=0;
  do @(posedge clk);while(!arready[b]);@(negedge clk);arvalid[b]=0;
  while(!rvalid[b])tick();held=rdata[b];resp=rresp[b];
  repeat(2)begin tick();if(!rvalid[b] || rdata[b]!==held || rresp[b]!==resp)$fatal(1,"native R unstable");end
  if(resp!==expected)$fatal(1,"bus%0d read %h resp=%h",b,addr,resp);val=held;
  @(negedge clk);rready[b]=1;tick();@(negedge clk);rready[b]=0;
 end
endtask
task automatic beat(input integer start_byte,input integer count,input integer seed,input bit last);
 integer j;
 begin
  @(negedge clk);app_tx_data=0;app_tx_keep=0;
  for(j=0;j<count;j=j+1)begin app_tx_data[8*j+:8]=(seed+start_byte+j)&255;app_tx_keep[j]=1;end
  app_tx_valid=1;app_tx_last=last;
  do @(posedge clk);while(!app_tx_ready);
  @(negedge clk);app_tx_valid=0;app_tx_last=0;
 end
endtask
integer lock_cycles=0,late_mac_reset_cycles=0;reg por_observed=0;
always @(posedge clk)begin
 if(!rst_n)begin lock_cycles=0;late_mac_reset_cycles=0;por_observed=0;end
 else if(!por_observed)begin
  if(EXDES.axis_locked_sync)lock_cycles=lock_cycles+1;else lock_cycles=0;
  if(EXDES.gt_done_sync && !EXDES.native_resetn)late_mac_reset_cycles=late_mac_reset_cycles+1;
  if(EXDES.phy_por_done)begin
   if(lock_cycles<400 || late_mac_reset_cycles<400 || !EXDES.native_resetn)
    $fatal(1,"PHY POR completed without actual lock and post-GT MAC reset pulse");
   por_observed=1;
  end
 end
end
integer rx_bytes=0,rx_frames=0,j;reg stalled=0;reg [432:0] previous;
always @(posedge clk)begin
 if(rst_n)begin
  if(stalled && (!app_rx_valid || {app_rx_last,app_rx_keep,app_rx_data}!==previous))$fatal(1,"RX stall changed held payload");
  stalled=app_rx_valid && !app_rx_ready;previous={app_rx_last,app_rx_keep,app_rx_data};
  if(app_rx_valid && app_rx_ready)begin
   if(app_rx_keep!==((rx_bytes==0)?48'hffffffffffff:48'hfff) || app_rx_last!==(rx_bytes==48))$fatal(1,"RX keep/last mismatch");
   for(j=0;j<48;j=j+1)if(app_rx_keep[j])begin
    if(app_rx_data[8*j+:8]!==((8'h71+rx_bytes)&255))$fatal(1,"RX byte oracle offset=%0d got=%h",rx_bytes,app_rx_data[8*j+:8]);
    rx_bytes=rx_bytes+1;
   end
   if(app_rx_last)rx_frames=rx_frames+1;
  end
 end
end
reg [31:0] value,tx_total,tx_good,rx_total,rx_good;
integer i;
initial begin
 for(i=0;i<3;i=i+1)begin awaddr[i]=0;araddr[i]=0;wdata[i]=0;wstrb[i]=0;end
 repeat(16)tick();rst_n=1;repeat(500)tick();
 rd(0,0,value,0);if(value!==32'h554f5054)$fatal(1,"UOPT identity");
 if(LPMODE!==0 || Fiber_RST!==3)$fatal(1,"module defaults");
 wr(0,'h10,0,15,0);
 wait(EXDES.reset_done[0]===1);$display("C30 actual GT done t=%0t",$time);
 value=0;while(!value[20])rd(0,'hc,value,0); // actual post-GT clock-domain qualification
 rd(1,0,value,0);$display("C30 real MRMAC version=%h t=%0t",value,$time);
 wr(1,4,'hfff,15,0);wr(1,8,'h40000a24,15,0);
 wr(1,'h10,'h33,15,0);wr(1,'hc,'h00400c03,15,0);
 wr(1,'hd0,0,15,0);wr(1,'h10d0,0,15,0);wr(1,'h20d0,0,15,0);wr(1,'h30d0,0,15,0);
 wr(1,4,0,15,0);wr(1,'h2c,1,15,0);
 rd(1,8,value,0);if(value!=='h40000a24)$fatal(1,"actual MODE readback %h",value);
 rd(1,'hc,value,0);if(value!=='h00400c03)$fatal(1,"actual TX readback %h",value);
 rd(1,'h10,value,0);if(value!=='h33)$fatal(1,"actual RX readback %h",value);
 rd(1,'hd0,value,0);if(value!==0)$fatal(1,"actual FEC readback");
 // Native GT bridge partial/unaligned requests rejected without native writes.
 wr(2,0,0,1,2);rd(2,1,value,3);
 value=0;while((value&'h7f)!=='h67)rd(0,'hc,value,0);
 wr(0,'h14,1,15,0);wait(app_ready===1);if(app_fault)$fatal(1,"fault at START");
 $display("C30 actual MAC configured, session ready t=%0t",$time);
 beat(0,48,'h31,0);beat(48,12,'h31,1); // explicit C12 first-tail resynchronization frame
 wait(EXDES.tx_tail_native==1);repeat(500)tick();
 beat(0,48,'h71,0);beat(48,12,'h71,1);
 wait(app_rx_valid===1);repeat(20)tick();@(negedge clk);app_rx_ready=1;
 wait(rx_frames==1);repeat(500)tick();
 if(rx_bytes!=60 || EXDES.tx_published!=2 || EXDES.rx_published!=1 || EXDES.rx_resync!=1 || EXDES.rx_tail_app!=1)$fatal(1,"C27 publication/oracle count mismatch");
 wr(1,'h2c,1,15,0);repeat(100)tick();
 rd(1,'h818,tx_total,0);rd(1,'h820,tx_good,0);rd(1,'he30,rx_total,0);rd(1,'he38,rx_good,0);
 if(tx_total!=2 || tx_good!=2 || rx_total!=2 || rx_good!=2)$fatal(1,"real MAC counters TX=%0d/%0d RX=%0d/%0d",tx_total,tx_good,rx_total,rx_good);
 rd(0,'hc,value,0);if(value[24:23]!=0 || app_fault)$fatal(1,"unexpected native management/data-phase fault");
 // Retain an unpublished frame reference across real MAC soft-reset/link loss.
 for(i=0;i<8;i=i+1)beat(i*48,48,'h91,0);
 if(EXDES.session.path.tx_frames.wr_busy_slots==0)$fatal(1,"partial frame owner missing");
 wr(1,4,'hfff,15,0);wait(app_fault===1);repeat(100)tick();
 if(app_ready || EXDES.session.path.tx_frames.wr_busy_slots==0 || EXDES.tx_published!=2)$fatal(1,"link fault freed partial frame");
 wr(1,4,0,15,0);repeat(500)tick();wr(0,'h14,1,15,2);wr(0,'h10,1,15,2);
 if(!app_fault || !EXDES.session_fault || app_ready || EXDES.session.path.tx_frames.wr_busy_slots==0)$fatal(1,"native reset/retry reopened epoch");
 $display("PASS OPTICAL_PLATFORM real_MAC_GTM native_CSR_readback tx=2 tx_good=2 rx=2 rx_good=2 checked_bytes=60 C27_warmup_resync=1 held_RX backpressure partial_buffer_retained_on_real_MAC_reset");$finish;
end
initial begin #3000000;$fatal(1,"C30 native platform timeout status=%h GT=%h aligned=%b session=%b fault=%b",EXDES.control.status,EXDES.reset_done,EXDES.rx_aligned,EXDES.session_ready,app_fault);end
endmodule
