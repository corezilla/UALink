`timescale 1ns/1ps
module ualink_optical_ddr_tx_tb;
 reg clk=0;always #5 clk=~clk;
 reg rst=1,lease_valid=1;
 reg [63:0] lease_base=64'h9fc000000,lease_bytes=64'h2000000;
 reg frame_valid=0;wire frame_ready;
 reg [63:0] frame_offset=0;reg [10:0] frame_bytes=60;reg [7:0] frame_tag=0;
 reg app_qualified=1,app_fault=0;wire app_valid,app_last;wire [383:0] app_data;wire [47:0] app_keep;
 reg allow_app=1,allow_ar=1,stall_last=0;integer cycles=0;
 wire app_ready=allow_app && !(stall_last && app_last) && cycles%7!=2 && cycles%7!=3;
 wire result_valid;reg result_ready=0;wire [3:0] result_error,source_error;wire result_unknown,busy,source_owned,fault;wire [7:0] result_tag;
 wire [3:0] arid;wire [63:0] araddr;wire [7:0] arlen;wire [2:0] arsize;wire [1:0] arburst;
 wire arlock;wire [3:0] arcache;wire [2:0] arprot;wire arvalid,rready;
 reg read_active=0;reg [63:0] read_ptr=0;integer read_left=0;
 reg [3:0] rid=0;reg [511:0] rdata=0;reg [1:0] rresp=0;reg rlast=0,rvalid=0;
 wire arready=allow_ar && !read_active && cycles%5!=1;
 integer ar_count=0,error_on_ar=0,seen=0,tails=0,completed=0;
 reg oracle=1;reg [63:0] expected_start=0,expected_lease_base=0,expected_lease_bytes=0;integer expected_bytes=0;reg [7:0] expected_tag=0;
 reg held=0;reg [432:0] held_word;
 ualink_optical_ddr_tx dut(.*);
 function automatic [7:0] octet(input [63:0] address);
  octet=8'((address ^ (address>>7) ^ (address>>17) ^ (address>>32) ^ (address>>48) ^ 64'hb3)*64'd37);
 endfunction
 function automatic [511:0] word_at(input [63:0] address);
  for(integer b=0;b<64;b=b+1)word_at[b*8+:8]=octet(address+64'(b));
 endfunction
 always @(posedge clk)begin
  cycles<=cycles+1;
  if(rst)begin read_active<=0;rvalid<=0;read_ptr<=0;read_left<=0;ar_count<=0;held<=0;end
  else begin
   if(held && (!app_valid || {app_last,app_keep,app_data}!==held_word))$fatal(1,"fault withdrew/changed held app offer");
   held<=app_valid && !app_ready;held_word<={app_last,app_keep,app_data};
   if(arvalid && arready)begin
    if(arid!=0 || arsize!=6 || arburst!=1 || araddr[5:0]!=0 || {1'b0,araddr[11:0]}+(({5'b0,arlen}+13'd1)<<6)>4096)$fatal(1,"bad actual DMA burst");
    if(araddr<expected_lease_base || {1'b0,araddr}+(({57'b0,arlen}+65'd1)<<6)>{1'b0,expected_lease_base}+{1'b0,expected_lease_bytes})$fatal(1,"DDR burst outside frozen source lease");
    if(araddr<{expected_start[63:6],6'b0} || {1'b0,araddr}+((65'(arlen)+65'd1)<<6)>((({1'b0,expected_start}+65'(expected_bytes)+65'd63)>>6)<<6))$fatal(1,"DDR burst outside requested whole frame physical span");
    read_active<=1;read_ptr<=araddr;read_left<=int'(arlen)+1;ar_count<=ar_count+1;
   end
   if(read_active && !rvalid && cycles%4!=0)begin
    rvalid<=1;rdata<=word_at(read_ptr);rlast<=read_left==1;
    rresp<=error_on_ar!=0 && ar_count==error_on_ar ? 2'b10 : 0;
   end
   if(rvalid && rready)begin
    rvalid<=0;read_ptr<=read_ptr+64;read_left<=read_left-1;
    if(read_left==1)read_active<=0;
   end
   if(app_valid && app_ready)begin
    if(oracle)begin
     if(app_keep!== (~48'b0 >> (48-((expected_bytes-seen)>=48?48:expected_bytes-seen))))$fatal(1,"frame keep mismatch seen=%0d",seen);
     if(app_last!==(seen+48>=expected_bytes))$fatal(1,"block boundary became frame last seen=%0d",seen);
     for(integer b=0;b<48;b=b+1)if(app_keep[b] && app_data[b*8+:8]!==octet(expected_start+64'(seen+b)))$fatal(1,"DDR byte mismatch seen=%0d byte=%0d",seen,b);
    end
    for(integer b=0;b<48;b=b+1)if(app_keep[b])seen=seen+1;
    if(app_last)tails=tails+1;
   end
  end
 end
 task automatic tick(input integer n);repeat(n)begin @(posedge clk);#1;end endtask
 task automatic reset_epoch;
  @(negedge clk);rst=1;frame_valid=0;result_ready=0;app_fault=0;app_qualified=1;lease_valid=1;
  lease_base=64'h9fc000000;lease_bytes=64'h2000000;allow_ar=1;allow_app=1;stall_last=0;error_on_ar=0;
  tick(6);@(negedge clk);rst=0;tick(6);seen=0;tails=0;
 endtask
 task automatic submit(input integer length,input [63:0] offset);
  @(negedge clk);frame_bytes=11'(length);frame_offset=offset;frame_tag=frame_tag+1'b1;
  expected_lease_base=lease_base;expected_lease_bytes=lease_bytes;expected_start=lease_base+offset;expected_bytes=length;expected_tag=frame_tag;seen=0;tails=0;frame_valid=1;
  begin:accepted
   repeat(200)begin @(posedge clk);if(frame_ready)begin #1;disable accepted;end end
   $fatal(1,"frame admission timeout");
  end
  @(negedge clk);frame_valid=0;frame_bytes=0;frame_offset=64'hffffffffffffffff;frame_tag=frame_tag^8'h80;
 endtask
 task automatic await_result;
  begin:got_result
   repeat(8000)begin tick(1);if(result_valid)disable got_result;end
   $fatal(1,"result timeout seen=%0d state=%0d fill=%0d",seen,dut.state,dut.fill);
  end
 endtask
 task automatic consume;
  @(negedge clk);result_ready=1;tick(1);@(negedge clk);result_ready=0;tick(2);
 endtask
 task automatic good_frame(input integer length,input [63:0] offset);
  submit(length,offset);await_result;
  if(result_error!=0 || result_unknown || fault || source_owned || seen!=length || tails!=1 || result_tag!=expected_tag)$fatal(1,"QUEUED result incorrect");
  tick(13);if(!result_valid || frame_ready || result_error!=0)$fatal(1,"result not held");
  consume;if(busy || !frame_ready)$fatal(1,"known queued result failed to retire");completed=completed+1;
 endtask
 task automatic bad_frame(input integer length,input [63:0] offset);
  integer before_ar;before_ar=ar_count;submit(length,offset);await_result;
  if(result_error!=1 || result_unknown || fault || ar_count!=before_ar || seen!=0)$fatal(1,"whole frame range not rejected before DDR");
  consume;if(busy || !frame_ready)$fatal(1,"invalid frame did not retire");
 endtask
 initial begin
  integer lengths[14];integer offsets[14];integer before_seen;reg [63:0] held_ar;
  lengths='{60,63,64,65,95,96,97,255,256,257,511,512,513,1514};
  offsets='{0,1,15,16,31,32,47,48,63,64,255,256,4090,8191};
  reset_epoch;
  for(integer l=0;l<14;l=l+1)for(integer o=0;o<14;o=o+1)good_frame(lengths[l],64'(offsets[o]));
  bad_frame(59,0);bad_frame(1515,0);bad_frame(300,lease_bytes-256);bad_frame(60,lease_bytes-50);
  lease_base=64'hffffffffffffffc0;lease_bytes=128;bad_frame(60,0);
  lease_base=64'h9fc000001;lease_bytes=64'h2000000;bad_frame(60,0);
  lease_base=64'h9fc000000;lease_bytes=65;bad_frame(60,0);lease_bytes=64'h2000000;
  // Final offer is deliberately stalled: QUEUED cannot be reported until actual acceptance.
  stall_last=1;submit(60,17);
  wait(app_valid && app_last);tick(21);if(result_valid)$fatal(1,"premature queued before final app handshake");
  @(negedge clk);stall_last=0;await_result;if(result_error!=0 || seen!=60)$fatal(1,"tail stall resume");consume;completed=completed+1;
  // Later DDR failure after partial app output must not publish a frame tail.
  reset_epoch;good_frame(1514,11);
  submit(60,0);await_result;
  @(negedge clk);lease_valid=0;app_qualified=0;tick(10);
  if(fault || source_owned || result_error!=0 || !result_valid)$fatal(1,"queued result retained source lease or fabricated fault");
  @(negedge clk);lease_valid=1;app_qualified=1;
  // Explicit component-fault diagnostic injection, not a claimed late AXI response.
  $display("DIAGNOSTIC_INJECTION C25_fault_after_QUEUED_and_IDLE_not_late_AXI_reproduction");
  force dut.pre_fault=1'b1;tick(1);release dut.pre_fault;tick(4);
  if(!fault || !busy || !result_valid || result_error!=0 || result_unknown || source_owned)$fatal(1,"late source fault rewrote held QUEUED result or reacquired released lease");
  consume;completed=completed+1;
  if(!fault || !busy || result_valid || source_owned || frame_ready)$fatal(1,"consume recovered quarantine");
  reset_epoch;
  force dut.pre_fault=1'b1;tick(1);release dut.pre_fault;tick(4);
  if(!fault || result_valid || source_owned || frame_ready)$fatal(1,"orphan fault fabricated frame result or ownership");
  reset_epoch;
  error_on_ar=ar_count+2;submit(513,0);await_result;
  if(!fault || !result_unknown || result_error!=2 || source_error==0 || seen==0 || tails!=0 || !source_owned)$fatal(1,"late source error lost partial ownership");
  consume;tick(30);if(!fault || !busy || frame_ready)$fatal(1,"consume recovered quarantine");
  // A stopped optical session cannot withdraw an existing app word.
  reset_epoch;allow_app=0;submit(257,11);wait(app_valid);tick(2);
  @(negedge clk);app_fault=1;app_qualified=0;await_result;tick(20);
  if(!app_valid || !fault || !result_unknown || !source_owned)$fatal(1,"held app fault ownership");
  @(negedge clk);allow_app=1;tick(20);if(seen!=48 || app_valid || tails!=0)$fatal(1,"fault issued new app offer");
  consume;tick(4);if(!fault || !busy || frame_ready)$fatal(1,"consume recovered quarantine");
  // Outstanding real HIFM AR is retained despite lease loss.
  reset_epoch;allow_ar=0;submit(60,3);wait(arvalid);held_ar=araddr;
  @(negedge clk);lease_valid=0;await_result;tick(20);
  if(!arvalid || araddr!==held_ar || !source_owned || !result_unknown)$fatal(1,"fault canceled held DDR AR");
  @(negedge clk);allow_ar=1;tick(100);if(!fault || app_valid || seen!=0)$fatal(1,"lease loss fabricated output");
  consume;if(!busy || frame_ready)$fatal(1,"consume recovered quarantine");
  $display("PASS OPTICAL_DDR_TX real_HIFM_DMA frames=%0d lengths14 offsets14 held_app_AR late_error whole_range tail_handshake",completed);
  $finish;
 end
 initial begin #30000000;$fatal(1,"global watchdog");end
endmodule
