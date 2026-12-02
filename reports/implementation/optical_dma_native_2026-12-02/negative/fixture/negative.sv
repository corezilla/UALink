`timescale 1ns/1ps
// Actual vendor MAC/GTM models only. 16 forces below are the vendor integer serial bridge.
module ualink_optical_dma_native_tb;
reg clk=0;always #5 clk=~clk;reg rst_n=0;
reg fiber100_refclk_p=0;always #3.2 fiber100_refclk_p=~fiber100_refclk_p;
wire fiber100_refclk_n=~fiber100_refclk_p;
wire [3:0] fiber100_rxp,fiber100_rxn,fiber100_txp,fiber100_txn;
assign fiber100_rxp=fiber100_txp;assign fiber100_rxn=fiber100_txn;
reg [1:0] PRESENT=2,LOS=0;wire [1:0] LPMODE,Fiber_RST;
wire [383:0] app_tx_data;wire [47:0] app_tx_keep;
wire app_tx_valid,app_tx_last,app_rx_ready;
wire [383:0] app_rx_data;wire [47:0] app_rx_keep;
wire app_tx_ready,app_rx_valid,app_rx_last,app_ready,app_fault;
reg [17:0] awaddr[0:3],araddr[0:3];reg [31:0] wdata[0:3];reg [3:0] wstrb[0:3];
reg [3:0] awvalid=0,wvalid=0,bready=0,arvalid=0,rready=0;
wire [3:0] awready,wready,bvalid,arready,rvalid;
wire [1:0] bresp[0:3],rresp[0:3];wire [31:0] rdata[0:3];
ualink_optical_platform #(.BUILD_ID(64'h98c7a59a4a39b58d)) EXDES(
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
 wire [3:0] txmem_arid;
 wire [63:0] txmem_araddr;
 wire [7:0] txmem_arlen;
 wire [2:0] txmem_arsize;
 wire [1:0] txmem_arburst;
 wire  txmem_arlock;
 wire [3:0] txmem_arcache;
 wire [2:0] txmem_arprot;
 wire  txmem_arvalid;
 wire  txmem_arready;
 reg [3:0] txmem_rid=0;
 reg [511:0] txmem_rdata=0;
 reg [1:0] txmem_rresp=0;
 reg  txmem_rlast=0;
 reg  txmem_rvalid=0;
 wire  txmem_rready;
 wire [3:0] rxmem_awid;
 wire [63:0] rxmem_awaddr;
 wire [7:0] rxmem_awlen;
 wire [2:0] rxmem_awsize;
 wire [1:0] rxmem_awburst;
 wire  rxmem_awlock;
 wire [3:0] rxmem_awcache;
 wire [2:0] rxmem_awprot;
 wire  rxmem_awvalid;
 wire  rxmem_awready;
 wire [511:0] rxmem_wdata;
 wire [63:0] rxmem_wstrb;
 wire  rxmem_wlast;
 wire  rxmem_wvalid;
 wire  rxmem_wready;
 reg [3:0] rxmem_bid=0;
 reg [1:0] rxmem_bresp=0;
 reg  rxmem_bvalid=0;
 wire  rxmem_bready;
 wire [3:0] rxmem_arid;
 wire [63:0] rxmem_araddr;
 wire [7:0] rxmem_arlen;
 wire [2:0] rxmem_arsize;
 wire [1:0] rxmem_arburst;
 wire  rxmem_arlock;
 wire [3:0] rxmem_arcache;
 wire [2:0] rxmem_arprot;
 wire  rxmem_arvalid;
 wire  rxmem_arready;
 reg [3:0] rxmem_rid=0;
 reg [511:0] rxmem_rdata=0;
 reg [1:0] rxmem_rresp=0;
 reg  rxmem_rlast=0;
 reg  rxmem_rvalid=0;
ualink_optical_dma_bd #(.BUILD_ID_HI(32'h98c7a59a),.BUILD_ID_LO(32'h4a39b58d)) DMA(
.clk(clk),
.rst_n(rst_n),
.optical_ready(app_ready),
.optical_fault(app_fault),
.csr_awaddr(awaddr[3][11:0]),
.csr_awprot(3'd0),
.csr_awvalid(awvalid[3]),
.csr_awready(awready[3]),
.csr_wdata(wdata[3]),
.csr_wstrb(wstrb[3]),
.csr_wvalid(wvalid[3]),
.csr_wready(wready[3]),
.csr_bresp(bresp[3]),
.csr_bvalid(bvalid[3]),
.csr_bready(bready[3]),
.csr_araddr(araddr[3][11:0]),
.csr_arprot(3'd0),
.csr_arvalid(arvalid[3]),
.csr_arready(arready[3]),
.csr_rdata(rdata[3]),
.csr_rresp(rresp[3]),
.csr_rvalid(rvalid[3]),
.csr_rready(rready[3]),
.txmem_arid(txmem_arid),
.txmem_araddr(txmem_araddr),
.txmem_arlen(txmem_arlen),
.txmem_arsize(txmem_arsize),
.txmem_arburst(txmem_arburst),
.txmem_arlock(txmem_arlock),
.txmem_arcache(txmem_arcache),
.txmem_arprot(txmem_arprot),
.txmem_arvalid(txmem_arvalid),
.txmem_arready(txmem_arready),
.txmem_rid(txmem_rid),
.txmem_rdata(txmem_rdata),
.txmem_rresp(txmem_rresp),
.txmem_rlast(txmem_rlast),
.txmem_rvalid(txmem_rvalid),
.txmem_rready(txmem_rready),
.rxmem_awid(rxmem_awid),
.rxmem_awaddr(rxmem_awaddr),
.rxmem_awlen(rxmem_awlen),
.rxmem_awsize(rxmem_awsize),
.rxmem_awburst(rxmem_awburst),
.rxmem_awlock(rxmem_awlock),
.rxmem_awcache(rxmem_awcache),
.rxmem_awprot(rxmem_awprot),
.rxmem_awvalid(rxmem_awvalid),
.rxmem_awready(rxmem_awready),
.rxmem_wdata(rxmem_wdata),
.rxmem_wstrb(rxmem_wstrb),
.rxmem_wlast(rxmem_wlast),
.rxmem_wvalid(rxmem_wvalid),
.rxmem_wready(rxmem_wready),
.rxmem_bid(rxmem_bid),
.rxmem_bresp(rxmem_bresp),
.rxmem_bvalid(rxmem_bvalid),
.rxmem_bready(rxmem_bready),
.rxmem_arid(rxmem_arid),
.rxmem_araddr(rxmem_araddr),
.rxmem_arlen(rxmem_arlen),
.rxmem_arsize(rxmem_arsize),
.rxmem_arburst(rxmem_arburst),
.rxmem_arlock(rxmem_arlock),
.rxmem_arcache(rxmem_arcache),
.rxmem_arprot(rxmem_arprot),
.rxmem_arvalid(rxmem_arvalid),
.rxmem_arready(rxmem_arready),
.rxmem_rid(rxmem_rid),
.rxmem_rdata(rxmem_rdata),
.rxmem_rresp(rxmem_rresp),
.rxmem_rlast(rxmem_rlast),
.rxmem_rvalid(rxmem_rvalid),
.rxmem_rready(rxmem_rready),
.app_tx_data(app_tx_data),
.app_tx_keep(app_tx_keep),
.app_tx_valid(app_tx_valid),
.app_tx_ready(app_tx_ready),
.app_tx_last(app_tx_last),
.app_rx_data(app_rx_data),
.app_rx_keep(app_rx_keep),
.app_rx_valid(app_rx_valid),
.app_rx_ready(app_rx_ready),
.app_rx_last(app_rx_last));
 integer cycles=0,tx_ar_count=0,tx_tails=0,rx_tails=0,write_bytes=0;
 reg allow_tx_ar=1,allow_aw=1,allow_w=1,allow_fence=1,allow_r=1;
 // Independent, deterministic source bytes with a complete Ethernet test header.
 function automatic [7:0] octet(input [63:0] addr);
  reg [63:0] off;integer pos;
  off=addr-64'h9fc000000;pos=-1;
  if(off<60)pos=int'(off);
  else if(off>=4096 && off<4156)pos=int'(off-4096);
  else if(off>=8128 && off<9642)pos=int'(off-8128);
  else if(off>=12288 && off<12348)pos=int'(off-12288);
  case(pos)
   0,6:octet=2;1,2,3,4,7,8,9,10:octet=0;5:octet=1;11:octet=2;12:octet=8'h88;13:octet=8'hb5;
   default:octet=8'((addr ^ (addr>>7) ^ (addr>>32) ^ 64'hb3)*37);
  endcase
 endfunction
 reg tx_active=0;reg [63:0] tx_ptr=0;integer tx_left=0;
 assign txmem_arready=allow_tx_ar && !tx_active && cycles%5!=1;
 reg aw_seen=0,w_done=0;reg [63:0] aw_base=0;integer aw_beats=0,w_count=0;
 reg [511:0] words[0:7];reg [7:0] memory[0:16383];
 reg fence_pending=0;reg [63:0] fence_address=0;
 assign rxmem_awready=allow_aw && !aw_seen && cycles%5!=2;
 assign rxmem_wready=allow_w && !w_done && cycles%7!=3;
 assign rxmem_arready=allow_fence && !fence_pending;
 integer expected_n=60,tx_seen=0;reg [63:0] expected_source=64'h9fc000000;
 reg held_aw=0,held_w=0,held_ar=0;reg [81:0] old_aw;reg [576:0] old_w;reg [80:0] old_ar;
 reg held_tx=0;reg [432:0] held_tx_word;
 always @(posedge clk)begin
  cycles<=cycles+1;
  if(!rst_n)begin
   tx_active<=0;txmem_rvalid<=0;tx_ar_count<=0;tx_tails<=0;rx_tails<=0;tx_seen<=0;
   aw_seen<=0;w_done<=0;w_count<=0;rxmem_bvalid<=0;fence_pending<=0;rxmem_rvalid<=0;write_bytes<=0;held_tx<=0;held_aw<=0;held_w<=0;held_ar<=0;
  end else begin
   if(held_aw && (!rxmem_awvalid || {rxmem_awid,rxmem_awaddr,rxmem_awlen,rxmem_awsize,rxmem_awburst,rxmem_awlock}!==old_aw))$fatal(1,"held AW changed");
   if(held_w && (!rxmem_wvalid || {rxmem_wlast,rxmem_wstrb,rxmem_wdata}!==old_w))$fatal(1,"held W changed");
   if(held_ar && (!rxmem_arvalid || {rxmem_arid,rxmem_araddr,rxmem_arlen,rxmem_arsize,rxmem_arburst}!==old_ar))$fatal(1,"held fence AR changed");
   held_aw<=rxmem_awvalid && !rxmem_awready;old_aw<={rxmem_awid,rxmem_awaddr,rxmem_awlen,rxmem_awsize,rxmem_awburst,rxmem_awlock};
   held_w<=rxmem_wvalid && !rxmem_wready;old_w<={rxmem_wlast,rxmem_wstrb,rxmem_wdata};
   held_ar<=rxmem_arvalid && !rxmem_arready;old_ar<={rxmem_arid,rxmem_araddr,rxmem_arlen,rxmem_arsize,rxmem_arburst};
   if(held_tx && (!app_tx_valid || {app_tx_last,app_tx_keep,app_tx_data}!==held_tx_word))$fatal(1,"held APP offer changed");
   held_tx<=app_tx_valid && !app_tx_ready;held_tx_word<={app_tx_last,app_tx_keep,app_tx_data};
   if(txmem_arvalid && txmem_arready)begin
    if(txmem_arid!=0 || txmem_arsize!=6 || txmem_arburst!=1 || txmem_arlen>7 || txmem_araddr[5:0]!=0 || int'(txmem_araddr[11:0])+(int'(txmem_arlen)+1)*64>4096)$fatal(1,"bad TX DMA geometry");
    if(txmem_araddr<{expected_source[63:6],6'b0} || {1'b0,txmem_araddr}+((65'(txmem_arlen)+1)<<6)>((({1'b0,expected_source}+65'(expected_n)+63)>>6)<<6))$fatal(1,"TX physical DDR address outside complete source frame");
    tx_active<=1;tx_ptr<=txmem_araddr;tx_left<=int'(txmem_arlen)+1;tx_ar_count<=tx_ar_count+1;
   end
   if(tx_active && !txmem_rvalid && cycles%4!=0)begin
    txmem_rvalid<=1;txmem_rlast<=tx_left==1;
    for(integer b=0;b<64;b=b+1)txmem_rdata[b*8+:8]<=octet(tx_ptr+64'(b));
   end
   if(txmem_rvalid && txmem_rready)begin
    txmem_rvalid<=0;tx_ptr<=tx_ptr+64;tx_left<=tx_left-1;if(tx_left==1)tx_active<=0;
   end
   if(app_tx_valid && app_tx_ready)begin
    for(integer b=0;b<48;b=b+1)if(app_tx_keep[b])begin
     if(app_tx_data[b*8+:8]!==octet(expected_source+64'(tx_seen+b)))$fatal(1,"TX independent byte mismatch");
    end
    if(app_tx_last)begin
     if(tx_seen+$countones(app_tx_keep)!=expected_n)$fatal(1,"wrong TX frame length");
     tx_seen<=0;tx_tails<=tx_tails+1;
    end else tx_seen<=tx_seen+48;
   end
   if(app_rx_valid && app_rx_ready && app_rx_last)rx_tails<=rx_tails+1;
   if(rxmem_awvalid && rxmem_awready)begin
    if(rx_tails==0 || rxmem_awid!=0 || rxmem_awsize!=6 || rxmem_awburst!=1 || rxmem_awlen>7 || rxmem_awaddr[5:0]!=0 || int'(rxmem_awaddr[11:0])+(int'(rxmem_awlen)+1)*64>4096)$fatal(1,"RX write before capture/invalid geometry");
    if(rxmem_awaddr<expected_target || {1'b0,rxmem_awaddr}+((65'(rxmem_awlen)+1)<<6)>{1'b0,expected_target}+65'(((expected_rx_n+63)/64)*64))$fatal(1,"RX physical DDR address outside complete target frame");
    aw_seen<=1;aw_base<=rxmem_awaddr;aw_beats<=int'(rxmem_awlen)+1;
   end
   if(rxmem_wvalid && rxmem_wready)begin
    if(rxmem_wstrb!==~64'b0 || w_count>=8)$fatal(1,"RX BE/overflow");
    words[w_count]<=rxmem_wdata;w_count<=w_count+1;write_bytes<=write_bytes+64;
    if(rxmem_wlast)w_done<=1;
   end
   if(aw_seen && w_done && !rxmem_bvalid)begin
    if(w_count!=aw_beats)$fatal(1,"AW/W mismatch");
    for(integer b=0;b<512;b=b+1)if(b<w_count*64)memory[int'(aw_base-64'h9fe000000)+b]<=words[b/64][(b%64)*8+:8];
    rxmem_bvalid<=1;
   end
   if(rxmem_bvalid && rxmem_bready)begin rxmem_bvalid<=0;aw_seen<=0;w_done<=0;w_count<=0;end
   if(rxmem_arvalid && rxmem_arready)begin
    if(aw_seen || rxmem_bvalid || rxmem_arid!=0 || rxmem_arlen!=0 || rxmem_arsize!=6 || rxmem_arburst!=1 || rxmem_araddr!==expected_target+64'(((expected_rx_n+63)/64)*64)-64)$fatal(1,"premature/wrong physical fence");
    fence_pending<=1;fence_address<=rxmem_araddr;
   end
   if(fence_pending && !rxmem_rvalid && allow_r)begin
    rxmem_rvalid<=1;rxmem_rlast<=1;
    for(integer b=0;b<64;b=b+1)rxmem_rdata[b*8+:8]<=memory[int'(fence_address-64'h9fe000000)+b];
   end
   if(rxmem_rvalid && rxmem_rready)begin rxmem_rvalid<=0;fence_pending<=0;end
  end
 end

 reg [63:0] expected_target=64'h9fe000000;
 integer rx_seen=0,rx_checked=0,expected_rx_n=60,checked_ddr=0;
 reg [63:0] expected_rx_source=64'h9fc001001;
 reg held_rx=0;reg [432:0] old_rx;
 always @(posedge clk)if(rst_n)begin
  if(held_rx && (!app_rx_valid || {app_rx_last,app_rx_keep,app_rx_data}!==old_rx))$fatal(1,"real native held RX changed");
  held_rx<=app_rx_valid && !app_rx_ready;old_rx<={app_rx_last,app_rx_keep,app_rx_data};
  if(app_rx_valid && app_rx_ready)begin
   if(app_rx_keep!==(~48'b0>>(48-((expected_rx_n-rx_seen)>=48?48:expected_rx_n-rx_seen))) || app_rx_last!==(rx_seen+48>=expected_rx_n))$fatal(1,"real native RX length/keep/last mismatch");
   for(integer b=0;b<48;b=b+1)if(app_rx_keep[b])begin
    if(app_rx_data[b*8+:8]!==octet(expected_rx_source+64'(rx_seen+b)))$fatal(1,"real native RX byte mismatch %0d",rx_seen+b);
   end
   rx_checked<=rx_checked+$countones(app_rx_keep);if(app_rx_last)rx_seen<=0;else rx_seen<=rx_seen+48;
  end
 end
 task automatic ticks(input integer n);repeat(n)tick();endtask
 task automatic eq(input [11:0] addr,input [31:0] expected);
  reg [31:0] data;rd(3,{6'b0,addr},data,0);if(data!==expected)$fatal(1,"DMA CSR %h got=%h expected=%h",addr,data,expected);
 endtask
 task automatic result_wait(input [11:0] addr,input [31:0] expected);
  reg [31:0] data;
  begin:wait_result
   repeat(3000)begin rd(3,{6'b0,addr},data,0);if(data[16])begin if(data!==expected)$fatal(1,"DMA result %h got=%h expected=%h",addr,data,expected);disable wait_result;end end
   $fatal(1,"DMA result timeout");
  end
 endtask
 task automatic check_ddr(input integer offset,input integer bytes_,input [63:0] source);
  for(integer b=0;b<((bytes_+63)/64)*64;b=b+1)begin
   if(memory[offset+b] !== (b<bytes_?octet(source+64'(b)):8'b0))$fatal(1,"native DDR byte/padding mismatch offset=%0d",offset+b);
   if(b<bytes_)checked_ddr=checked_ddr+1;
  end
 endtask
 reg [31:0] value,tx_total,tx_good,rx_total,rx_good;integer i,prior_wbytes;
 initial begin
  for(i=0;i<4;i=i+1)begin awaddr[i]=0;araddr[i]=0;wdata[i]=0;wstrb[i]=0;end
  repeat(16)tick();rst_n=1;repeat(500)tick();
 rd(0,0,value,0);if(value!==32'h554f5054)$fatal(1,"UOPT identity");
 if(LPMODE!==0 || Fiber_RST!==3)$fatal(1,"module defaults");
 wr(0,'h10,0,15,0);
 wait(EXDES.reset_done[0]===1);$display("C35 actual GT done t=%0t",$time);
 value=0;while(!value[20])rd(0,'hc,value,0); // actual post-GT clock-domain qualification
 rd(1,0,value,0);$display("C35 real MRMAC version=%h t=%0t",value,$time);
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
 $display("C35 actual MAC configured, session ready t=%0t",$time);

 eq(0,32'h55444d41);eq(4,1);eq(8,3);eq('h98,32'h4a39b58d);eq('h9c,32'h98c7a59a);
 // First epoch: arm RX before warmup and data, then reconfigure TX independently.
 wr(3,'h5c,'hb1,15,0);wr(3,'h60,1,15,0);
 wr(3,'h1c,'ha0,15,0);wr(3,'h20,1,15,0);result_wait('h24,32'h1a000);wr(3,'h20,2,15,0);
 expected_source=64'h9fc001000;wr(3,'h10,4096,15,0);wr(3,'h1c,'ha1,15,0);wr(3,'h20,1,15,0);
 result_wait('h24,32'h1a100);result_wait('h64,32'h1b100);check_ddr(0,60,64'h9fc001000);
 wr(3,'h20,2,15,0);wr(3,'h60,2,15,0);eq('h2c,2);eq('h6c,1);
 // Capture complete 1514B, stall writer AW/W; queue a separate frame into C27.
 expected_n=1514;expected_source=64'h9fc001fc0;expected_rx_n=1514;expected_rx_source=expected_source;
 expected_target=64'h9fe001000;allow_aw=0;allow_w=0;wr(3,'h50,4096,15,0);wr(3,'h58,1514,15,0);wr(3,'h5c,'hb2,15,0);wr(3,'h60,1,15,0);
 wr(3,'h10,8128,15,0);wr(3,'h18,1514,15,0);wr(3,'h1c,'ha2,15,0);wr(3,'h20,1,15,0);
 result_wait('h24,32'h1a200);wait(rxmem_awvalid===1 && rxmem_wvalid===1);ticks(20);
 if(!DMA.engine.rx_owned || !DMA.engine.rx_busy || DMA.engine.rx_result)$fatal(1,"blocked writer released target");
 wr(3,'h20,2,15,0);expected_n=60;expected_source=64'h9fc003000;
 wr(3,'h10,12288,15,0);wr(3,'h18,60,15,0);wr(3,'h1c,'ha3,15,0);wr(3,'h20,1,15,0);
 result_wait('h24,32'h1a300);wait(app_rx_valid===1 && app_rx_ready===0);ticks(30);
 if(!held_rx || rx_tails!=2 || EXDES.rx_published!=3 || !DMA.engine.rx_owned)$fatal(1,"next real native frame not retained behind blocked writer");
 // Drain write, then deliberately hold the actual fence response.
 allow_r=0;allow_aw=1;allow_w=1;wait(fence_pending===1);ticks(30);
 if(DMA.engine.rx_result || !DMA.engine.rx_owned)$fatal(1,"VISIBLE before fence response");
 allow_r=1;result_wait('h64,32'h1b200);check_ddr(4096,1514,64'h9fc001fc0);eq('h74,1536);
 wr(3,'h60,2,15,0);wr(3,'h20,2,15,0);
 expected_target=64'h9fe002000;expected_rx_n=60;expected_rx_source=64'h9fc003000;
 wr(3,'h50,8192,15,0);wr(3,'h58,60,15,0);wr(3,'h5c,'hb3,15,0);wr(3,'h60,1,15,0);
 result_wait('h64,32'h1b300);check_ddr(8192,60,64'h9fc003000);wr(3,'h60,2,15,0);ticks(300);
 if(rx_checked!=1634 || checked_ddr!=1634 || tx_tails!=4 || rx_tails!=3 || EXDES.tx_published!=4 || EXDES.rx_published!=3 || EXDES.rx_resync!=1 || EXDES.rx_tail_app!=3)$fatal(1,"native publication/byte counts mismatch");
 wr(1,'h2c,1,15,0);ticks(100);rd(1,'h818,tx_total,0);rd(1,'h820,tx_good,0);rd(1,'he30,rx_total,0);rd(1,'he38,rx_good,0);
 if(tx_total!=4 || tx_good!=4 || rx_total!=4 || rx_good!=4)$fatal(1,"native actual MAC counters %0d %0d %0d %0d",tx_total,tx_good,rx_total,rx_good);
 rd(0,'hc,value,0);if(value[24:23]!=0 || app_fault)$fatal(1,"unexpected native fault");
 // Real MAC reset during an unpublished new frame; never force status/ready/data.
 if(EXDES.session.path.tx_frames.wr_busy_slots!=0)$fatal(1,"prior TX slot still occupied");
 expected_target=64'h9fe003000;prior_wbytes=write_bytes;expected_n=1514;expected_source=64'h9fc001fc0;expected_rx_n=1514;expected_rx_source=expected_source;
 wr(3,'h50,12288,15,0);wr(3,'h58,1514,15,0);wr(3,'h5c,'hb4,15,0);wr(3,'h60,1,15,0);
 wr(3,'h10,8128,15,0);wr(3,'h18,1514,15,0);wr(3,'h1c,'ha4,15,0);wr(3,'h20,1,15,0);
 wait(EXDES.session.path.tx_frames.wr_busy_slots!=0 && DMA.engine.tx_owned===1);wr(1,4,'hfff,15,0);wait(app_fault===1);ticks(30);
 result_wait('h24,32'h1a414);result_wait('h64,32'h1b413);
 wr(3,'h20,2,15,0);wr(3,'h60,2,15,0);wr(3,'h20,1,15,2);wr(3,'h60,1,15,2);
 if(!DMA.engine.tx_owned || !DMA.engine.rx_owned || !DMA.engine.tx_busy || !DMA.engine.rx_busy || EXDES.session.path.tx_frames.wr_busy_slots==0 || EXDES.tx_published!=4 || write_bytes!=prior_wbytes)$fatal(1,"MAC reset released partial frame or DDR ownership");
 // These are inherited raw writer diagnostics: a capture-only fault has not restarted it.
 eq('h74,64);eq('h78,1);
 wr(1,4,0,15,0);ticks(500);wr(0,'h14,1,15,2);
 if(app_ready || !app_fault || !DMA.engine.tx_fault || !DMA.engine.rx_fault)$fatal(1,"native reset reopened DMA epoch");
 $display("PASS OPTICAL_DMA_NATIVE real_MAC_GTM_HIFM_DMA_writer_fence native_frames=4 native_good=4 APP_RX_bytes=1634 DDR_checked_bytes=1634 warmup_resync=1 blocked_writer_held_next_frame fence_wait real_MAC_reset_unknown_retained");$finish;
 end
 initial begin #3000000;$fatal(1,"C35 native DMA timeout status=%h txstate=%d rxstate=%d app_ready=%b fault=%b",EXDES.control.status,DMA.engine.tx_engine.state,DMA.engine.rx_engine.state,app_ready,app_fault);end
endmodule
