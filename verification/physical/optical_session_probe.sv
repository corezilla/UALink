// Registered 16-slot C27 context. Not full MAC/GT/NoC/board timing signoff.
module optical_session_probe(input wire ctrl_clk,
 input wire isolation_reset,app_clk,mac_tx_clk,mac_rx_clk,start,
 input wire native_tx_resetn,native_rx_resetn,native_core_tx_reset,native_core_rx_reset,
 output wire session_ready,output wire fault,
 input wire app_tx_valid,app_tx_last,output wire app_tx_ready,
 input wire [383:0] app_tx_data,input wire [47:0] app_tx_keep,
 output wire app_rx_valid,app_rx_last,input wire app_rx_ready,
 output wire [383:0] app_rx_data,output wire [47:0] app_rx_keep,
 output wire mac_tx_valid,mac_tx_last,input wire mac_tx_ready,
 output wire [383:0] mac_tx_data,output wire [65:0] mac_tx_keep_user,
 input wire mac_rx_valid,mac_rx_last,input wire [383:0] mac_rx_data,input wire [65:0] mac_rx_keep_user,
 output wire tx_boundary_pending,
 output wire [31:0] tx_tail_handshakes,rx_tail_handshakes,
 output wire [31:0] tx_published,tx_dropped,tx_bad,tx_to_boundary,
 output wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_to_boundary
);
wire ac; BUFG buf_ac(.I(app_clk),.O(ac));
wire tc; BUFG buf_tc(.I(mac_tx_clk),.O(tc));
wire rc; BUFG buf_rc(.I(mac_rx_clk),.O(rc));
wire cc; BUFG buf_cc(.I(ctrl_clk),.O(cc));
reg  isolation_reset_q;
always @(posedge ac) isolation_reset_q<=isolation_reset;
reg  start_q;
always @(posedge ac) start_q<=start;
reg  native_tx_resetn_q;
always @(posedge cc) native_tx_resetn_q<=native_tx_resetn;
reg  native_rx_resetn_q;
always @(posedge cc) native_rx_resetn_q<=native_rx_resetn;
reg  native_core_tx_reset_q;
always @(posedge cc) native_core_tx_reset_q<=native_core_tx_reset;
reg  native_core_rx_reset_q;
always @(posedge cc) native_core_rx_reset_q<=native_core_rx_reset;
wire  session_ready_d;
reg  session_ready_q;
always @(posedge ac) session_ready_q<=session_ready_d;
assign session_ready=session_ready_q;
wire  fault_d;
reg  fault_q;
always @(posedge ac) fault_q<=fault_d;
assign fault=fault_q;
reg  app_tx_valid_q;
always @(posedge ac) app_tx_valid_q<=app_tx_valid;
reg  app_tx_last_q;
always @(posedge ac) app_tx_last_q<=app_tx_last;
wire  app_tx_ready_d;
reg  app_tx_ready_q;
always @(posedge ac) app_tx_ready_q<=app_tx_ready_d;
assign app_tx_ready=app_tx_ready_q;
reg [383:0] app_tx_data_q;
always @(posedge ac) app_tx_data_q<=app_tx_data;
reg [47:0] app_tx_keep_q;
always @(posedge ac) app_tx_keep_q<=app_tx_keep;
wire  app_rx_valid_d;
reg  app_rx_valid_q;
always @(posedge ac) app_rx_valid_q<=app_rx_valid_d;
assign app_rx_valid=app_rx_valid_q;
wire  app_rx_last_d;
reg  app_rx_last_q;
always @(posedge ac) app_rx_last_q<=app_rx_last_d;
assign app_rx_last=app_rx_last_q;
reg  app_rx_ready_q;
always @(posedge ac) app_rx_ready_q<=app_rx_ready;
wire [383:0] app_rx_data_d;
reg [383:0] app_rx_data_q;
always @(posedge ac) app_rx_data_q<=app_rx_data_d;
assign app_rx_data=app_rx_data_q;
wire [47:0] app_rx_keep_d;
reg [47:0] app_rx_keep_q;
always @(posedge ac) app_rx_keep_q<=app_rx_keep_d;
assign app_rx_keep=app_rx_keep_q;
wire  mac_tx_valid_d;
reg  mac_tx_valid_q;
always @(posedge tc) mac_tx_valid_q<=mac_tx_valid_d;
assign mac_tx_valid=mac_tx_valid_q;
wire  mac_tx_last_d;
reg  mac_tx_last_q;
always @(posedge tc) mac_tx_last_q<=mac_tx_last_d;
assign mac_tx_last=mac_tx_last_q;
reg  mac_tx_ready_q;
always @(posedge tc) mac_tx_ready_q<=mac_tx_ready;
wire [383:0] mac_tx_data_d;
reg [383:0] mac_tx_data_q;
always @(posedge tc) mac_tx_data_q<=mac_tx_data_d;
assign mac_tx_data=mac_tx_data_q;
wire [65:0] mac_tx_keep_user_d;
reg [65:0] mac_tx_keep_user_q;
always @(posedge tc) mac_tx_keep_user_q<=mac_tx_keep_user_d;
assign mac_tx_keep_user=mac_tx_keep_user_q;
reg  mac_rx_valid_q;
always @(posedge rc) mac_rx_valid_q<=mac_rx_valid;
reg  mac_rx_last_q;
always @(posedge rc) mac_rx_last_q<=mac_rx_last;
reg [383:0] mac_rx_data_q;
always @(posedge rc) mac_rx_data_q<=mac_rx_data;
reg [65:0] mac_rx_keep_user_q;
always @(posedge rc) mac_rx_keep_user_q<=mac_rx_keep_user;
wire  tx_boundary_pending_d;
reg  tx_boundary_pending_q;
always @(posedge tc) tx_boundary_pending_q<=tx_boundary_pending_d;
assign tx_boundary_pending=tx_boundary_pending_q;
wire [31:0] tx_tail_handshakes_d;
reg [31:0] tx_tail_handshakes_q;
always @(posedge tc) tx_tail_handshakes_q<=tx_tail_handshakes_d;
assign tx_tail_handshakes=tx_tail_handshakes_q;
wire [31:0] rx_tail_handshakes_d;
reg [31:0] rx_tail_handshakes_q;
always @(posedge ac) rx_tail_handshakes_q<=rx_tail_handshakes_d;
assign rx_tail_handshakes=rx_tail_handshakes_q;
wire [31:0] tx_published_d;
reg [31:0] tx_published_q;
always @(posedge ac) tx_published_q<=tx_published_d;
assign tx_published=tx_published_q;
wire [31:0] tx_dropped_d;
reg [31:0] tx_dropped_q;
always @(posedge ac) tx_dropped_q<=tx_dropped_d;
assign tx_dropped=tx_dropped_q;
wire [31:0] tx_bad_d;
reg [31:0] tx_bad_q;
always @(posedge ac) tx_bad_q<=tx_bad_d;
assign tx_bad=tx_bad_q;
wire [31:0] tx_to_boundary_d;
reg [31:0] tx_to_boundary_q;
always @(posedge tc) tx_to_boundary_q<=tx_to_boundary_d;
assign tx_to_boundary=tx_to_boundary_q;
wire [31:0] rx_published_d;
reg [31:0] rx_published_q;
always @(posedge rc) rx_published_q<=rx_published_d;
assign rx_published=rx_published_q;
wire [31:0] rx_dropped_d;
reg [31:0] rx_dropped_q;
always @(posedge rc) rx_dropped_q<=rx_dropped_d;
assign rx_dropped=rx_dropped_q;
wire [31:0] rx_bad_d;
reg [31:0] rx_bad_q;
always @(posedge rc) rx_bad_q<=rx_bad_d;
assign rx_bad=rx_bad_q;
wire [31:0] rx_no_slot_d;
reg [31:0] rx_no_slot_q;
always @(posedge rc) rx_no_slot_q<=rx_no_slot_d;
assign rx_no_slot=rx_no_slot_q;
wire [31:0] rx_resync_d;
reg [31:0] rx_resync_q;
always @(posedge rc) rx_resync_q<=rx_resync_d;
assign rx_resync=rx_resync_q;
wire [31:0] rx_to_boundary_d;
reg [31:0] rx_to_boundary_q;
always @(posedge ac) rx_to_boundary_q<=rx_to_boundary_d;
assign rx_to_boundary=rx_to_boundary_q;
ualink_optical_session #(.SLOT_COUNT(16)) dut(.isolation_reset(isolation_reset_q),.app_clk(ac),.mac_tx_clk(tc),.mac_rx_clk(rc),.start(start_q),.native_tx_resetn(native_tx_resetn_q),.native_rx_resetn(native_rx_resetn_q),.native_core_tx_reset(native_core_tx_reset_q),.native_core_rx_reset(native_core_rx_reset_q),.session_ready(session_ready_d),.fault(fault_d),.app_tx_valid(app_tx_valid_q),.app_tx_last(app_tx_last_q),.app_tx_ready(app_tx_ready_d),.app_tx_data(app_tx_data_q),.app_tx_keep(app_tx_keep_q),.app_rx_valid(app_rx_valid_d),.app_rx_last(app_rx_last_d),.app_rx_ready(app_rx_ready_q),.app_rx_data(app_rx_data_d),.app_rx_keep(app_rx_keep_d),.mac_tx_valid(mac_tx_valid_d),.mac_tx_last(mac_tx_last_d),.mac_tx_ready(mac_tx_ready_q),.mac_tx_data(mac_tx_data_d),.mac_tx_keep_user(mac_tx_keep_user_d),.mac_rx_valid(mac_rx_valid_q),.mac_rx_last(mac_rx_last_q),.mac_rx_data(mac_rx_data_q),.mac_rx_keep_user(mac_rx_keep_user_q),.tx_boundary_pending(tx_boundary_pending_d),.tx_tail_handshakes(tx_tail_handshakes_d),.rx_tail_handshakes(rx_tail_handshakes_d),.tx_published(tx_published_d),.tx_dropped(tx_dropped_d),.tx_bad(tx_bad_d),.tx_to_boundary(tx_to_boundary_d),.rx_published(rx_published_d),.rx_dropped(rx_dropped_d),.rx_bad(rx_bad_d),.rx_no_slot(rx_no_slot_d),.rx_resync(rx_resync_d),.rx_to_boundary(rx_to_boundary_d));
endmodule
