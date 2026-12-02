`timescale 1ns/1ps
module fullword_case #(parameter ADDR_WIDTH=16,parameter TIMEOUT_CYCLES=128)(output reg done=0);
reg clk=0;always #5 clk=~clk;reg rst_n=0;
reg [ADDR_WIDTH-1:0] s_awaddr=0;
reg [2:0] s_awprot=0;
reg s_awvalid;
wire s_awready;
reg [31:0] s_wdata=0;
reg [3:0] s_wstrb=0;
reg s_wvalid;
wire s_wready;
wire [1:0] s_bresp;
wire s_bvalid;
reg s_bready=0;
reg [ADDR_WIDTH-1:0] s_araddr=0;
reg [2:0] s_arprot=0;
reg s_arvalid;
wire s_arready;
wire [31:0] s_rdata;
wire [1:0] s_rresp;
wire s_rvalid;
reg s_rready=0;
wire [ADDR_WIDTH-1:0] m_awaddr;
wire m_awvalid;
reg m_awready=0;
wire [31:0] m_wdata;
wire m_wvalid;
reg m_wready=0;
reg [1:0] m_bresp=0;
reg m_bvalid;
wire m_bready;
wire [ADDR_WIDTH-1:0] m_araddr;
wire m_arvalid;
reg m_arready=0;
reg [31:0] m_rdata=0;
reg [1:0] m_rresp=0;
reg m_rvalid;
wire m_rready;
 wire quarantined,native_pending;
 ualink_axil_fullword #(.ADDR_WIDTH(ADDR_WIDTH),.TIMEOUT_CYCLES(TIMEOUT_CYCLES)) dut(.*);
 integer cycle=0,native_writes=0,native_reads=0;
 reg halt_write=0,halt_data=0,halt_read=0,aw_seen=0,w_seen=0;
 reg [ADDR_WIDTH-1:0] saved_aw;
 reg [31:0] saved_w;
 reg prev_aw=0,prev_w=0,prev_ar=0;
 reg [ADDR_WIDTH-1:0] held_aw,held_ar;reg [31:0] held_w;
 function automatic [31:0] response_data(input [ADDR_WIDTH-1:0] a);response_data=32'ha50f936c^32'(a);endfunction
 always @(posedge clk)begin
  cycle<=cycle+1;
  if(!rst_n)begin
   m_awready<=0;m_wready<=0;m_arready<=0;m_bvalid<=0;m_rvalid<=0;
   aw_seen<=0;w_seen<=0;prev_aw<=0;prev_w<=0;prev_ar<=0;
  end else begin
   m_awready<=!halt_write && !aw_seen && !m_bvalid && cycle%3!=0;
   m_wready<=!halt_write && !halt_data && !w_seen && !m_bvalid && cycle%5==0;
   m_arready<=!halt_read && !m_rvalid && cycle%4==0;
   if(prev_aw && (!m_awvalid || m_awaddr!==held_aw))$fatal(1,"native AW withdrawn/changed");
   if(prev_w && (!m_wvalid || m_wdata!==held_w))$fatal(1,"native W withdrawn/changed");
   if(prev_ar && (!m_arvalid || m_araddr!==held_ar))$fatal(1,"native AR withdrawn/changed");
   prev_aw<=m_awvalid && !m_awready;held_aw<=m_awaddr;
   prev_w<=m_wvalid && !m_wready;held_w<=m_wdata;
   prev_ar<=m_arvalid && !m_arready;held_ar<=m_araddr;
   if(m_awvalid && m_awready)begin aw_seen<=1;saved_aw<=m_awaddr;end
   if(m_wvalid && m_wready)begin w_seen<=1;saved_w<=m_wdata;end
   if(aw_seen && w_seen && !m_bvalid)begin
    if(saved_aw[1:0]!=0)$fatal(1,"unaligned native write escaped guard");
    native_writes<=native_writes+1;m_bvalid<=1;m_bresp<=saved_aw[5]?2:0;
    aw_seen<=0;w_seen<=0;
   end
   if(m_bvalid && m_bready)m_bvalid<=0;
   if(m_arvalid && m_arready)begin
    if(m_araddr[1:0]!=0)$fatal(1,"unaligned native read escaped guard");
    native_reads<=native_reads+1;m_rvalid<=1;m_rdata<=response_data(m_araddr);m_rresp<=m_araddr[5]?3:0;
   end
   if(m_rvalid && m_rready)m_rvalid<=0;
  end
 end
 task automatic tick;begin @(posedge clk);#1;end endtask
 task automatic wr(input [ADDR_WIDTH-1:0] addr,input [31:0] value,input [3:0] strb,input [1:0] expect_resp,input bit wfirst);
  reg [1:0] held;
  begin
   @(negedge clk);s_awaddr=addr;s_wdata=value;s_wstrb=strb;s_awvalid=0;s_wvalid=0;s_bready=0;
   if(wfirst)begin
    s_wvalid=1;do @(posedge clk);while(!s_wready);@(negedge clk);s_wvalid=0;
    repeat(3)tick();@(negedge clk);s_awvalid=1;do @(posedge clk);while(!s_awready);@(negedge clk);s_awvalid=0;
   end else begin
    s_awvalid=1;do @(posedge clk);while(!s_awready);@(negedge clk);s_awvalid=0;
    repeat(3)tick();@(negedge clk);s_wvalid=1;do @(posedge clk);while(!s_wready);@(negedge clk);s_wvalid=0;
   end
   while(!s_bvalid)tick();held=s_bresp;
   repeat(4)begin tick();if(!s_bvalid || s_bresp!==held)$fatal(1,"upstream B unstable");end
   if(held!==expect_resp)$fatal(1,"write response strb=%h got=%h expected=%h",strb,held,expect_resp);
   @(negedge clk);s_bready=1;tick();@(negedge clk);s_bready=0;
  end
 endtask
 task automatic rd(input [ADDR_WIDTH-1:0] addr,input [1:0] expect_resp);
  reg [31:0] held;reg [1:0] resp;
  begin
   @(negedge clk);s_araddr=addr;s_arvalid=1;s_rready=0;
   do @(posedge clk);while(!s_arready);@(negedge clk);s_arvalid=0;
   while(!s_rvalid)tick();held=s_rdata;resp=s_rresp;
   repeat(4)begin tick();if(!s_rvalid || s_rdata!==held || s_rresp!==resp)$fatal(1,"upstream R unstable");end
   if(resp!==expect_resp || (addr[1:0]==0 && expect_resp!=2 && held!==response_data(addr)) || (expect_resp==2 && held!=0))$fatal(1,"read response mismatch");
   @(negedge clk);s_rready=1;tick();@(negedge clk);s_rready=0;
  end
 endtask
 integer before_w,before_r;
 initial begin
  #1;s_awvalid=0;s_wvalid=0;s_arvalid=0;m_bvalid=0;m_rvalid=0;
  repeat(8)tick();rst_n=1;repeat(8)tick();
  for(integer mask=0;mask<15;mask=mask+1)begin
   before_w=native_writes;wr(ADDR_WIDTH'('h1200),32'h12345678,4'(mask),mask==0?0:2,mask[0]);
   if(native_writes!=before_w)$fatal(1,"partial or zero write reached native IP");
  end
  for(integer low=1;low<4;low=low+1)begin
   before_w=native_writes;before_r=native_reads;
   wr(ADDR_WIDTH'('h1200+low),32'hf00df00d,15,3,low[0]);rd(ADDR_WIDTH'('h1200+low),3);
   if(native_writes!=before_w || native_reads!=before_r)$fatal(1,"unaligned access reached native IP");
  end
  wr(ADDR_WIDTH'('h1204),32'hdeadbeef,15,0,0);if(saved_aw!==ADDR_WIDTH'('h1204) || saved_w!==32'hdeadbeef)$fatal(1,"native data changed");
  wr(ADDR_WIDTH'('h1224),32'ha5a55a5a,15,2,1);
  rd(ADDR_WIDTH'('h1204),0);rd(ADDR_WIDTH'('h1224),3);
  wr({ADDR_WIDTH{1'b1}}-ADDR_WIDTH'(3),32'hf17e,15,2,0);rd({ADDR_WIDTH{1'b1}}-ADDR_WIDTH'(3),3);
  halt_write=1;
  fork
   wr(ADDR_WIDTH'('h1300),32'habcdef01,15,0,1);
   begin
    while(!m_awvalid || !m_wvalid)tick();repeat(20)tick();
    rd(ADDR_WIDTH'('h1400),0); // Reads continue while write side is held.
    repeat(10)tick();halt_write=0;
   end
  join
  if(native_writes!=4 || native_reads!=4)$fatal(1,"duplicate or lost native operations");
  if(ADDR_WIDTH==16)begin
   halt_data=1;wr(ADDR_WIDTH'('h1500),32'hdeadbcde,15,2,0);
   if(!quarantined || !native_pending || m_awvalid || !m_wvalid)$fatal(1,"write timeout lost native ownership");
   wr(ADDR_WIDTH'('h1600),32'h1111,15,2,1);rd(ADDR_WIDTH'('h1700),2);
   if(native_writes!=4 || native_reads!=4)$fatal(1,"quarantine allowed new native request");
   halt_data=0;while(native_pending)tick();
   if(!quarantined || native_writes!=5 || saved_aw!==ADDR_WIDTH'('h1500) || saved_w!==32'hdeadbcde)$fatal(1,"late write changed ownership or reopened guard");
   wr(ADDR_WIDTH'('h1600),32'h2222,15,2,0);
  end else begin
   halt_read=1;rd(ADDR_WIDTH'('h1800),2);
   if(!quarantined || !native_pending || !m_arvalid)$fatal(1,"read timeout lost native ownership");
   wr(ADDR_WIDTH'('h1900),32'h3333,15,2,0);rd(ADDR_WIDTH'('h1a00),2);
   if(native_writes!=4 || native_reads!=4)$fatal(1,"quarantine allowed new native request");
   halt_read=0;while(native_pending)tick();
   if(!quarantined || native_reads!=5)$fatal(1,"late read reopened guard");
   rd(ADDR_WIDTH'('h1b00),2);
  end
  $display("PASS AXIL_FULLWORD WIDTH=%0d TIMEOUT=%0d zero_partial_masks=15 unaligned=3 native_normal_writes=4 native_normal_reads=4 late_native=1 held_refs_quarantine_no_reopen",ADDR_WIDTH,TIMEOUT_CYCLES);
  done=1;
 end
 initial begin #1000000;$fatal(1,"fullword timeout WIDTH=%0d",ADDR_WIDTH);end
endmodule
module ualink_axil_fullword_tb;
 wire a,b;
 fullword_case #(.ADDR_WIDTH(16)) mac(a);
 fullword_case #(.ADDR_WIDTH(18),.TIMEOUT_CYCLES(65536)) gt(b);
 initial begin wait(a && b);$display("PASS AXIL_FULLWORD_REAL_XPM_HIFM_BOUNDARY_NOT_MAC_MODEL");$finish;end
endmodule
