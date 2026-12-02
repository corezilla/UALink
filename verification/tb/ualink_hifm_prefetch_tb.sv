`timescale 1ns/1ps
module ualink_hifm_prefetch_tb;
 reg clk=0;always #5 clk=~clk;
 reg rst=1,lease_valid=1,req_valid=0,prepared_ready=0,data_ready=0,done_ready=0;
 reg [63:0] lease_base=64'h800000000,lease_bytes=8192,req_offset=0;
 reg [8:0] req_bytes=0;reg [7:0] req_tag=0;
 wire req_ready,prepared_valid,data_valid,last,done_valid,busy,fault;
 wire [3:0] prepared_error;wire [7:0] prepared_tag;
 wire [511:0] data;wire [63:0] keep;
 wire [3:0] arid;wire [63:0] araddr;wire [7:0] arlen;wire [2:0] arsize,arprot;
 wire [1:0] arburst;wire arlock;wire [3:0] arcache;
 wire arvalid,rready;reg arready=0,rvalid=0,rlast=0;reg [511:0] rdata=0;
 reg [3:0] rid=0;reg [1:0] rresp=0;
 ualink_hifm_prefetch dut(.*);
 integer cycle=0,ar_count=0,completed=0;
 integer pending=0,delay_count=0,resp_mode=0,beat_no=0;reg stall_ar=0;
 reg [63:0] model_address;
 function automatic [7:0] byte_at(input [63:0] a);
  byte_at=a[7:0]^a[15:8]^a[23:16]^a[31:24]^a[39:32]^8'h5b;
 endfunction
 always @(posedge clk)begin
  cycle<=cycle+1;
  if(rst)begin arready<=0;rvalid<=0;pending<=0;delay_count<=0;beat_no<=0;end
  else begin
   arready<=!stall_ar && pending==0 && !rvalid && cycle%3!=0;
   if(arvalid && arready)begin
    if(pending!=0 || rvalid)$fatal(1,"overlapping AXI bursts");
    if(arid!=0 || arsize!=6 || arburst!=1 || araddr[5:0]!=0)$fatal(1,"bad AXI attributes");
    if(({1'b0,araddr[11:6]}+{1'b0,arlen}+1)>64)$fatal(1,"AXI crosses 4KiB");
    pending<=int'(arlen)+1;model_address<={araddr[63:6],6'b0};delay_count<=3;beat_no<=0;ar_count<=ar_count+1;
    arready<=0;
   end
   if(rvalid && rready)begin
    rvalid<=0;pending<=pending-1;model_address<=model_address+64;beat_no<=beat_no+1;delay_count<=cycle%4;
   end
   if(!rvalid && pending>0)begin
    if(delay_count>0)delay_count<=delay_count-1;
    else begin
     rvalid<=1;
     for(integer b=0;b<64;b=b+1)rdata[b*8+:8]<=byte_at(model_address+b);
     rid<=resp_mode==3?4'd1:4'd0;
     rresp<=resp_mode==1?2'b10:resp_mode==2?2'b11:2'b00;
     rlast<=resp_mode==4?1'b1:resp_mode==5?1'b0:pending==1;
    end
   end
  end
 end
 task automatic tick;begin @(posedge clk);#1;end endtask
 task automatic reset;
  begin @(negedge clk);rst=1;req_valid=0;prepared_ready=0;data_ready=0;done_ready=0;resp_mode=0;lease_valid=1;lease_base=64'h800000000;lease_bytes=8192;repeat(4)tick();@(negedge clk);rst=0;repeat(3)tick();end
 endtask
 task automatic submit(input [63:0] off,input integer len);
  begin
   while(!req_ready)tick();@(negedge clk);req_offset=off;req_bytes=9'(len);req_tag=req_tag+1'b1;req_valid=1;
   tick();@(negedge clk);req_valid=0;
  end
 endtask
 task automatic finish(input [63:0] off,input integer len,input integer expected_error);
  integer n,wanted,b,waited;reg [511:0] held_data;reg [63:0] held_keep;reg held_last;
  begin
   waited=0;
   while(!prepared_valid)begin tick();waited=waited+1;if(waited>500 || fault)$fatal(1,"prepare failed state=%d fault=%d off=%d len=%d",dut.state,fault,off,len);if(data_valid)$fatal(1,"early payload");end
   if(prepared_tag!=req_tag || prepared_error!=expected_error)$fatal(1,"bad prepared result error=%d expected=%d",prepared_error,expected_error);
   repeat(5)begin tick();if(!busy || req_ready || data_valid || !prepared_valid)$fatal(1,"preparation did not hold");end
   @(negedge clk);prepared_ready=1;tick();@(negedge clk);prepared_ready=0;n=0;
   if(expected_error==0)begin
    while(!done_valid)begin
     while(!data_valid && !done_valid)tick();
     if(data_valid)begin
      held_data=data;held_keep=keep;held_last=last;
      repeat(3)begin tick();if(!data_valid || data!==held_data || keep!==held_keep || last!==held_last)$fatal(1,"payload changed under stall");end
      wanted=(len-n)>64?64:(len-n);
      for(b=0;b<64;b=b+1)begin
       if(keep[b] !== (b<wanted))$fatal(1,"keep mismatch");
       if(b<wanted && data[b*8+:8]!==byte_at(lease_base+off+n+b))$fatal(1,"byte mismatch offset=%d n=%d b=%d got=%h",off,n,b,data[b*8+:8]);
      end
      if(last !== (n+wanted==len))$fatal(1,"last mismatch");
      @(negedge clk);data_ready=1;tick();n=n+wanted;@(negedge clk);data_ready=0;
     end
    end
    if(n!=len)$fatal(1,"short payload");
   end else begin
    while(!done_valid)begin tick();if(data_valid)$fatal(1,"error payload exposed");end
   end
   repeat(5)begin tick();if(!done_valid || !busy || req_ready || data_valid)$fatal(1,"done released before ack");end
   @(negedge clk);done_ready=1;tick();@(negedge clk);done_ready=0;
   if(busy || !req_ready)$fatal(1,"ack did not release");completed=completed+1;
  end
 endtask
 integer lengths[0:12];integer before_ar;reg [63:0] held_araddr;reg [7:0] held_arlen;
 initial begin
  lengths[0]=1;lengths[1]=7;lengths[2]=63;lengths[3]=64;lengths[4]=65;lengths[5]=127;lengths[6]=128;
  lengths[7]=129;lengths[8]=191;lengths[9]=192;lengths[10]=193;lengths[11]=255;lengths[12]=256;
  reset();
  for(integer off=0;off<64;off=off+1)for(integer l=0;l<13;l=l+1)begin
   submit(4032+off,lengths[l]);finish(4032+off,lengths[l],0);
  end
  before_ar=ar_count;submit(4095,256);finish(4095,256,0);if(ar_count-before_ar!=2)$fatal(1,"cross-page transfer did not split");
  before_ar=ar_count;
  submit(0,0);finish(0,0,15);submit(0,257);finish(0,257,15);
  submit(8192,1);finish(8192,1,15);submit(64'hffffffffffffffff,64);finish(64'hffffffffffffffff,64,15);
  lease_base=64'hffffffffffffffc0;lease_bytes=128;submit(0,1);finish(0,1,15);
  lease_base=64'h800000001;lease_bytes=8192;submit(0,1);finish(0,1,15);
  if(ar_count!=before_ar)$fatal(1,"invalid request issued AXI");
  lease_base=64'h800000000;lease_bytes=8192;
  submit(8191,1);finish(8191,1,0);
  resp_mode=1;submit(7,256);finish(7,256,4);
  resp_mode=2;submit(0,64);finish(0,64,5);
  for(integer mode=3;mode<=5;mode=mode+1)begin
   reset();resp_mode=mode;submit(0,128);
   repeat(80)tick();if(!fault || !busy || req_ready || data_valid || prepared_valid || done_valid)$fatal(1,"bad AXI not quarantined mode=%d",mode);
  end
  reset();submit(0,256);while(!dut.outstanding)tick();@(negedge clk);lease_valid=0;tick();lease_valid=1;
  repeat(50)tick();if(!fault || !busy || req_ready || done_valid || prepared_valid || data_valid)$fatal(1,"lease loss not isolated");
  reset();submit(0,64);while(!prepared_valid)tick();@(negedge clk);lease_bytes=4096;tick();
  if(!fault || !busy || data_valid || done_valid)$fatal(1,"lease identity change not isolated");
  reset();submit(0,64);while(!prepared_valid)tick();@(negedge clk);prepared_ready=1;tick();@(negedge clk);prepared_ready=0;
  while(!data_valid)tick();@(negedge clk);lease_valid=0;tick();
  if(!fault || !busy || data_valid || done_valid)$fatal(1,"stalled private payload not isolated");
  reset();submit(0,64);while(!prepared_valid)tick();@(negedge clk);prepared_ready=1;tick();@(negedge clk);prepared_ready=0;data_ready=1;
  while(!done_valid)tick();@(negedge clk);data_ready=0;lease_valid=0;done_ready=1;tick();
  if(!fault || !busy || done_valid || req_ready)$fatal(1,"lease loss raced with done release");
  reset();stall_ar=1;repeat(2)tick();submit(63,128);while(!arvalid)tick();
  held_araddr=araddr;held_arlen=arlen;@(negedge clk);lease_valid=0;
  repeat(6)begin tick();if(!fault || !arvalid || araddr!==held_araddr || arlen!==held_arlen || !busy)$fatal(1,"fault withdrew stalled AXI offer");end
  @(negedge clk);stall_ar=0;while(arvalid)tick();repeat(50)tick();
  if(!fault || !busy || data_valid || done_valid)$fatal(1,"late AR accept released quarantine");
  $display("PASS HIFM_PREFETCH completed=%0d AXI_integrity_faults=3 lease_faults=5",completed);$finish;
 end
 initial begin #20000000;$fatal(1,"timeout");end
endmodule
