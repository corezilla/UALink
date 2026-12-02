`timescale 1ns/1ps
module ualink_hifm_control_tb;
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
wire [3:0] mem_arid;
wire [63:0] mem_araddr;
wire [7:0] mem_arlen;
wire [2:0] mem_arsize;
wire [1:0] mem_arburst;
wire mem_arlock;
wire [3:0] mem_arcache;
wire [2:0] mem_arprot;
wire mem_arvalid;
reg mem_arready=0;
reg [3:0] mem_rid=0;
reg [511:0] mem_rdata=0;
reg [1:0] mem_rresp=0;
reg mem_rlast=0;
reg mem_rvalid=0;
wire mem_rready;
ualink_hifm_control_bd #(.BUILD_ID_LO(32'h89abcdef),.BUILD_ID_HI(32'h01234567)) dut(.*);
 reg stall_mem=0;
 always @(negedge clk)if(rst_n && dut.control.state==3 && dut.control.sum_valid!=0)$fatal(1,"early result publication");
 integer cycle=0,ar_count=0,mode=0,beats=0,waits=0;
 reg [63:0] address;
 function automatic [7:0] byte_at(input [63:0] a);byte_at=a[7:0]^a[15:8]^8'h5a;endfunction
 always @(posedge clk)begin
  cycle<=cycle+1;
  mem_arready<=!stall_mem && beats==0 && !mem_rvalid && cycle%3!=0;
  if(!rst_n)begin mem_rvalid<=0;beats<=0;mem_arready<=0;end
  else begin
   if(mem_arvalid && mem_arready)begin
    if(beats!=0 || mem_araddr<64'h9fc000000 || mem_araddr+((64'(mem_arlen)+1)*64)>64'h9fe000000 || mem_araddr[5:0]!=0 || mem_arid!=0 || mem_arsize!=6 || mem_arburst!=1)$fatal(1,"physical region/AXI request");
    address<=mem_araddr;beats<=32'(mem_arlen)+1;ar_count<=ar_count+1;waits<=3;
   end
   if(waits!=0)waits<=waits-1;
   if(mem_rvalid && mem_rready)begin mem_rvalid<=0;beats<=beats-1;address<=address+64;end
   if(beats!=0 && !mem_rvalid && waits==0 && cycle%4!=0)begin
    mem_rvalid<=1;mem_rid<=mode==2?1:0;mem_rresp<=mode==1?2:0;mem_rlast<=beats==1;
    for(integer b=0;b<64;b=b+1)mem_rdata[b*8+:8]<=byte_at(address+64'(b));
   end
  end
 end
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
 reg [31:0] value,st;integer before_ar,expected_sum,passed=0;
 task automatic probe(input [63:0] offset,input integer length,input integer seq,input bit bad);
  integer loops;
  begin
   wr('h10,offset[31:0],15,0);wr('h14,offset[63:32],15,0);wr('h18,32'(length),15,0);wr('h1c,32'(seq),15,0);
   before_ar=ar_count;wr('h20,1,15,bad?2:0);
   if(bad)begin repeat(10)tick();if(ar_count!=before_ar)$fatal(1,"invalid request reached DMA");end
   else begin
    loops=0;st=0;
    while(!st[1])begin rd('hc,st,0);loops=loops+1;if(st[2] || loops>100)$fatal(1,"probe did not complete");end
    if(!st[0])$fatal(1,"result released ownership implicitly");
    rd('h24,value,0);if(value!==32'(seq))$fatal(1,"result sequence");
    rd('h28,value,0);if((mode==0 && value!=0) || (mode==1 && value==0))$fatal(1,"result error");
    rd('h2c,value,0);if(value!==(mode==0?32'(length):32'd0))$fatal(1,"byte count");
    expected_sum=0;for(integer b=0;b<length;b=b+1)expected_sum+=32'(byte_at(64'h9fc000000+offset+64'(b)));
    rd('h30,value,0);if(value!==(mode==0?32'(expected_sum):32'd0))$fatal(1,"independent byte sum got=%h expected=%h",value,expected_sum);
    wr('h10,32'hbad,15,2);rd('h10,value,0);if(value!==offset[31:0])$fatal(1,"configuration changed while owned");
    wr('h20,1,15,2);wr('h20,2,1,2);wr('h20,2,0,0);
    rd('hc,value,0);if(value!=3)$fatal(1,"result changed without full-word consume");
    wr('h20,2,15,0);rd('hc,value,0);if(value!=0)$fatal(1,"result did not release");passed=passed+1;
   end
  end
 endtask
 initial begin
  #1;csr_awvalid=0;csr_wvalid=0;csr_arvalid=0;
  repeat(8)tick();rst_n=1;repeat(8)tick();
  rd(0,value,0);if(value!=32'h55444247)$fatal(1,"identity");
  rd('h68,value,0);if(value!=32'h89abcdef)$fatal(1,"build identity");
  wr(0,0,15,2);rd('hffc,value,3);rd(1,value,3);wr(1,0,15,3);wr('hffc,0,15,3);wr('h20,2,15,2);
  wr('h10,32'h12345678,5,0);rd('h10,value,0);if(value!=32'h00340078)$fatal(1,"WSTRB merge");
  probe(0,0,1,1);probe(0,257,2,1);probe(64'h2000000-10,11,3,1);probe(64'h100000000,1,4,1);
  wr('h10,0,15,0);wr('h14,0,15,0);wr('h18,128,15,0);wr('h1c,99,15,0);stall_mem=1;wr('h20,1,15,0);
  while(!mem_arvalid)tick();
  repeat(6)begin tick();if(!mem_arvalid || mem_araddr!=64'h9fc000000)$fatal(1,"stalled AR changed");end
  wr('h10,31,15,2);wr('h20,1,15,2);wr('h20,2,15,2);rd('h10,value,0);if(value!=0)$fatal(1,"active configuration changed");
  rd('hc,value,0);if(value!=1)$fatal(1,"stalled DMA not owned/readable");stall_mem=0;st=0;
  while(st!=3)rd('hc,st,0);
  rd('h2c,value,0);if(value!=128)$fatal(1,"stalled probe count");wr('h20,2,15,0);passed=passed+1;
  for(integer i=0;i<64;i=i+1)probe(64'(i),1+(i*37)%256,100+i,0);
  probe(4095,256,201,0);probe(64'h2000000-256,256,202,0);probe(64'h2000000-1,1,203,0);
  mode=1;probe(123,127,204,0);mode=0;
  // Freeze configuration while a real read is pending, not only at RESULT.
  wr('h10,0,15,0);wr('h14,0,15,0);wr('h18,256,15,0);wr('h1c,205,15,0);mode=2;wr('h20,1,15,0);
  repeat(50)tick();rd('hc,value,0);if(value!=5)$fatal(1,"bad RID not quarantined");
  before_ar=ar_count;wr('h10,1,15,2);wr('h20,2,15,2);wr('h20,1,15,2);repeat(30)tick();if(ar_count!=before_ar)$fatal(1,"quarantine issued another request");
  $display("PASS HIFM_CONTROL probes=%0d alignment_offsets=64 range_checks=4 actual_HIFM_AXIL_DMA error_and_quarantine=1",passed);$finish;
 end
 initial begin #2000000;$fatal(1,"control timeout");end
endmodule
