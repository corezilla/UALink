`timescale 1ns/1ps
module ualink_optical_ddr_rx_tb;
 reg clk=0;always #5 clk=~clk;
 reg rst=1,lease_valid=1;reg [63:0] lease_base=64'h9fe000000,lease_bytes=64'h2000000;
 reg capture_valid=0;wire capture_ready;reg [63:0] capture_offset=0;reg [10:0] capture_bytes=60;reg [7:0] capture_tag=0;
 reg app_qualified=1,app_fault=0,app_valid=0,app_last=0;wire app_ready;reg [383:0] app_data=0;reg [47:0] app_keep=0;
 wire result_valid;reg result_ready=0;wire [3:0] result_error;wire result_unknown;wire [7:0] result_tag;wire [10:0] result_bytes;
 wire busy,ddr_owned,fault,aw_pending;wire [31:0] w_accepted_bytes;wire [15:0] bursts_retired;
 wire [3:0] awid;wire [63:0] awaddr;wire [7:0] awlen;wire [2:0] awsize;wire [1:0] awburst;wire awlock;wire [3:0] awcache;wire [2:0] awprot;wire awvalid;
 wire [511:0] wdata;wire [63:0] wstrb;wire wlast,wvalid;
 reg [3:0] bid=0;reg [1:0] bresp=0;reg bvalid=0;wire bready;
 wire [3:0] arid;wire [63:0] araddr;wire [7:0] arlen;wire [2:0] arsize;wire [1:0] arburst;wire arlock;wire [3:0] arcache;wire [2:0] arprot;wire arvalid;
 reg [3:0] rid=0;reg [511:0] rdata=0;reg [1:0] rresp=0;reg rlast=1,rvalid=0;wire rready;
 reg allow_aw=1,allow_w=1,allow_ar=1,allow_r=1,inject_b=0;
 integer cycles=0,aw_count=0,b_count=0,ar_count=0,r_count=0,total_wbytes=0,accepted_app=0,completed=0;
 reg aw_seen=0,w_done=0,b_issued=0,read_pending=0;reg [63:0] aw_base=0,read_address=0;integer aw_beats=0,w_count=0,b_wait=0,r_wait=0;
 reg [511:0] words[0:7];reg [7:0] memory[0:16383];
 integer bad_bid_burst=0,b_error_burst=0;reg bad_rid=0,bad_rlast=0,bad_rresp=0;
 wire awready=allow_aw && !aw_seen && cycles%5!=2;
 wire wready=allow_w && !w_done && cycles%7!=3;
 wire arready=allow_ar && !read_pending && cycles%3!=1;
 integer expected_n=0,expected_padded=0,expected_wbase=0,expected_arbase=0,expected_rbase=0,expected_appbase=0;reg [63:0] expected_base=0;reg [7:0] expected_tag=0;
 reg held_aw=0,held_w=0,held_ar=0;reg [81:0] old_aw;reg [576:0] old_w;reg [80:0] old_ar;
 ualink_optical_ddr_rx dut(.*);
 function automatic [7:0] octet(input integer index,input [7:0] tag);
  octet=8'((index*37) ^ (index>>7) ^ int'(tag) ^ 91);
 endfunction
 task automatic tick(input integer n);repeat(n)begin @(posedge clk);#1;end endtask
 always @(posedge clk)begin
  cycles<=cycles+1;
  if(rst)begin
   aw_seen<=0;w_done<=0;b_issued<=0;read_pending<=0;bvalid<=0;rvalid<=0;
   aw_count=0;b_count=0;ar_count=0;r_count=0;total_wbytes=0;accepted_app=0;w_count<=0;b_wait<=0;r_wait<=0;
   held_aw<=0;held_w<=0;held_ar<=0;
  end else begin
   if(held_aw && (!awvalid || {awid,awaddr,awlen,awsize,awburst,awlock}!==old_aw))$fatal(1,"fault withdrew held AW");
   if(held_w && (!wvalid || {wlast,wstrb,wdata}!==old_w))$fatal(1,"fault withdrew held W");
   if(held_ar && (!arvalid || {arid,araddr,arlen,arsize,arburst}!==old_ar))$fatal(1,"fault withdrew held fence AR");
   held_aw<=awvalid && !awready;old_aw<={awid,awaddr,awlen,awsize,awburst,awlock};
   held_w<=wvalid && !wready;old_w<={wlast,wstrb,wdata};
   held_ar<=arvalid && !arready;old_ar<={arid,araddr,arlen,arsize,arburst};
   if(app_valid && app_ready)accepted_app=accepted_app+1;
   if(awvalid && awready)begin
    if(accepted_app-expected_appbase!=(expected_n+47)/48)$fatal(1,"AW before complete captured frame");
    if(awid!=0 || awsize!=6 || awburst!=1 || awaddr[5:0]!=0 || awlen>7 || int'(awaddr[11:0])+(int'(awlen)+1)*64>4096)$fatal(1,"invalid HIFM AW geometry");
    if(awaddr<expected_base || awaddr+(64'(awlen)+1)*64>expected_base+64'(expected_padded))$fatal(1,"write outside authorized physical frame");
    aw_seen<=1;aw_base<=awaddr;aw_beats<=int'(awlen)+1;aw_count=aw_count+1;
   end
   if(wvalid && wready)begin
    if(accepted_app-expected_appbase!=(expected_n+47)/48)$fatal(1,"write before complete captured frame");
    if(w_count>=8 || wstrb!==~64'b0)$fatal(1,"write buffer/BE mismatch");
    words[w_count]<=wdata;w_count<=w_count+1;total_wbytes=total_wbytes+64;
    if(wlast)w_done<=1;
   end
   if(aw_seen && w_done && !b_issued)begin
    if(w_count!=aw_beats)$fatal(1,"HIFM AW/W burst count mismatch");
    if(b_wait==5)begin
     for(integer beat=0;beat<8;beat=beat+1)if(beat<w_count)
      for(integer byte_no=0;byte_no<64;byte_no=byte_no+1)memory[int'(aw_base-lease_base)+beat*64+byte_no]<=words[beat][byte_no*8+:8];
     bvalid<=1;bid<=bad_bid_burst==aw_count?4'd3:4'd0;bresp<=b_error_burst==aw_count?2'd2:2'd0;b_issued<=1;
    end else b_wait<=b_wait+1;
   end
   if(inject_b && !bvalid && !aw_seen)begin bvalid<=1;bid<=0;bresp<=0;end
   if(bvalid && bready)begin bvalid<=0;aw_seen<=0;w_done<=0;b_issued<=0;w_count<=0;b_wait<=0;b_count=b_count+1;end
   if(arvalid && arready)begin
    if(total_wbytes-expected_wbase!=expected_padded || aw_count!=b_count || aw_seen || accepted_app-expected_appbase!=(expected_n+47)/48)$fatal(1,"fence before all actual write responses");
    if(arid!=0 || arlen!=0 || arsize!=6 || arburst!=1 || araddr!==expected_base+64'(expected_padded)-64)$fatal(1,"wrong last-AW-last-word fence address");
    ar_count=ar_count+1;read_pending<=1;r_wait<=0;read_address<=araddr;
   end
   if(read_pending && !rvalid && allow_r)begin
    if(r_wait==11)begin
     for(integer b=0;b<64;b=b+1)rdata[b*8+:8]<=memory[int'(read_address-lease_base)+b];
     rvalid<=1;rid<=bad_rid?4'd3:4'd0;rresp<=bad_rresp?2'd2:2'd0;rlast<=!bad_rlast;end
    else r_wait<=r_wait+1;
   end
   if(rvalid && rready)begin rvalid<=0;read_pending<=0;r_count=r_count+1;end
  end
 end
 task automatic reset_epoch;
  @(negedge clk);rst=1;capture_valid=0;app_valid=0;result_ready=0;lease_valid=1;app_qualified=1;app_fault=0;
  lease_base=64'h9fe000000;lease_bytes=64'h2000000;allow_aw=1;allow_w=1;allow_ar=1;allow_r=1;inject_b=0;
  bad_bid_burst=0;b_error_burst=0;bad_rid=0;bad_rlast=0;bad_rresp=0;
  tick(6);@(negedge clk);rst=0;tick(6);
 endtask
 task automatic arm(input integer length,input [63:0] offset);
  @(negedge clk);capture_bytes=11'(length);capture_offset=offset;capture_tag=capture_tag+1'b1;
  expected_wbase=total_wbytes;expected_arbase=ar_count;expected_rbase=r_count;expected_appbase=accepted_app;expected_n=length;expected_padded=((length+63)/64)*64;expected_base=lease_base+offset;expected_tag=capture_tag;
  capture_valid=1;
  begin:accepted
   repeat(100)begin @(posedge clk);if(capture_ready)begin #1;disable accepted;end end
   $fatal(1,"capture admission timeout");
  end
  @(negedge clk);capture_valid=0;capture_bytes=0;capture_offset=~64'b0;capture_tag=capture_tag^8'h80;
 endtask
 task automatic send_frame(input integer length,input integer bad_mode);
  integer cursor,n;cursor=0;
  begin:sending
   while(cursor<length)begin
    @(negedge clk);n=length-cursor>48?48:length-cursor;app_valid=1;app_last=cursor+n==length;
    app_keep=~48'b0>>(48-n);app_data='1;
    for(integer b=0;b<48;b=b+1)if(b<n)app_data[b*8+:8]=octet(cursor+b,expected_tag);
    if(bad_mode==1 && cursor==0)app_keep[1]=0;
    if(bad_mode==2 && cursor==0)app_last=1;
    begin:word_accepted
     repeat(2000)begin @(posedge clk);if(app_ready)begin #1;disable word_accepted;end
      #1;if(fault)disable sending;end
     $fatal(1,"app capture stalled");
    end
    cursor=cursor+n;
   end
   @(negedge clk);app_valid=0;
  end
 endtask
 task automatic await_result;
  begin:got_result
   repeat(15000)begin tick(1);if(result_valid)disable got_result;end
   $fatal(1,"result timeout busy=%0b AW_pending=%0b W_bytes=%0d",busy,aw_pending,w_accepted_bytes);
  end
 endtask
 task automatic consume;
  @(negedge clk);result_ready=1;tick(1);@(negedge clk);result_ready=0;tick(2);
 endtask
 task automatic prepare_memory(input integer offset,input integer padded);
  for(integer p=offset-64;p<offset+padded+64;p=p+1)if(p>=0 && p<16384)memory[p]=8'ha7;
 endtask
 task automatic check_visible;
  integer offset;offset=int'(expected_base-lease_base);
  if(fault || result_unknown || result_error!=0 || !result_valid || ddr_owned || result_tag!=expected_tag || result_bytes!=expected_n || w_accepted_bytes!=expected_padded || ar_count!=expected_arbase+1 || r_count!=expected_rbase+1)$fatal(1,"premature or invalid VISIBLE result");
  for(integer b=0;b<expected_padded;b=b+1)
   if(memory[offset+b]!== (b<expected_n?octet(b,expected_tag):8'd0))$fatal(1,"capture DDR byte/padding mismatch byte=%0d",b);
  for(integer b=1;b<=64;b=b+1)begin
   if(offset>=b && memory[offset-b]!==8'ha7)$fatal(1,"left sentinel overwritten");
   if(memory[offset+expected_padded+b-1]!==8'ha7)$fatal(1,"right sentinel overwritten");
  end
 endtask
 task automatic good_frame(input integer length,input integer offset);
  prepare_memory(offset,((length+63)/64)*64);arm(length,64'(offset));send_frame(length,0);await_result;
  if(w_accepted_bytes!=expected_padded)$fatal(1,"writer physical byte count");
  check_visible;tick(10);if(!result_valid || capture_ready)$fatal(1,"result not held");consume;
  if(busy || !capture_ready)$fatal(1,"visible result failed to retire");completed=completed+1;
 endtask
 task automatic invalid_arm(input integer length,input [63:0] offset);
  integer a,w,s;a=aw_count;w=total_wbytes;s=accepted_app;arm(length,offset);await_result;
  if(result_error!=1 || result_unknown || fault || aw_count!=a || total_wbytes!=w || accepted_app!=s)$fatal(1,"invalid capture not rejected before app/DDR");
  consume;
 endtask
 initial begin
  integer lengths[14];integer offsets[6];integer old_ar;
  lengths='{60,63,64,65,95,96,97,255,256,257,511,512,513,1514};offsets='{0,64,192,4032,4096,8128};
  reset_epoch;
  for(integer l=0;l<14;l=l+1)for(integer o=0;o<6;o=o+1)begin good_frame(lengths[l],offsets[o]);end
  reset_epoch;invalid_arm(59,0);invalid_arm(1515,0);invalid_arm(60,1);invalid_arm(129,lease_bytes-128);
  lease_bytes=65;invalid_arm(60,0);lease_bytes=64'h2000000;lease_base=64'hffffffffffffffc0;invalid_arm(60,0);
  // W before AW is legal; no fence/result until the held AW is actually accepted.
  reset_epoch;allow_aw=0;prepare_memory(64,128);arm(65,64);send_frame(65,0);wait(w_done);tick(20);
  if(result_valid || arvalid || !awvalid)$fatal(1,"W-only completion fabricated visibility");
  @(negedge clk);allow_aw=1;await_result;check_visible;consume;completed=completed+1;
  // Fence response held: write B retirement alone cannot publish VISIBLE.
  reset_epoch;allow_r=0;prepare_memory(4032,1536);arm(1514,4032);send_frame(1514,0);wait(read_pending);tick(20);
  if(result_valid)$fatal(1,"write B fabricated fence completion");
  @(negedge clk);app_fault=1;app_qualified=0;tick(10);if(fault || result_valid)$fatal(1,"frozen captured frame incorrectly depends on PHY");
  @(negedge clk);allow_r=1;await_result;check_visible;consume;completed=completed+1;
  // Actual unsolicited B after a held known result must not rewrite it or reacquire DDR.
  reset_epoch;prepare_memory(0,64);arm(60,0);send_frame(60,0);await_result;check_visible;
  @(negedge clk);inject_b=1;tick(2);@(negedge clk);inject_b=0;tick(5);
  if(!fault || !result_valid || result_error!=0 || result_unknown || ddr_owned)$fatal(1,"late channel error rewrote VISIBLE or reacquired buffer");
  consume;completed=completed+1;if(!fault || !busy || capture_ready)$fatal(1,"consume recovered quarantine");
  // Orphan B must close admission in that very cycle, without inventing a job.
  reset_epoch;@(negedge clk);inject_b=1;wait(bvalid);
  @(negedge clk);inject_b=0;capture_valid=1;capture_bytes=60;capture_offset=0;
  #1;if(capture_ready)$fatal(1,"orphan B accepted new capture request");
  tick(5);if(!fault || result_valid || ddr_owned)$fatal(1,"orphan B fabricated a job result");
  // Already reserved two-cycle RAM callbacks must drain through an active fault.
`ifndef MAPPED_PRIMITIVES
  reset_epoch;arm(1514,0);send_frame(1514,0);wait(dut.cb_v0 && dut.y_valid);
  @(negedge clk);lease_valid=0;await_result;tick(100);
  if(dut.writer_busy || dut.cb_v0 || dut.cb_v1 || aw_count!=0 || !ddr_owned)$fatal(1,"fault canceled promised RAM callback");
`endif
  reset_epoch;arm(97,0);
  @(negedge clk);app_valid=1;app_keep=~48'b0;app_last=0;app_data=0;
  begin:first_word repeat(100)begin @(posedge clk);if(app_ready)begin #1;disable first_word;end end $fatal(1,"prefix timeout");end
  @(negedge clk);app_valid=0;app_fault=1;await_result;
  if(!fault || result_error!=3 || aw_count!=0 || !ddr_owned || app_ready)$fatal(1,"partial capture was written/released");
  reset_epoch;arm(60,0);send_frame(60,1);await_result;
  if(!fault || !result_unknown || result_error!=2 || aw_count!=0 || !ddr_owned)$fatal(1,"invalid keep reached DDR");
  reset_epoch;arm(97,0);send_frame(97,2);await_result;if(!fault || aw_count!=0)$fatal(1,"early tail reached DDR");
  // Preserve real native offers through session failure; drain does not recover ownership.
  reset_epoch;allow_aw=0;allow_w=0;arm(1514,0);send_frame(1514,0);wait(awvalid && wvalid);
  @(negedge clk);lease_valid=0;await_result;tick(20);
  if(!awvalid || !wvalid || !ddr_owned)$fatal(1,"write fault lost offers/ownership");
  @(negedge clk);allow_aw=1;allow_w=1;tick(200);consume;if(!fault || !busy || !ddr_owned)$fatal(1,"drained fault released buffer");
  reset_epoch;allow_ar=0;arm(60,0);send_frame(60,0);wait(arvalid);
  @(negedge clk);lease_valid=0;await_result;tick(20);if(!arvalid || !ddr_owned)$fatal(1,"fault canceled held fence AR");
  @(negedge clk);allow_ar=1;tick(100);consume;if(!ddr_owned || !fault)$fatal(1,"fence drain recovered unknown");
  reset_epoch;bad_bid_burst=1;arm(60,0);send_frame(60,0);await_result;tick(20);
  if(!fault || !result_unknown || !aw_pending || !ddr_owned || arvalid)$fatal(1,"wrong BID retired writer");
  reset_epoch;b_error_burst=1;arm(513,0);send_frame(513,0);await_result;
  if(!fault || !result_unknown || result_error!=5 || ar_count!=0)$fatal(1,"BRESP error became visible");
  reset_epoch;bad_rid=1;arm(60,0);send_frame(60,0);await_result;tick(10);
  if(!fault || !result_unknown || !ddr_owned)$fatal(1,"wrong RID retired fence");
`ifndef MAPPED_PRIMITIVES
  if(!dut.read_outstanding || dut.fence_idle)$fatal(1,"wrong RID retired fence");
`endif
  reset_epoch;bad_rlast=1;arm(60,0);send_frame(60,0);await_result;if(!fault || !result_unknown)$fatal(1,"bad RLAST accepted");
  reset_epoch;bad_rresp=1;arm(60,0);send_frame(60,0);await_result;if(!fault || !result_unknown)$fatal(1,"bad RRESP accepted");
`ifdef MAPPED_PRIMITIVES
  $display("SCOPE MAPPED_PRIMITIVE_FUNCTIONAL no_SDF internal_callback_retirement_checks_RTL_ONLY");
`endif
  $display("PASS OPTICAL_DDR_RX real_HIFM_writer_fence frames=%0d lengths14 offsets6 padding_sentinels IDs held_AW_W_AR visibility quarantine",completed);$finish;
 end
 initial begin #50000000;$fatal(1,"global watchdog");end
endmodule
