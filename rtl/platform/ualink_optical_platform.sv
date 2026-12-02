`timescale 1ns/1ps
// Real native MAC/GTM plus management and C27 frame ownership; no standard Core codec.
module ualink_optical_platform #(parameter [63:0] BUILD_ID=0)(
 (* X_INTERFACE_INFO="xilinx.com:signal:clock:1.0 CLK CLK", X_INTERFACE_PARAMETER="ASSOCIATED_BUSIF uopt:mac:gt:app_tx:app_rx, ASSOCIATED_RESET rst_n" *)
 input wire clk,
 (* X_INTERFACE_INFO="xilinx.com:signal:reset:1.0 RST_N RST", X_INTERFACE_PARAMETER="POLARITY ACTIVE_LOW" *)
 input wire rst_n,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWADDR" *)
 input wire [11:0] local_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWPROT" *)
 input wire [2:0] local_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWVALID" *)
 input wire local_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt AWREADY" *)
 output wire local_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WDATA" *)
 input wire [31:0] local_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WSTRB" *)
 input wire [3:0] local_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WVALID" *)
 input wire local_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt WREADY" *)
 output wire local_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt BRESP" *)
 output wire [1:0] local_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt BVALID" *)
 output wire local_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt BREADY" *)
 input wire local_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12" *)
 input wire [11:0] local_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARPROT" *)
 input wire [2:0] local_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARVALID" *)
 input wire local_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt ARREADY" *)
 output wire local_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RDATA" *)
 output wire [31:0] local_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RRESP" *)
 output wire [1:0] local_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RVALID" *)
 output wire local_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 uopt RREADY" *)
 input wire local_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWADDR" *)
 input wire [15:0] mac_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWPROT" *)
 input wire [2:0] mac_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWVALID" *)
 input wire mac_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac AWREADY" *)
 output wire mac_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WDATA" *)
 input wire [31:0] mac_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WSTRB" *)
 input wire [3:0] mac_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WVALID" *)
 input wire mac_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac WREADY" *)
 output wire mac_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac BRESP" *)
 output wire [1:0] mac_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac BVALID" *)
 output wire mac_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac BREADY" *)
 input wire mac_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 16" *)
 input wire [15:0] mac_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARPROT" *)
 input wire [2:0] mac_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARVALID" *)
 input wire mac_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac ARREADY" *)
 output wire mac_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RDATA" *)
 output wire [31:0] mac_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RRESP" *)
 output wire [1:0] mac_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RVALID" *)
 output wire mac_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 mac RREADY" *)
 input wire mac_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWADDR" *)
 input wire [17:0] gt_awaddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWPROT" *)
 input wire [2:0] gt_awprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWVALID" *)
 input wire gt_awvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt AWREADY" *)
 output wire gt_awready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WDATA" *)
 input wire [31:0] gt_wdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WSTRB" *)
 input wire [3:0] gt_wstrb,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WVALID" *)
 input wire gt_wvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt WREADY" *)
 output wire gt_wready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt BRESP" *)
 output wire [1:0] gt_bresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt BVALID" *)
 output wire gt_bvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt BREADY" *)
 input wire gt_bready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARADDR", X_INTERFACE_PARAMETER="PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 18" *)
 input wire [17:0] gt_araddr,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARPROT" *)
 input wire [2:0] gt_arprot,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARVALID" *)
 input wire gt_arvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt ARREADY" *)
 output wire gt_arready,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RDATA" *)
 output wire [31:0] gt_rdata,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RRESP" *)
 output wire [1:0] gt_rresp,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RVALID" *)
 output wire gt_rvalid,
 (* X_INTERFACE_INFO="xilinx.com:interface:aximm:1.0 gt RREADY" *)
 input wire gt_rready,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TDATA" *)
 input wire [383:0] app_tx_data,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TKEEP" *)
 input wire [47:0] app_tx_keep,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TVALID" *)
 input wire app_tx_valid,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TLAST" *)
 input wire app_tx_last,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_tx TREADY" *)
 output wire app_tx_ready,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TDATA" *)
 output wire [383:0] app_rx_data,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TKEEP" *)
 output wire [47:0] app_rx_keep,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TVALID" *)
 output wire app_rx_valid,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TLAST" *)
 output wire app_rx_last,
 (* X_INTERFACE_INFO="xilinx.com:interface:axis:1.0 app_rx TREADY" *)
 input wire app_rx_ready,
 output wire app_ready,
 output wire app_fault,
 (* X_INTERFACE_INFO="xilinx.com:interface:diff_clock:1.0 fiber100_refclk CLK_P", X_INTERFACE_PARAMETER="FREQ_HZ 156250000" *)
 input wire fiber100_refclk_p,
 (* X_INTERFACE_INFO="xilinx.com:interface:diff_clock:1.0 fiber100_refclk CLK_N", X_INTERFACE_PARAMETER="FREQ_HZ 156250000" *)
 input wire fiber100_refclk_n,
 input wire [3:0] fiber100_rxp,
 input wire [3:0] fiber100_rxn,
 output wire [3:0] fiber100_txp,
 output wire [3:0] fiber100_txn,
 input wire [1:0] PRESENT,
 input wire [1:0] LOS,
 output wire [1:0] LPMODE,
 output wire [1:0] Fiber_RST
);
 wire mac_quarantined,gt_quarantined,mac_native_pending,gt_native_pending;
 wire started,gt_reset,link_fault,session_ready,session_fault,tx_pending;
 wire axis_locked,axis_locked_sync,por_reset;
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) lock_sync(
  .src_clk(clk),.src_in(axis_locked),.dest_clk(clk),.dest_out(axis_locked_sync));
 xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1)) por_reset_boundary(
  .src_rst(!rst_n),.dest_clk(clk),.dest_rst(por_reset));
 reg [8:0] por_count,mac_por_count;
 reg clock_por_done,phy_por_done,mac_release;
 reg [1:0] mac_por_state;
 wire gt_done_sync;
 // Status is asynchronous to management. Never use it directly as an ordinary CE.
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) gt_done_sync_boundary(
  .src_clk(clk),.src_in(reset_done[0]),.dest_clk(clk),.dest_out(gt_done_sync));
 // Initial native-example ordering: clock lock -> GT -> later MAC reset pulse.
 // DONE never auto-restarts on link/lock loss; global coordinated reset alone does.
 always @(posedge clk)begin
  if(por_reset)begin
   por_count<=0;clock_por_done<=0;mac_por_count<=0;
   mac_por_state<=0;phy_por_done<=0;mac_release<=0;
  end else begin
   if(!clock_por_done)begin
    if(!axis_locked_sync)por_count<=0;
    else if(por_count==399)clock_por_done<=1;
    else por_count<=por_count+1'b1;
   end
   if(!clock_por_done)begin mac_release<=0;mac_por_count<=0;end
   else case(mac_por_state)
    0:begin
     mac_release<=1; // GT clocks may initialize before the final MAC reset pulse.
     if(gt_reset || !gt_done_sync || !axis_locked_sync)mac_por_count<=0;
     else if(mac_por_count==399)begin
      mac_por_count<=0;mac_release<=0;mac_por_state<=1;
     end else mac_por_count<=mac_por_count+1'b1;
    end
    1:begin
     mac_release<=0;
     if(gt_reset || !gt_done_sync || !axis_locked_sync)mac_por_count<=0;
     else if(mac_por_count==399)begin
      mac_release<=1;phy_por_done<=1;mac_por_state<=2;
     end else mac_por_count<=mac_por_count+1'b1;
    end
    2:begin end // Retain release even if clocks/link disappear; ownership is not reset.
    default:begin mac_release<=0;end // Corrupt control state cannot fabricate POR completion.
   endcase
  end
 end
 wire gt_resetn=rst_n && clock_por_done;
 wire native_resetn=rst_n && mac_release;
 wire [383:0] native_tx_data,native_rx_data;
 wire [65:0] native_tx_user,native_rx_user;
 wire native_tx_valid,native_tx_last,native_tx_ready,native_rx_valid,native_rx_last;
 wire tx_clk,rx_clk,tx_resetn,rx_resetn,core_tx_reset,core_rx_reset;
 wire bad_fcs,rx_aligned,rx_status,rx_overflow,tx_underflow;
 wire [3:0] reset_done;
 wire [31:0] tx_tail_native,rx_tail_app,tx_published,tx_dropped,tx_bad,tx_to_boundary;
 wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_to_boundary;
 assign LPMODE=2'b00;
 assign Fiber_RST=2'b11;
 wire [15:0] m_mac_awaddr;
 wire m_mac_awvalid;
 wire m_mac_awready;
 wire [31:0] m_mac_wdata;
 wire m_mac_wvalid;
 wire m_mac_wready;
 wire [1:0] m_mac_bresp;
 wire m_mac_bvalid;
 wire m_mac_bready;
 wire [15:0] m_mac_araddr;
 wire m_mac_arvalid;
 wire m_mac_arready;
 wire [31:0] m_mac_rdata;
 wire [1:0] m_mac_rresp;
 wire m_mac_rvalid;
 wire m_mac_rready;
 ualink_axil_fullword #(.ADDR_WIDTH(16)) mac_bridge(
 .clk(clk),.rst_n(rst_n),.quarantined(mac_quarantined),.native_pending(mac_native_pending),
 .s_awaddr(mac_awaddr),
 .s_awprot(mac_awprot),
 .s_awvalid(mac_awvalid),
 .s_awready(mac_awready),
 .s_wdata(mac_wdata),
 .s_wstrb(mac_wstrb),
 .s_wvalid(mac_wvalid),
 .s_wready(mac_wready),
 .s_bresp(mac_bresp),
 .s_bvalid(mac_bvalid),
 .s_bready(mac_bready),
 .s_araddr(mac_araddr),
 .s_arprot(mac_arprot),
 .s_arvalid(mac_arvalid),
 .s_arready(mac_arready),
 .s_rdata(mac_rdata),
 .s_rresp(mac_rresp),
 .s_rvalid(mac_rvalid),
 .s_rready(mac_rready),
 .m_awaddr(m_mac_awaddr),
 .m_awvalid(m_mac_awvalid),
 .m_awready(m_mac_awready),
 .m_wdata(m_mac_wdata),
 .m_wvalid(m_mac_wvalid),
 .m_wready(m_mac_wready),
 .m_bresp(m_mac_bresp),
 .m_bvalid(m_mac_bvalid),
 .m_bready(m_mac_bready),
 .m_araddr(m_mac_araddr),
 .m_arvalid(m_mac_arvalid),
 .m_arready(m_mac_arready),
 .m_rdata(m_mac_rdata),
 .m_rresp(m_mac_rresp),
 .m_rvalid(m_mac_rvalid),
 .m_rready(m_mac_rready)
 );
 wire [17:0] m_gt_awaddr;
 wire m_gt_awvalid;
 wire m_gt_awready;
 wire [31:0] m_gt_wdata;
 wire m_gt_wvalid;
 wire m_gt_wready;
 wire [1:0] m_gt_bresp;
 wire m_gt_bvalid;
 wire m_gt_bready;
 wire [17:0] m_gt_araddr;
 wire m_gt_arvalid;
 wire m_gt_arready;
 wire [31:0] m_gt_rdata;
 wire [1:0] m_gt_rresp;
 wire m_gt_rvalid;
 wire m_gt_rready;
 ualink_axil_fullword #(.ADDR_WIDTH(18)) gt_bridge(
 .clk(clk),.rst_n(rst_n),.quarantined(gt_quarantined),.native_pending(gt_native_pending),
 .s_awaddr(gt_awaddr),
 .s_awprot(gt_awprot),
 .s_awvalid(gt_awvalid),
 .s_awready(gt_awready),
 .s_wdata(gt_wdata),
 .s_wstrb(gt_wstrb),
 .s_wvalid(gt_wvalid),
 .s_wready(gt_wready),
 .s_bresp(gt_bresp),
 .s_bvalid(gt_bvalid),
 .s_bready(gt_bready),
 .s_araddr(gt_araddr),
 .s_arprot(gt_arprot),
 .s_arvalid(gt_arvalid),
 .s_arready(gt_arready),
 .s_rdata(gt_rdata),
 .s_rresp(gt_rresp),
 .s_rvalid(gt_rvalid),
 .s_rready(gt_rready),
 .m_awaddr(m_gt_awaddr),
 .m_awvalid(m_gt_awvalid),
 .m_awready(m_gt_awready),
 .m_wdata(m_gt_wdata),
 .m_wvalid(m_gt_wvalid),
 .m_wready(m_gt_wready),
 .m_bresp(m_gt_bresp),
 .m_bvalid(m_gt_bvalid),
 .m_bready(m_gt_bready),
 .m_araddr(m_gt_araddr),
 .m_arvalid(m_gt_arvalid),
 .m_arready(m_gt_arready),
 .m_rdata(m_gt_rdata),
 .m_rresp(m_gt_rresp),
 .m_rvalid(m_gt_rvalid),
 .m_rready(m_gt_rready)
 );
 ualink_optical_control #(.BUILD_ID(BUILD_ID)) control(
 .clk(clk),.rst_n(rst_n),
 .csr_awaddr(local_awaddr),
 .csr_awprot(local_awprot),
 .csr_awvalid(local_awvalid),
 .csr_awready(local_awready),
 .csr_wdata(local_wdata),
 .csr_wstrb(local_wstrb),
 .csr_wvalid(local_wvalid),
 .csr_wready(local_wready),
 .csr_bresp(local_bresp),
 .csr_bvalid(local_bvalid),
 .csr_bready(local_bready),
 .csr_araddr(local_araddr),
 .csr_arprot(local_arprot),
 .csr_arvalid(local_arvalid),
 .csr_arready(local_arready),
 .csr_rdata(local_rdata),
 .csr_rresp(local_rresp),
 .csr_rvalid(local_rvalid),
 .csr_rready(local_rready),
 .phy_raw({tx_underflow,rx_overflow,bad_fcs,rx_status,rx_aligned,core_rx_reset,core_tx_reset,rx_resetn,tx_resetn,reset_done[0]}),
 .axis_clock_locked(axis_locked_sync),.phy_por_done(phy_por_done),
 .native_error_events({
  ((m_gt_bvalid && m_gt_bready && m_gt_bresp!=0) || (m_gt_rvalid && m_gt_rready && m_gt_rresp!=0)),
  ((m_mac_bvalid && m_mac_bready && m_mac_bresp!=0) || (m_mac_rvalid && m_mac_rready && m_mac_rresp!=0))}),
 .present_raw(PRESENT),.los_raw(LOS),.session_ready(session_ready),.session_fault(session_fault),.tx_pending(tx_pending),
 .mac_quarantined(mac_quarantined),.gt_quarantined(gt_quarantined),.mac_native_pending(mac_native_pending),.gt_native_pending(gt_native_pending),
 .started(started),.gt_reset(gt_reset),.link_fault(link_fault),.app_ready(app_ready),.app_fault(app_fault));
 // Local link loss enters the existing C27 Core-loss watcher, not a MAC reset.
 // This stops new C27 admissions while preserving an already offered AXIS word.
 ualink_optical_session #(.SLOT_COUNT(16)) session(
 .isolation_reset(!rst_n),.app_clk(clk),.mac_tx_clk(tx_clk),.mac_rx_clk(rx_clk),.start(started),
 .native_tx_resetn(tx_resetn),.native_rx_resetn(rx_resetn),.native_core_tx_reset(core_tx_reset || link_fault),.native_core_rx_reset(core_rx_reset || link_fault),
 .session_ready(session_ready),.fault(session_fault),
 .app_tx_valid(app_tx_valid),.app_tx_last(app_tx_last),.app_tx_ready(app_tx_ready),.app_tx_data(app_tx_data),.app_tx_keep(app_tx_keep),
 .app_rx_valid(app_rx_valid),.app_rx_last(app_rx_last),.app_rx_ready(app_rx_ready),.app_rx_data(app_rx_data),.app_rx_keep(app_rx_keep),
 .mac_tx_valid(native_tx_valid),.mac_tx_last(native_tx_last),.mac_tx_ready(native_tx_ready),.mac_tx_data(native_tx_data),.mac_tx_keep_user(native_tx_user),
 .mac_rx_valid(native_rx_valid),.mac_rx_last(native_rx_last),.mac_rx_data(native_rx_data),.mac_rx_keep_user(native_rx_user),
 .tx_boundary_pending(tx_pending),.tx_tail_handshakes(tx_tail_native),.rx_tail_handshakes(rx_tail_app),
 .tx_published(tx_published),.tx_dropped(tx_dropped),.tx_bad(tx_bad),.tx_to_boundary(tx_to_boundary),
 .rx_published(rx_published),.rx_dropped(rx_dropped),.rx_bad(rx_bad),.rx_no_slot(rx_no_slot),.rx_resync(rx_resync),.rx_to_boundary(rx_to_boundary));
 ualink_mrmac_phy phy(
 .port_tx_data(native_tx_data),.port_tx_user(native_tx_user),.port_tx_valid(native_tx_valid),.port_tx_last(native_tx_last),.port_tx_ready(native_tx_ready),
 .port_rx_data(native_rx_data),.port_rx_user(native_rx_user),.port_rx_valid(native_rx_valid),.port_rx_last(native_rx_last),
 .port_axis_locked(axis_locked),.port_tx_clk(tx_clk),.port_rx_clk(rx_clk),.port_tx_resetn(tx_resetn),.port_rx_resetn(rx_resetn),
 .port_core_tx_reset(core_tx_reset),.port_core_rx_reset(core_rx_reset),
 .port_bad_fcs(bad_fcs),.port_rx_aligned(rx_aligned),.port_rx_status(rx_status),.port_rx_overflow(rx_overflow),.port_tx_underflow(tx_underflow),
 .s_axi_aclk(clk),.s_axi_aresetn(native_resetn),.pl_clk(clk),.pl_resetn(native_resetn),
 .s_axi_awaddr({16'b0,m_mac_awaddr}),
 .s_axi_awvalid(m_mac_awvalid),
 .s_axi_awready(m_mac_awready),
 .s_axi_wdata(m_mac_wdata),
 .s_axi_wvalid(m_mac_wvalid),
 .s_axi_wready(m_mac_wready),
 .s_axi_bresp(m_mac_bresp),
 .s_axi_bvalid(m_mac_bvalid),
 .s_axi_bready(m_mac_bready),
 .s_axi_araddr({16'b0,m_mac_araddr}),
 .s_axi_arvalid(m_mac_arvalid),
 .s_axi_arready(m_mac_arready),
 .s_axi_rdata(m_mac_rdata),
 .s_axi_rresp(m_mac_rresp),
 .s_axi_rvalid(m_mac_rvalid),
 .s_axi_rready(m_mac_rready),
 .QUAD0_s_axi_lite_awaddr(m_gt_awaddr),
 .QUAD0_s_axi_lite_awvalid(m_gt_awvalid),
 .QUAD0_s_axi_lite_awready(m_gt_awready),
 .QUAD0_s_axi_lite_wdata(m_gt_wdata),
 .QUAD0_s_axi_lite_wvalid(m_gt_wvalid),
 .QUAD0_s_axi_lite_wready(m_gt_wready),
 .QUAD0_s_axi_lite_bresp(m_gt_bresp),
 .QUAD0_s_axi_lite_bvalid(m_gt_bvalid),
 .QUAD0_s_axi_lite_bready(m_gt_bready),
 .QUAD0_s_axi_lite_araddr(m_gt_araddr),
 .QUAD0_s_axi_lite_arvalid(m_gt_arvalid),
 .QUAD0_s_axi_lite_arready(m_gt_arready),
 .QUAD0_s_axi_lite_rdata(m_gt_rdata),
 .QUAD0_s_axi_lite_rresp(m_gt_rresp),
 .QUAD0_s_axi_lite_rvalid(m_gt_rvalid),
 .QUAD0_s_axi_lite_rready(m_gt_rready),
 .QUAD0_s_axi_lite_resetn(gt_resetn),
 .gt_line_rate(8'd0),.gt_reset_all_in({4{gt_reset || !clock_por_done}}),.gt_loopback(3'b000),
 .gt_txprecursor(6'd0),.gt_txpostcursor(6'd0),.gt_txmaincursor(7'd77),.gt_rxcdrhold(1'b0),
 .gt_reset_tx_datapath_in(4'd0),.gt_reset_rx_datapath_in(4'd0),.gpo_0(),.stat_mst_reset_done(reset_done),
 .gt_ref_clk_p(fiber100_refclk_p),.gt_ref_clk_n(fiber100_refclk_n),
 .gt_rxp_in(fiber100_rxp),.gt_rxn_in(fiber100_rxn),.gt_txp_out(fiber100_txp),.gt_txn_out(fiber100_txn),
 .c0_top_ctl_muxes(3'd0),.c0_number_of_segments(3'd5),.c0_ten_gb_mode(1'b0),.c0_trig_in(1'b0),.c0_top_ctl_data_rate(3'd4),
 .c1_number_of_segments(3'd2),.c1_ten_gb_mode(1'b0),.c1_trig_in(1'b0),.c1_top_ctl_data_rate(3'd1),
 .c2_number_of_segments(3'd2),.c2_ten_gb_mode(1'b0),.c2_trig_in(1'b0),.c2_top_ctl_data_rate(3'd1),
 .c3_number_of_segments(3'd2),.c3_ten_gb_mode(1'b0),.c3_trig_in(1'b0),.c3_top_ctl_data_rate(3'd1),.c3_crc_fifo_reset(1'b0));
 // app_ready is FRAME admission qualification, not a substitute for AXIS ready.
 // Existing offers retain normal ready/valid semantics during fault; the caller
 // preserves its transaction refs and stops new frame admissions on app_fault.
endmodule
