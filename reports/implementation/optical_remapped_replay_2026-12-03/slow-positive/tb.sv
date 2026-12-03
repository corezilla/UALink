`timescale 1ns/1ps
module ualink_optical_dma_timed_tb;
 reg [0:0] phase_txmem_rvalid=0;
 reg [0:0] phase_txmem_rlast=0;
 reg [511:0] phase_txmem_rdata=0;
 reg [0:0] phase_rxmem_bvalid=0;
 reg [0:0] phase_rxmem_rvalid=0;
 reg [0:0] phase_rxmem_rlast=0;
 reg [511:0] phase_rxmem_rdata=0;

 wire  clk;
 reg  rst=1;
 reg [11:0] csr_awaddr=0;
 reg [2:0] csr_awprot=0;
 reg  csr_awvalid=0;
 wire  csr_awready;
 reg [31:0] csr_wdata=0;
 reg [3:0] csr_wstrb=0;
 reg  csr_wvalid=0;
 wire  csr_wready;
 wire [1:0] csr_bresp;
 wire  csr_bvalid;
 reg  csr_bready=0;
 reg [11:0] csr_araddr=0;
 reg [2:0] csr_arprot=0;
 reg  csr_arvalid=0;
 wire  csr_arready;
 wire [31:0] csr_rdata;
 wire [1:0] csr_rresp;
 wire  csr_rvalid;
 reg  csr_rready=0;
 reg  optical_ready=0;
 reg  optical_fault=0;
 wire  app_tx_valid;
 reg  app_tx_ready=0;
 wire [383:0] app_tx_data;
 wire [47:0] app_tx_keep;
 wire  app_tx_last;
 reg  app_rx_valid=0;
 wire  app_rx_ready;
 reg [383:0] app_rx_data=0;
 reg [47:0] app_rx_keep=0;
 reg  app_rx_last=0;
 wire [3:0] txmem_arid;
 wire [63:0] txmem_araddr;
 wire [7:0] txmem_arlen;
 wire [2:0] txmem_arsize;
 wire [1:0] txmem_arburst;
 wire  txmem_arlock;
 wire [3:0] txmem_arcache;
 wire [2:0] txmem_arprot;
 wire  txmem_arvalid;
 reg  txmem_arready=0;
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
 reg  rxmem_awready=0;
 wire [511:0] rxmem_wdata;
 wire [63:0] rxmem_wstrb;
 wire  rxmem_wlast;
 wire  rxmem_wvalid;
 reg  rxmem_wready=0;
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
 reg  rxmem_arready=0;
 reg [3:0] rxmem_rid=0;
 reg [511:0] rxmem_rdata=0;
 reg [1:0] rxmem_rresp=0;
 reg  rxmem_rlast=0;
 reg  rxmem_rvalid=0;
 wire  rxmem_rready;
 reg clock=0;always #5 clock=~clock;assign clk=clock;
 wire rst_n=!rst;

 // Only compiler-pruned Z pins with frozen RTL constants/alignment invariants.
 // X and every unmasked dynamic bit remain unchanged.
 function automatic [63:0] mapped_constant(input [63:0] raw,input [63:0] expected,input [63:0] mask);
  begin
   mapped_constant=raw;
   for(integer bit_index=0;bit_index<64;bit_index=bit_index+1)
    if(mask[bit_index] && raw[bit_index]===1'bz)mapped_constant[bit_index]=expected[bit_index];
  end
 endfunction
 wire [63:0] raw_txmem_araddr;
 assign txmem_araddr=mapped_constant(raw_txmem_araddr,64'h0000000000000000,64'h000000000000003f);
 wire [3:0] raw_txmem_arid;
 assign txmem_arid=mapped_constant(raw_txmem_arid,64'h0000000000000000,64'h000000000000000f);
 wire [2:0] raw_txmem_arsize;
 assign txmem_arsize=mapped_constant(raw_txmem_arsize,64'h0000000000000006,64'h0000000000000007);
 wire [1:0] raw_txmem_arburst;
 assign txmem_arburst=mapped_constant(raw_txmem_arburst,64'h0000000000000001,64'h0000000000000003);
 wire [0:0] raw_txmem_arlock;
 assign txmem_arlock=mapped_constant(raw_txmem_arlock,64'h0000000000000000,64'h0000000000000001);
 wire [3:0] raw_txmem_arcache;
 assign txmem_arcache=mapped_constant(raw_txmem_arcache,64'h0000000000000003,64'h000000000000000f);
 wire [2:0] raw_txmem_arprot;
 assign txmem_arprot=mapped_constant(raw_txmem_arprot,64'h0000000000000002,64'h0000000000000007);
 wire [63:0] raw_rxmem_awaddr;
 assign rxmem_awaddr=mapped_constant(raw_rxmem_awaddr,64'h0000000000000000,64'h000000000000003f);
 wire [7:0] raw_rxmem_awlen;
 assign rxmem_awlen=mapped_constant(raw_rxmem_awlen,64'h0000000000000000,64'h00000000000000f8);
 wire [3:0] raw_rxmem_awid;
 assign rxmem_awid=mapped_constant(raw_rxmem_awid,64'h0000000000000000,64'h000000000000000f);
 wire [2:0] raw_rxmem_awsize;
 assign rxmem_awsize=mapped_constant(raw_rxmem_awsize,64'h0000000000000006,64'h0000000000000007);
 wire [1:0] raw_rxmem_awburst;
 assign rxmem_awburst=mapped_constant(raw_rxmem_awburst,64'h0000000000000001,64'h0000000000000003);
 wire [0:0] raw_rxmem_awlock;
 assign rxmem_awlock=mapped_constant(raw_rxmem_awlock,64'h0000000000000000,64'h0000000000000001);
 wire [3:0] raw_rxmem_awcache;
 assign rxmem_awcache=mapped_constant(raw_rxmem_awcache,64'h0000000000000003,64'h000000000000000f);
 wire [2:0] raw_rxmem_awprot;
 assign rxmem_awprot=mapped_constant(raw_rxmem_awprot,64'h0000000000000000,64'h0000000000000007);
 wire [63:0] raw_rxmem_wstrb;
 assign rxmem_wstrb=mapped_constant(raw_rxmem_wstrb,64'hffffffffffffffff,64'hffffffffffffffff);
 wire [63:0] raw_rxmem_araddr;
 assign rxmem_araddr=mapped_constant(raw_rxmem_araddr,64'h0000000000000000,64'h000000000000003f);
 wire [7:0] raw_rxmem_arlen;
 assign rxmem_arlen=mapped_constant(raw_rxmem_arlen,64'h0000000000000000,64'h00000000000000ff);
 wire [3:0] raw_rxmem_arid;
 assign rxmem_arid=mapped_constant(raw_rxmem_arid,64'h0000000000000000,64'h000000000000000f);
 wire [2:0] raw_rxmem_arsize;
 assign rxmem_arsize=mapped_constant(raw_rxmem_arsize,64'h0000000000000006,64'h0000000000000007);
 wire [1:0] raw_rxmem_arburst;
 assign rxmem_arburst=mapped_constant(raw_rxmem_arburst,64'h0000000000000001,64'h0000000000000003);
 wire [0:0] raw_rxmem_arlock;
 assign rxmem_arlock=mapped_constant(raw_rxmem_arlock,64'h0000000000000000,64'h0000000000000001);
 wire [3:0] raw_rxmem_arcache;
 assign rxmem_arcache=mapped_constant(raw_rxmem_arcache,64'h0000000000000003,64'h000000000000000f);
 wire [2:0] raw_rxmem_arprot;
 assign rxmem_arprot=mapped_constant(raw_rxmem_arprot,64'h0000000000000000,64'h0000000000000007);
 ualink_optical_dma_routed dut(.txmem_araddr(raw_txmem_araddr),.txmem_arid(raw_txmem_arid),.txmem_arsize(raw_txmem_arsize),.txmem_arburst(raw_txmem_arburst),.txmem_arlock(raw_txmem_arlock),.txmem_arcache(raw_txmem_arcache),.txmem_arprot(raw_txmem_arprot),.rxmem_awaddr(raw_rxmem_awaddr),.rxmem_awlen(raw_rxmem_awlen),.rxmem_awid(raw_rxmem_awid),.rxmem_awsize(raw_rxmem_awsize),.rxmem_awburst(raw_rxmem_awburst),.rxmem_awlock(raw_rxmem_awlock),.rxmem_awcache(raw_rxmem_awcache),.rxmem_awprot(raw_rxmem_awprot),.rxmem_wstrb(raw_rxmem_wstrb),.rxmem_araddr(raw_rxmem_araddr),.rxmem_arlen(raw_rxmem_arlen),.rxmem_arid(raw_rxmem_arid),.rxmem_arsize(raw_rxmem_arsize),.rxmem_arburst(raw_rxmem_arburst),.rxmem_arlock(raw_rxmem_arlock),.rxmem_arcache(raw_rxmem_arcache),.rxmem_arprot(raw_rxmem_arprot),.*);
 integer cycles=0,tx_ar_count=0,tx_tails=0,rx_tails=0,write_bytes=0;
 reg allow_app=1,allow_tx_ar=1,allow_aw=1,allow_w=1,allow_fence=1;
 reg warmup=1;wire dropping=warmup;
 // Explicit external APP model, not the actual C27/native MAC path.
 reg [432:0] app_model[0:63];
 integer app_count=0,app_wr=0,app_rd=0;
 wire app_push=app_tx_valid && app_tx_ready && !warmup;
 wire app_pop=app_rx_valid && app_rx_ready;
 always @(posedge clk)begin
  if(rst)begin app_count<=0;app_wr<=0;app_rd<=0;end
  else begin
   if(app_push)begin
    if(app_count>=64)$fatal(1,"APP model overflow");
    app_model[app_wr]<={app_tx_last,app_tx_keep,app_tx_data};app_wr<=(app_wr+1)%64;
   end
   if(app_pop)begin
    if(app_count<=0)$fatal(1,"APP model underflow");
    app_rd<=(app_rd+1)%64;
   end
   case({app_push,app_pop})
    2'b10:app_count<=app_count+1;
    2'b01:app_count<=app_count-1;
    default:app_count<=app_count;
   endcase
  end
 end
 function automatic [7:0] octet(input [63:0] addr);
  octet=8'((addr ^ (addr>>7) ^ (addr>>32) ^ 64'hb3)*37);
 endfunction
 reg tx_active=0;reg [63:0] tx_ptr=0;integer tx_left=0;

 reg aw_seen=0,w_done=0;reg [63:0] aw_base=0;integer aw_beats=0,w_count=0;
 reg [511:0] words[0:7];reg [7:0] memory[0:16383];
 reg fence_pending=0;reg [63:0] fence_address=0;



 integer expected_n=60,tx_seen=0;reg [63:0] expected_source=64'h9fc000000;
 reg held_tx=0;reg [432:0] held_tx_word;
 always @(posedge clk)begin
  cycles<=cycles+1;
  if(rst)begin
   tx_active<=0;phase_txmem_rvalid<=0;tx_ar_count<=0;tx_tails<=0;rx_tails<=0;warmup<=1;tx_seen<=0;
   aw_seen<=0;w_done<=0;w_count<=0;phase_rxmem_bvalid<=0;fence_pending<=0;phase_rxmem_rvalid<=0;write_bytes<=0;held_tx<=0;
  end else begin
   if(held_tx && (!app_tx_valid || {app_tx_last,app_tx_keep,app_tx_data}!==held_tx_word))$fatal(1,"held APP offer changed");
   held_tx<=app_tx_valid && !app_tx_ready;held_tx_word<={app_tx_last,app_tx_keep,app_tx_data};
   if(txmem_arvalid && txmem_arready)begin
    if($isunknown({txmem_arid,txmem_araddr,txmem_arlen,txmem_arsize,txmem_arburst,txmem_arcache,txmem_arprot,txmem_arlock}))$fatal(1,"undefined TX command");
    if(txmem_arid!==0 || txmem_arsize!==6 || txmem_arburst!==1 || txmem_arlen>7)$fatal(1,"bad TX DMA geometry");
    if((^txmem_araddr)===1'bx || txmem_araddr<64'h9fc000000 ||
       65'(txmem_araddr)+((65'(txmem_arlen)+1)<<6)>65'h9fe000000 ||
       int'(txmem_araddr[11:0])+(int'(txmem_arlen)+1)*64>4096 || txmem_araddr[5:0]!=0)$fatal(1,"mapped full TX address guard addr=%h len=%h id=%h size=%h",txmem_araddr,txmem_arlen,txmem_arid,txmem_arsize);
    tx_active<=1;tx_ptr<=txmem_araddr;tx_left<=int'(txmem_arlen)+1;tx_ar_count<=tx_ar_count+1;
   end
   if(tx_active && !txmem_rvalid && cycles%4!=0)begin
    phase_txmem_rvalid<=1;phase_txmem_rlast<=tx_left==1;
    for(integer b=0;b<64;b=b+1)phase_txmem_rdata[b*8+:8]<=octet(tx_ptr+64'(b));
   end
   if(txmem_rvalid && txmem_rready)begin
    phase_txmem_rvalid<=0;tx_ptr<=tx_ptr+64;tx_left<=tx_left-1;if(tx_left==1)tx_active<=0;
   end
   if(app_tx_valid && app_tx_ready)begin
    if($isunknown({app_tx_last,app_tx_keep}))$fatal(1,"undefined APP command");
    for(integer b=0;b<48;b=b+1)if(app_tx_keep[b])begin
     if(app_tx_data[b*8+:8]!==octet(expected_source+64'(tx_seen+b)))$fatal(1,"TX independent byte mismatch");
    end
    if(app_tx_last)begin
     if(tx_seen+$countones(app_tx_keep)!=expected_n)$fatal(1,"wrong TX frame length");
     tx_seen<=0;tx_tails<=tx_tails+1;warmup<=0;
    end else tx_seen<=tx_seen+48;
   end
   if(app_rx_valid && app_rx_ready && app_rx_last)rx_tails<=rx_tails+1;
   if(rxmem_awvalid && rxmem_awready)begin
    if($isunknown({rxmem_awid,rxmem_awaddr,rxmem_awlen,rxmem_awsize,rxmem_awburst,rxmem_awcache,rxmem_awprot,rxmem_awlock}))$fatal(1,"undefined RX write command");
    if(rx_tails==0 || rxmem_awid!==0 || rxmem_awsize!==6 || rxmem_awlen>7)$fatal(1,"RX write before capture/invalid geometry");
    if((^rxmem_awaddr)===1'bx || rxmem_awaddr<64'h9fe000000 ||
       65'(rxmem_awaddr)+((65'(rxmem_awlen)+1)<<6)>65'h9fe004000 ||
       int'(rxmem_awaddr[11:0])+(int'(rxmem_awlen)+1)*64>4096 || rxmem_awaddr[5:0]!=0)$fatal(1,"mapped full RX address guard");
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
    phase_rxmem_bvalid<=1;
   end
   if(rxmem_bvalid && rxmem_bready)begin phase_rxmem_bvalid<=0;aw_seen<=0;w_done<=0;w_count<=0;end
   if(rxmem_arvalid && rxmem_arready)begin
    if($isunknown({rxmem_arid,rxmem_araddr,rxmem_arlen,rxmem_arsize,rxmem_arburst,rxmem_arcache,rxmem_arprot,rxmem_arlock}))$fatal(1,"undefined RX read command");
    if(aw_seen || rxmem_bvalid || rxmem_arid!==0 || rxmem_arlen!==0)$fatal(1,"premature fence");
    if((^rxmem_araddr)===1'bx || rxmem_araddr!=aw_base+64'((aw_beats-1)*64))$fatal(1,"mapped fence must target actual last AW word");
    fence_pending<=1;fence_address<=rxmem_araddr;
   end
   if(fence_pending && !rxmem_rvalid && allow_fence)begin
    phase_rxmem_rvalid<=1;phase_rxmem_rlast<=1;
    for(integer b=0;b<64;b=b+1)phase_rxmem_rdata[b*8+:8]<=memory[int'(fence_address-64'h9fe000000)+b];
   end
   if(rxmem_rvalid && rxmem_rready)begin phase_rxmem_rvalid<=0;fence_pending<=0;end
  end
 end

 // The virtual clk denotes the actual APP BUFG output. Per-sink routed clock
 // insertion is supplied by SDF, not a made-up global clock offset.
 always @(negedge clk)begin
  txmem_arready<=!rst && allow_tx_ar && !tx_active && cycles%5!=1;
  rxmem_awready<=!rst && allow_aw && !aw_seen && cycles%5!=2;
  rxmem_wready<=!rst && allow_w && !w_done && cycles%7!=3;
  rxmem_arready<=!rst && allow_fence && !fence_pending;
  app_tx_ready<=!rst && allow_app && cycles%7!=3 && (warmup || app_count<64);
  app_rx_valid<=!rst && app_count>0;
  if(app_count>0){app_rx_last,app_rx_keep,app_rx_data}<=app_model[app_rd];
  txmem_rvalid<=phase_txmem_rvalid;
  txmem_rlast<=phase_txmem_rlast;
  txmem_rdata<=phase_txmem_rdata;
  rxmem_bvalid<=phase_rxmem_bvalid;
  rxmem_rvalid<=phase_rxmem_rvalid;
  rxmem_rlast<=phase_rxmem_rlast;
  rxmem_rdata<=phase_rxmem_rdata;
 end
 task automatic tick(input integer n);repeat(n)begin @(posedge clk);#1;end endtask
 task automatic reset_epoch;
  @(negedge clk);rst=1;csr_awvalid=0;csr_wvalid=0;csr_bready=0;csr_arvalid=0;csr_rready=0;
  optical_ready=1;optical_fault=0;allow_app=1;allow_tx_ar=1;allow_aw=1;allow_w=1;allow_fence=1;
  txmem_rresp=0;rxmem_bresp=0;rxmem_rresp=0;txmem_rid=0;rxmem_bid=0;rxmem_rid=0;
  tick(6);@(negedge clk);rst=0;tick(6);
 endtask
 task automatic wr(input [11:0] addr,input [31:0] data,input [3:0] strb,input [1:0] response,input integer order);
  @(negedge clk);csr_awaddr=addr;csr_wdata=data;csr_wstrb=strb;
  fork
   begin
    if(order==1)tick(5);@(negedge clk);csr_awvalid=1;
    begin:awwait repeat(200)begin @(posedge clk);if(csr_awready)begin #1;disable awwait;end end $fatal(1,"CSR AW timeout");end
    @(negedge clk);csr_awvalid=0;
   end
   begin
    if(order==2)tick(5);@(negedge clk);csr_wvalid=1;
    begin:wwait repeat(200)begin @(posedge clk);if(csr_wready)begin #1;disable wwait;end end $fatal(1,"CSR W timeout");end
    @(negedge clk);csr_wvalid=0;
   end
  join
  begin:bwait repeat(200)begin @(posedge clk);#1;if(csr_bvalid)disable bwait;end $fatal(1,"CSR B timeout");end
  repeat(7)begin tick(1);if(!csr_bvalid || csr_bresp!==response)$fatal(1,"CSR B response/hold addr=%h got=%h expected=%h",addr,csr_bresp,response);end
  @(negedge clk);csr_bready=1;tick(1);@(negedge clk);csr_bready=0;tick(4);
 endtask
 task automatic rd(input [11:0] addr,output [31:0] data,input [1:0] response);
  @(negedge clk);csr_araddr=addr;csr_arvalid=1;
  begin:arwait repeat(200)begin @(posedge clk);if(csr_arready)begin #1;disable arwait;end end $fatal(1,"CSR AR timeout");end
  @(negedge clk);csr_arvalid=0;
  begin:rwait repeat(200)begin tick(1);if(csr_rvalid)disable rwait;end $fatal(1,"CSR R timeout");end
  data=csr_rdata;
  repeat(5)begin tick(1);if(!csr_rvalid || csr_rresp!==response || csr_rdata!==data)$fatal(1,"CSR R hold/response");end
  @(negedge clk);csr_rready=1;tick(1);@(negedge clk);csr_rready=0;tick(3);
 endtask
 task automatic eq(input [11:0] addr,input [31:0] expected);
  reg [31:0] data;rd(addr,data,0);if(data!==expected)$fatal(1,"CSR read %h got=%h expected=%h",addr,data,expected);
 endtask
 task automatic result_wait(input [11:0] addr,input [31:0] expected);
  reg [31:0] data;
  begin:waitresult
   repeat(1000)begin rd(addr,data,0);if(data[16])begin if(data!==expected)$fatal(1,"wrong result %h %h",data,expected);disable waitresult;end end
   $fatal(1,"result timeout");
  end
 endtask
 reg [31:0] data;integer offset,padded;
 initial begin
  #250; // Allow original glbl/GSR before coordinated fixture reset.
  reset_epoch;
  eq(0,32'h55444d41);eq(4,1);eq(8,3);eq('h98,32'h9468923e);eq('h9c,32'h88a64124);
  eq('h80,32'hfc000000);eq('h84,9);eq('h88,32'hfe000000);eq('h90,32'h02000000);
  wr('h18,2048,15,2,1);eq('h18,60);wr('h1c,256,15,2,2);eq('h1c,0);
  wr('h18,100,1,2,0);eq('h18,60);
  wr('h58,2048,15,2,1);eq('h58,60);wr('h5c,256,15,2,2);eq('h5c,0);
  wr('h58,100,1,2,0);eq('h58,60);
  @(negedge clk);optical_ready=0;wr('h20,1,15,2,0);wr('h60,1,15,2,0);eq('h28,0);eq('h68,0);@(negedge clk);optical_ready=1;wr('h18,100,0,0,0);eq('h18,60);
  wr('h100,1,0,0,0);wr(0,1,0,0,0);wr('h19,1,0,3,0);
  wr('h19,100,15,3,0);wr('h100,1,15,3,0);wr(0,1,15,2,0);rd('h101,data,3);
  rd('hc,data,0);if(!data[13])$fatal(1,"posted rejection not observable");
  // Arm RX before warmup and actual TX; independent configuration is essential.
  wr('h5c,8'hb6,15,0,1);wr('h60,1,15,0,2);
  wr('h50,64,15,2,0);eq('h50,0);wr('h60,1,15,2,0);
  wr('h1c,8'ha5,15,0,2);wr('h20,1,15,0,1);
  result_wait('h24,32'h1a500);eq('h28,1);eq('h2c,1);eq('h6c,0);
  wr('h10,4096,15,2,0);wr('h20,2,15,0,0);
  expected_source=64'h9fc001000;wr('h10,4096,15,0,0);wr('h20,1,15,0,0);
  result_wait('h24,32'h1a500);result_wait('h64,32'h1b600);
  eq('h28,2);eq('h2c,2);eq('h68,1);eq('h6c,1);eq('h70,60);eq('h74,64);
  for(integer b=0;b<64;b=b+1)if(memory[b] !== (b<60?octet(64'h9fc001000+64'(b)):8'b0))$fatal(1,"RX independent byte/padding mismatch");
  wr('h20,2,15,0,0);wr('h60,2,15,0,0);
  // Same epoch full-size frame, no additional warmup. Cross chunk/burst boundaries.
  expected_n=1514;expected_source=64'h9fc001fc0;wr('h10,8128,15,0,0);wr('h18,1514,15,0,0);
  wr('h50,4096,15,0,0);wr('h58,1514,15,0,0);wr('h60,1,15,0,0);wr('h20,1,15,0,0);
  result_wait('h24,32'h1a500);result_wait('h64,32'h1b600);
  for(integer b=0;b<1536;b=b+1)if(memory[4096+b] !== (b<1514?octet(expected_source+64'(b)):8'b0))$fatal(1,"RX full frame byte/padding mismatch");
  eq('h2c,3);eq('h6c,2);wr('h20,2,15,0,0);wr('h60,2,15,0,0);
  // Three further full frames force real DMA FIFO pointers across wrap.
  for(integer frame=1;frame<=3;frame=frame+1)begin
   expected_source=64'h9fc001fc1+64'(frame*64);
   wr('h10,8129+frame*64,15,0,0);wr('h60,1,15,0,0);wr('h20,1,15,0,0);
   result_wait('h24,32'h1a500);result_wait('h64,32'h1b600);
   for(integer b=0;b<1536;b=b+1)if(memory[4096+b] !== (b<1514?octet(expected_source+64'(b)):8'b0))$fatal(1,"mapped repeat byte/padding mismatch");
   eq('h2c,3+frame);eq('h6c,2+frame);wr('h20,2,15,0,0);wr('h60,2,15,0,0);
  end

  // Invalid descriptor is accepted once, then known range error with no DDR reads.
  wr('h18,59,15,0,0);offset=tx_ar_count;wr('h20,1,15,0,0);result_wait('h24,32'h1a501);
  if(tx_ar_count!=offset)$fatal(1,"invalid descriptor touched DDR");wr('h20,2,15,0,0);
  // Held AR cannot be canceled by PHY fault or result consume.
  wr('h18,60,15,0,0);allow_tx_ar=0;wr('h20,1,15,0,0);
  begin:heldar repeat(200)begin tick(1);if(txmem_arvalid)disable heldar;end $fatal(1,"no held TX AR");end
  @(negedge clk);optical_fault=1;tick(10);result_wait('h24,32'h1a514);wr('h20,2,15,0,0);
  wr('h10,0,15,2,0);wr('h20,1,15,2,0);tick(20);
  rd('hc,data,0);if(!txmem_arvalid || (data&32'h3c)!==32'h34)$fatal(1,"consume recovered UNKNOWN ownership");
  // RX UNKNOWN after partial capture remains owned, independently of TX admission.
  reset_epoch;wr('h60,1,15,0,0);wr('h1c,7,15,0,0);allow_app=0;wr('h20,1,15,0,0);
  begin:heldapp repeat(3000)begin tick(1);if(app_tx_valid)disable heldapp;end $fatal(1,"no held APP");end
  @(negedge clk);optical_fault=1;tick(10);
  result_wait('h24,32'h10714);result_wait('h64,32'h10013);
  wr('h20,2,15,0,0);wr('h60,2,15,0,0);wr('h50,0,15,2,0);
  rd('hc,data,0);if(!app_tx_valid || (data&32'h680)!==32'h680)$fatal(1,"fault withdrew APP or released RX");
  $display("PASS OPTICAL_PHASED actual_routed_parent_netlist explicit_DDR_APP_models 6116_checked_bytes 92_padding_bytes");$finish;
 end
 initial begin #10000000;$fatal(1,"timeout");end
endmodule
