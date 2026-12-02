`timescale 1ps/1ps
// Interface stimulus only: real XPM/C12/HIFM FIFO, no MAC/GT behavioral substitute.
module optical_session_case #(parameter SLOTS=16)(output reg done=0);
 reg isolation_reset=1,app_clk=0,mac_tx_clk=0,mac_rx_clk=0,start=0;
 reg tx_clock_run=1,rx_clock_run=1;
 always #2000 app_clk=~app_clk;
 always #1280 if(tx_clock_run)mac_tx_clk=~mac_tx_clk;else mac_tx_clk=0;
 always #1667 if(rx_clock_run)mac_rx_clk=~mac_rx_clk;else mac_rx_clk=0;
 reg native_tx_resetn=0,native_rx_resetn=0,native_core_tx_reset=1,native_core_rx_reset=1;
 wire session_ready,fault;
 reg app_tx_valid=0,app_tx_last=0,app_rx_ready=0,mac_tx_ready=0;
 reg [383:0] app_tx_data=0,mac_rx_data=0;
 reg [47:0] app_tx_keep=0;
 reg [65:0] mac_rx_keep_user=0;
 reg mac_rx_valid=0,mac_rx_last=0;
 wire app_tx_ready,app_rx_valid,app_rx_last,mac_tx_valid,mac_tx_last;
 wire [383:0] app_rx_data,mac_tx_data;wire [47:0] app_rx_keep;wire [65:0] mac_tx_keep_user;
 wire tx_boundary_pending;
 wire [31:0] tx_tail_handshakes,rx_tail_handshakes,tx_published,tx_dropped,tx_bad,tx_to_boundary;
 wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_to_boundary;
 ualink_optical_session #(.SLOT_COUNT(SLOTS)) dut(.*);
 integer tx_beats=0,rx_beats=0;
 reg check_tx=0,check_rx=0;
 function automatic [7:0] pattern(input integer n);pattern=8'(n*13+7);endfunction
 always @(posedge mac_tx_clk)if(mac_tx_valid && mac_tx_ready)begin
  if(check_tx)begin
   for(integer b=0;b<48;b=b+1)begin
    if(mac_tx_keep_user[(b/8)*11+b%8] !== (tx_beats*48+b<60))$fatal(1,"TX keep");
    if(tx_beats*48+b<60 && mac_tx_data[b*8+:8]!==pattern(tx_beats*48+b))$fatal(1,"TX byte");
   end
   if(mac_tx_last !== (tx_beats==1))$fatal(1,"TX boundary");
  end
  tx_beats=tx_beats+1;
 end
 always @(posedge app_clk)if(app_rx_valid && app_rx_ready)begin
  if(check_rx)begin
   for(integer b=0;b<48;b=b+1)begin
    if(app_rx_keep[b] !== (rx_beats*48+b<60))$fatal(1,"RX keep");
    if(rx_beats*48+b<60 && app_rx_data[b*8+:8]!==pattern(rx_beats*48+b))$fatal(1,"RX byte");
   end
   if(app_rx_last !== (rx_beats==1))$fatal(1,"RX boundary");
  end
  rx_beats=rx_beats+1;
 end
 task automatic atick;begin @(posedge app_clk);#1;end endtask
 task automatic ready_wait;
  integer cycles;
  begin cycles=0;while(!session_ready)begin atick();cycles=cycles+1;if(cycles>250 || fault)$fatal(1,"session did not qualify");end end
 endtask
 task automatic reset_session;
  begin
   tx_clock_run=1;rx_clock_run=1;check_tx=0;check_rx=0;start=0;
   isolation_reset=1;native_tx_resetn=0;native_rx_resetn=0;native_core_tx_reset=1;native_core_rx_reset=1;
   app_tx_valid=0;mac_rx_valid=0;app_rx_ready=0;mac_tx_ready=0;
   repeat(30)atick();tx_beats=0;rx_beats=0;
   @(negedge app_clk);isolation_reset=0;start=1;
   repeat(15)begin atick();if(session_ready || app_tx_ready)$fatal(1,"ready before real PHY qualification");end
   @(negedge app_clk);native_tx_resetn=1;native_core_tx_reset=0;
   repeat(12)begin atick();if(session_ready)$fatal(1,"ready with RX reset");end
   @(negedge app_clk);native_rx_resetn=1;native_core_rx_reset=0;
   ready_wait();
   // C11 deliberately discards to the first observed RX last after reset.
   send_rx();repeat(40)atick();
   if(rx_resync!=1 || rx_published!=0 || app_rx_valid)$fatal(1,"startup resynchronization contract");
  end
 endtask
 task automatic send_tx;
  begin
   for(integer beat=0;beat<2;beat=beat+1)begin
    @(negedge app_clk);app_tx_valid=1;app_tx_last=beat==1;
    for(integer b=0;b<48;b=b+1)begin app_tx_data[b*8+:8]=pattern(beat*48+b);app_tx_keep[b]=beat*48+b<60;end
    do @(posedge app_clk);while(!app_tx_ready);
   end
   @(negedge app_clk);app_tx_valid=0;
  end
 endtask
 task automatic send_rx;
  begin
   for(integer beat=0;beat<2;beat=beat+1)begin
    @(negedge mac_rx_clk);mac_rx_valid=1;mac_rx_last=beat==1;mac_rx_keep_user=0;
    for(integer b=0;b<48;b=b+1)begin
     mac_rx_data[b*8+:8]=pattern(beat*48+b);mac_rx_keep_user[(b/8)*11+b%8]=beat*48+b<60;
    end
   end
   @(negedge mac_rx_clk);mac_rx_valid=0;
  end
 endtask
 task automatic fault_wait;
  integer cycles;
  begin cycles=0;while(!fault)begin atick();cycles=cycles+1;if(cycles>40)$fatal(1,"missed PHY loss while clock stopped");end
   if(session_ready || app_tx_ready)$fatal(1,"fault did not close new admission");
  end
 endtask
 task automatic sticky_check;
  begin
   start=0;repeat(10)atick();start=1;repeat(20)atick();
   if(!fault || session_ready || app_tx_ready)$fatal(1,"start retry cleared quarantine");
  end
 endtask
 reg [450:0] held_tx;
 reg [432:0] held_rx;
 initial begin
  reset_session();check_tx=1;check_rx=1;
  fork send_tx();send_rx();join
  while(!mac_tx_valid)atick();held_tx={mac_tx_last,mac_tx_keep_user,mac_tx_data};
  repeat(8)begin atick();if(!mac_tx_valid || {mac_tx_last,mac_tx_keep_user,mac_tx_data}!==held_tx)$fatal(1,"native stalled offer changed");end
  mac_tx_ready=1;
  while(!app_rx_valid)atick();held_rx={app_rx_last,app_rx_keep,app_rx_data};
  repeat(8)begin atick();if(!app_rx_valid || {app_rx_last,app_rx_keep,app_rx_data}!==held_rx)$fatal(1,"app stalled RX changed");end
  app_rx_ready=1;
  while(tx_tail_handshakes!=1 || rx_tail_handshakes!=1)atick();
  if(tx_beats!=2 || rx_beats!=2)$fatal(1,"wrong normal transfer count");
  // Stalled external offer survives Core reset and a stopped native clock.
  reset_session();send_tx();while(!mac_tx_valid)atick();held_tx={mac_tx_last,mac_tx_keep_user,mac_tx_data};
  @(negedge mac_tx_clk);tx_clock_run=0;native_core_tx_reset=1;fault_wait();
  if(!mac_tx_valid || !tx_boundary_pending || {mac_tx_last,mac_tx_keep_user,mac_tx_data}!==held_tx)$fatal(1,"Core reset withdrew external MAC offer");
  native_core_tx_reset=0;sticky_check();tx_clock_run=1;
  repeat(15)atick();if(!mac_tx_valid || tx_published!=1)$fatal(1,"implicit buffer flush");
  mac_tx_ready=1;repeat(25)atick();
  if(tx_beats!=1 || mac_tx_valid || tx_tail_handshakes!=0 || tx_published!=1)$fatal(1,"new beat escaped quarantine");
  // Real user reset can cancel AXIS, but retains pending data and no replay.
  reset_session();send_tx();while(!mac_tx_valid)atick();
  @(negedge mac_tx_clk);tx_clock_run=0;native_tx_resetn=0;fault_wait();
  if(mac_tx_valid || !tx_boundary_pending || tx_published!=1)$fatal(1,"user reset lost pending reference");
  native_tx_resetn=1;tx_clock_run=1;mac_tx_ready=1;sticky_check();
  if(mac_tx_valid || !tx_boundary_pending || tx_beats!=0)$fatal(1,"cancelled old beat replayed");
  // Completed RX frame remains owned after a short loss pulse with RX stopped.
  reset_session();send_rx();while(!app_rx_valid)atick();held_rx={app_rx_last,app_rx_keep,app_rx_data};
  @(negedge mac_rx_clk);rx_clock_run=0;native_core_rx_reset=1;#1000;native_core_rx_reset=0;fault_wait();
  if(!app_rx_valid || {app_rx_last,app_rx_keep,app_rx_data}!==held_rx)$fatal(1,"RX loss discarded offered data");
  rx_clock_run=1;sticky_check();send_rx();repeat(25)atick();
  if(rx_published!=1 || rx_tail_handshakes!=0)$fatal(1,"new RX published after quarantine");
  check_rx=1;app_rx_ready=1;while(rx_tail_handshakes!=1)atick();
  if(rx_beats!=2)$fatal(1,"retained RX did not drain explicitly");
  reset_session();if(fault || !session_ready)$fatal(1,"coordinated reset did not recover");
  $display("PASS OPTICAL_SESSION SLOTS=%0d normal_bytes=120 core_loss=1 user_reset=1 rx_pulse_loss=1 no_auto_flush_or_replay",SLOTS);
  done=1;
 end
 initial begin #100000000;$fatal(1,"session timeout SLOTS=%0d",SLOTS);end
endmodule
module ualink_optical_session_tb;
 wire a,b;
 optical_session_case #(.SLOTS(2)) small_case(a);
 optical_session_case #(.SLOTS(16)) production_case(b);
 initial begin wait(a && b);$display("PASS OPTICAL_SESSION real_XPM_HIFM_FIFO_interface_only_NOT_MAC_GT");$finish;end
endmodule
