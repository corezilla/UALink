`timescale 1ns/1ps
module ualink_upli_write_tx_tb #(
 parameter integer REQUEST_W=128,MAX_CREDITS=255
);
 localparam CW=$clog2(MAX_CREDITS+1);
 reg clk=0;always #5 clk=~clk;
 reg rst=1,enable=1,start=1,peer_req=1,peer_ack=1,defer_init=0,response_reserved=1;
 wire lr,la,ctx,crx,connected,connect_fault;
 ualink_upli_connect connection(clk,rst,start,1'b1,peer_req,peer_ack,lr,la,ctx,crx,connected,connect_fault);
 reg hv=0,ha=0,hpool=0,lv=0,ll=0,lp=0,sready=0;
 reg [REQUEST_W-1:0] hf=0;
 reg [2:0] hb=0;
 reg [1:0] hvc=0,lo=0;
 reg [3:0] hm=0;
 reg [511:0] ld=0;
 reg [63:0] lb=0;
 reg rcv=0,rcp=0,rid=0,dcv=0,dcp=0,did=0;
 reg [1:0] rcvc=0,rcn=0,dcvc=0,dcn=0;
 wire hr,lready,rv,dv,atomic_out,rpool,derror,dlast,dpool,bep,fp,vp,sv,held,unknown,fault;
 wire [REQUEST_W-1:0] rf;
 wire [1:0] nb,rvc,rport,off,dvc,dport;
 wire [511:0] data;
 wire [63:0] be;
 wire [7:0] dp;
 wire [CW-1:0] rpc,dpc;
 wire [4*CW-1:0] rvc_counts,dvc_counts;
 ualink_upli_write_tx #(.REQUEST_W(REQUEST_W),.MAX_CREDITS(MAX_CREDITS)) dut(
 .clk(clk),.rst(rst),.enable(enable),.beat_enable(connected),.credit_rx_enable(crx),.response_reserved(response_reserved),
 .hdr_valid(hv),.hdr_ready(hr),.hdr_fields(hf),.hdr_atomic(ha),.hdr_beats(hb),.hdr_vc(hvc),.hdr_req_pool(hpool),.hdr_data_pool(hm),
 .load_valid(lv),.load_ready(lready),.load_offset(lo),.load_last(ll),.load_poison(lp),.load_data(ld),.load_be(lb),
 .req_credit_valid(rcv),.req_credit_pool(rcp),.req_credit_vc(rcvc),.req_credit_num(rcn),.req_credit_init_done(rid),
 .data_credit_valid(dcv),.data_credit_pool(dcp),.data_credit_vc(dcvc),.data_credit_num(dcn),.data_credit_init_done(did),
 .req_valid(rv),.request_fields(rf),.request_atomic(atomic_out),.req_num_beats(nb),.req_vc(rvc),.req_port(rport),.req_pool(rpool),
 .data_valid(dv),.data(data),.byte_en(be),.data_error(derror),.data_last(dlast),.data_offset(off),.data_vc(dvc),.data_port(dport),.data_pool(dpool),
 .data_parity(dp),.byte_en_parity(bep),.fields_parity(fp),.data_valid_parity(vp),
 .sent_valid(sv),.sent_ready(sready),.buffer_held(held),.uncertain(unknown),.fault(fault),
 .req_pool_available(rpc),.data_pool_available(dpc),.req_vc_available(rvc_counts),.data_vc_available(dvc_counts));
 integer job=0,nbeats=0,mask=0,vc=0,rpool_expected=0,atomic_expected=0;
 integer loaded=0,seen_req=0,seen_data=0,cycle=0,last_data_cycle=-1,inj_data=-1,completed=0;
 reg [REQUEST_W-1:0] expected_fields;
 integer req_ledger[0:4],data_ledger[0:4];
 function automatic [511:0] pattern(input integer id,input integer beat);
  for(integer b=0;b<64;b=b+1)pattern[b*8+:8]=8'(id*17+beat*53+b*7);
 endfunction
 function automatic [63:0] enables(input integer id,input integer beat,input integer atom);
  enables=atom?64'hffffffffffffffff:(64'hfedcba9876543210 ^ (64'h0101010101010101*(id+beat)));
 endfunction
 reg [511:0] expected_data;
 reg [63:0] expected_be;
 integer expected_poison,rb,db;
 always @(posedge clk)begin
  cycle=cycle+1;
  if(rst)begin
   for(integer b=0;b<5;b=b+1)begin req_ledger[b]=0;data_ledger[b]=0;end
   loaded=0;seen_req=0;seen_data=0;last_data_cycle=-1;
  end else begin
   if(hv&&hr)begin loaded=0;seen_req=0;seen_data=0;last_data_cycle=-1;end
   if(lv&&lready)loaded=loaded+1;
   if(rv)begin
    if(!dv || seen_req!=0 || seen_data!=0 || !connected)$fatal(1,"request not aligned to first data");
    if(rf!==expected_fields || atomic_out!==1'(atomic_expected) || nb!==2'(nbeats-1) || rvc!==2'(vc) || rport!=0 || rpool!==1'(rpool_expected))$fatal(1,"request fields mismatch");
    seen_req=seen_req+1;
   end
   if(dv)begin
    if(loaded!=nbeats || seen_req!=1 || seen_data>=nbeats)$fatal(1,"emission without full buffer/request");
    if(seen_data!=0 && cycle!=last_data_cycle+1)$fatal(1,"non-contiguous data burst");
    expected_data=pattern(job,seen_data);if(inj_data==seen_data)expected_data=expected_data^512'd1;
    expected_be=enables(job,seen_data,atomic_expected);
    expected_poison=((job%7==0)&&(seen_data==nbeats-1)) || inj_data==seen_data;
    if(data!==expected_data || be!==expected_be || derror!==1'(expected_poison))$fatal(1,"payload/BE/poison mismatch beat=%0d job=%0d",seen_data,job);
    if(off!==2'(seen_data) || dlast!==1'(seen_data==nbeats-1) || dvc!==2'(vc) || dport!=0 || dpool!==1'((mask>>seen_data)&1))$fatal(1,"data control mismatch");
    for(integer b=0;b<8;b=b+1)if(dp[b]!==^expected_data[b*64+:64])$fatal(1,"wire data parity mismatch");
    if(bep!==^expected_be || fp!==^{dlast,derror,off,dport,dvc,dpool} || vp!==dv)$fatal(1,"wire control parity mismatch");
    seen_data=seen_data+1;last_data_cycle=cycle;
   end
   // Independent event book: reject use of a credit before considering returns.
   rb=rpool?4:rvc;db=dpool?4:dvc;
   if(rv && req_ledger[rb]<1)$fatal(1,"borrowed a new request credit");
   if(dv && data_ledger[db]<1)$fatal(1,"borrowed a new data credit");
   if(rcv&&crx)req_ledger[rcp?4:rcvc]=req_ledger[rcp?4:rcvc]+rcn+1;
   if(dcv&&crx)data_ledger[dcp?4:dcvc]=data_ledger[dcp?4:dcvc]+dcn+1;
   if(rv)req_ledger[rb]=req_ledger[rb]-1;
   if(dv)data_ledger[db]=data_ledger[db]-1;
   if(sv && (seen_data!=nbeats || seen_req!=1 || !held))$fatal(1,"early local sent result");
  end
  #1;
  for(integer b=0;b<4;b=b+1)begin
   if(rvc_counts[b*CW+:CW]!==CW'(req_ledger[b]) || dvc_counts[b*CW+:CW]!==CW'(data_ledger[b]))$fatal(1,"VC credit conservation bank=%0d",b);
  end
  if(rpc!==CW'(req_ledger[4]) || dpc!==CW'(data_ledger[4]))$fatal(1,"Pool credit conservation");
 end
 task tick;begin @(posedge clk);#2;end endtask
 task setup(input integer half_connection);
  begin
   @(negedge clk);rst=1;enable=1;start=1;peer_req=1;peer_ack=!half_connection;
   hv=0;lv=0;rcv=0;dcv=0;rid=0;did=0;sready=0;inj_data=-1;response_reserved=1;
   tick;@(negedge clk);rst=0;
   repeat(5)tick;
   if(!crx)$fatal(1,"credit receiver did not connect");
   for(integer b=0;b<5;b=b+1)begin
    @(negedge clk);rcv=1;dcv=1;rcp=(b==4);dcp=(b==4);rcvc=2'(b);dcvc=2'(b);rcn=3;dcn=3;tick;
   end
   @(negedge clk);rcv=0;dcv=0;rid=!defer_init;did=!defer_init;repeat(4)tick;
  end
 endtask
 task header(input integer id,input integer count,input integer pools,input integer channel,input integer reqpool,input integer atom);
  begin
   job=id;nbeats=count;mask=pools;vc=channel;rpool_expected=reqpool;atomic_expected=atom;inj_data=-1;
   expected_fields=REQUEST_W'(id)*128'h01020408102040810204081020408101;
   @(negedge clk);hf=expected_fields;hb=3'(count);hm=4'(pools);hvc=2'(channel);hpool=reqpool;ha=atom;hv=1;
   if(!hr)$fatal(1,"header unexpectedly blocked");tick;
   @(negedge clk);hv=0;hf=~hf;
  end
 endtask
 task load_one(input integer b);
  begin
   @(negedge clk);lv=1;lo=2'(b);ll=(b==nbeats-1);lp=(job%7==0)&&(b==nbeats-1);
   ld=pattern(job,b);lb=enables(job,b,atomic_expected);
   if(!lready)$fatal(1,"load unexpectedly blocked");tick;
   @(negedge clk);lv=0;ld=~ld;lb=~lb;
  end
 endtask
 task quiet(input integer cycles);
  begin
   repeat(cycles)begin tick;if(rv||dv||sv)$fatal(1,"unexpected progress while blocked");end
  end
 endtask
 task finish_job(input integer stop_in_burst);
  integer guard;
  begin
   guard=0;
   while(!sv)begin
    @(negedge clk);if(stop_in_burst && seen_data!=0)enable=0;
    tick;guard=guard+1;
    if(fault || guard>40)$fatal(1,"drain failure fault=%0d seen=%0d wanted=%0d",fault,seen_data,nbeats);
   end
   if(seen_data!=nbeats || !held)$fatal(1,"incomplete local send");
   repeat(5)begin tick;if(!held||hr||dv||rv||!sv)$fatal(1,"sent buffer reused before handoff");end
   @(negedge clk);sready=1;enable=1;tick;
   @(negedge clk);sready=0;
   if(held || !hr)$fatal(1,"buffer not released after local handoff");
   completed=completed+1;
  end
 endtask
 initial begin
  // All WRITE masks, common VC, Request VC/Pool; predefined Atomic single beat.
  for(integer atom=0;atom<2;atom=atom+1)
   for(integer count=1;count<=(atom?1:4);count=count+1)
    for(integer m=0;m<(1<<count);m=m+1)
     for(integer v=0;v<4;v=v+1)
      for(integer rp=0;rp<2;rp=rp+1)begin
       setup(0);header(completed+1,count,m,v,rp,atom);
       for(integer b=0;b<count;b=b+1)begin load_one(b);if(b<count-1)quiet(2);end
       finish_job(count>1);
      end
  // Credits may initialize with only peer->local connected. Beats must wait.
  setup(1);header(501,2,1,2,1,0);load_one(0);load_one(1);quiet(7);
  @(negedge clk);peer_ack=1;finish_job(1);
  // An earlier operation leaves only three VC data credits: four-beat cannot start.
  setup(0);header(502,1,0,2,0,0);load_one(0);finish_job(0);
  header(503,4,0,2,0,0);for(integer b=0;b<4;b=b+1)load_one(b);quiet(8);
  @(negedge clk);dcv=1;dcp=0;dcvc=2;dcn=0;tick;
  @(negedge clk);dcv=0;finish_job(1);
  // Return and issue on the same edge, without borrowing from that return.
  setup(0);header(504,1,0,1,0,0);load_one(0);finish_job(0);
  header(505,1,0,1,0,0);load_one(0);
  while(!rv)tick;
  @(negedge clk);rcv=1;rcp=0;rcvc=1;rcn=0;dcv=1;dcp=0;dcvc=1;dcn=0;tick;
  @(negedge clk);rcv=0;dcv=0;finish_job(0);
  // Credit counts without qualified InitDone must never start a Request.
  defer_init=1;setup(0);header(511,1,0,0,0,0);load_one(0);quiet(8);
  @(negedge clk);rid=1;did=1;finish_job(0);defer_init=0;
  // Pool credits, independently from VC credits, must cover the whole burst.
  setup(0);header(512,1,1,3,1,0);load_one(0);finish_job(0);
  header(513,4,15,3,1,0);for(integer b=0;b<4;b=b+1)load_one(b);quiet(8);
  @(negedge clk);dcv=1;dcp=1;dcvc=0;dcn=0;tick;
  @(negedge clk);dcv=0;finish_job(1);
  // Request and Data are independent credit loops; data capacity cannot pay Request.
  setup(0);
  for(integer j=0;j<4;j=j+1)begin header(514+j,1,0,1,0,0);load_one(0);finish_job(0);end
  @(negedge clk);dcv=1;dcp=0;dcvc=1;dcn=0;tick;@(negedge clk);dcv=0;
  header(518,1,0,1,0,0);load_one(0);quiet(8);
  @(negedge clk);rcv=1;rcp=0;rcvc=1;rcn=0;tick;@(negedge clk);rcv=0;finish_job(0);
  // A request may not leave until its response sink resources really exist.
  setup(0);response_reserved=0;header(523,1,0,0,0,0);load_one(0);quiet(8);
  @(negedge clk);response_reserved=1;finish_job(0);
  // Revocation at the FIRST boundary must block the physical request as well.
  setup(0);header(524,1,0,0,0,0);load_one(0);
  while(!rv)tick;
  @(negedge clk);response_reserved=0;#1;
  if(rv || dv)$fatal(1,"request still valid after response reservation revoked before first transfer");
  repeat(3)tick;
  if(!fault||!held||unknown||seen_req)$fatal(1,"unissued reservation failure not safely isolated");
  // Store data parity fault: poison the damaged data, continue the whole transfer.
  setup(0);enable=0;enable=1;header(506,2,1,0,0,0);
  @(negedge clk);enable=0;load_one(0);load_one(1);
  dut.payload[0][0]=~dut.payload[0][0];inj_data=0;
  repeat(3)tick;@(negedge clk);enable=1;finish_job(1);
  // BE/poison protection is control: isolate before first beat.
  setup(0);header(507,1,0,0,0,0);@(negedge clk);enable=0;load_one(0);
  dut.payload[0][512]=~dut.payload[0][512];repeat(4)tick;
  if(!fault || !held || unknown || seen_req!=0 || sv)$fatal(1,"BE corruption not quarantined before issue");
  // Control failure in a later beat cannot turn into normal completion/reuse.
  setup(0);header(508,2,0,0,0,0);@(negedge clk);enable=0;load_one(0);load_one(1);
  @(negedge clk);dut.payload[1][512]=~dut.payload[1][512];repeat(3)tick;
  @(negedge clk);enable=1;repeat(10)tick;
  if(!fault||!unknown||!held||sv||seen_req!=1||seen_data!=1)$fatal(1,"partial burst control fault not uncertain");
  // Local control quarantine cannot discard legal returns for already issued beats.
  @(negedge clk);rcv=1;rcp=0;rcvc=0;rcn=0;dcv=1;dcp=0;dcvc=0;dcn=0;tick;
  @(negedge clk);rcv=0;dcv=0;
  if(rvc_counts[0+:CW]!=4 || dvc_counts[0+:CW]!=4 || !fault || !unknown || !held || sv)$fatal(1,"legal credits lost during local quarantine");
  // Predefined Atomic cannot be sent as a multi-beat write.
  setup(0);header(509,2,0,0,0,1);repeat(3)tick;
  if(!fault||!held||seen_req||unknown)$fatal(1,"illegal multi-beat Atomic accepted");
  setup(0);header(510,2,0,0,0,0);
  @(negedge clk);lv=1;lo=1;ll=0;tick;@(negedge clk);lv=0;repeat(3)tick;
  if(!fault||!held||seen_req||unknown)$fatal(1,"wrong load offset accepted");
  setup(0);header(519,2,0,0,0,0);
  @(negedge clk);lv=1;lo=0;ll=1;tick;@(negedge clk);lv=0;repeat(3)tick;
  if(!fault||!held||seen_req||unknown)$fatal(1,"early last accepted");
  setup(0);header(520,1,2,0,0,0);repeat(3)tick;
  if(!fault||!held||seen_req)$fatal(1,"unused pool mask bits accepted");
  setup(0);header(521,0,0,0,0,0);repeat(3)tick;
  if(!fault||!held||seen_req)$fatal(1,"zero beat count accepted");
  setup(0);header(522,4,0,0,0,0);for(integer b=0;b<4;b=b+1)load_one(b);
  while(seen_data==0)tick;
  @(negedge clk);peer_ack=0;repeat(8)tick;
  if(!fault||!unknown||!held||sv||seen_data<1||seen_data>=4)$fatal(1,"connection failure did not quarantine partial burst");
  $display("PASS UPLI_WRITE_TX completed=%0d MAX=%0d REQUEST_W=%0d",completed,MAX_CREDITS,REQUEST_W);$finish;
 end
 initial begin #5000000;$fatal(1,"write watchdog");end
endmodule
