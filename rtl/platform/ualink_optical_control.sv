`timescale 1ns/1ps
// Local optical control/status, independent of job ABI and standard Core.
module ualink_optical_control #(parameter [63:0] BUILD_ID=0)(
 input wire clk,rst_n,
 input wire [11:0] csr_awaddr,
 input wire [2:0] csr_awprot,
 input wire csr_awvalid,
 output wire csr_awready,
 input wire [31:0] csr_wdata,
 input wire [3:0] csr_wstrb,
 input wire csr_wvalid,
 output wire csr_wready,
 output wire [1:0] csr_bresp,
 output wire csr_bvalid,
 input wire csr_bready,
 input wire [11:0] csr_araddr,
 input wire [2:0] csr_arprot,
 input wire csr_arvalid,
 output wire csr_arready,
 output wire [31:0] csr_rdata,
 output wire [1:0] csr_rresp,
 output wire csr_rvalid,
 input wire csr_rready,
 input wire [9:0] phy_raw,
 input wire axis_clock_locked,phy_por_done,
 input wire [1:0] native_error_events,
 input wire [1:0] present_raw,los_raw,
 input wire session_ready,session_fault,tx_pending,
 input wire mac_quarantined,gt_quarantined,mac_native_pending,gt_native_pending,
 output reg started,gt_reset,link_fault,output wire app_ready,app_fault
);
 wire [11:0] a_awaddr;
 wire [2:0] a_awprot;
 wire a_awvalid;
 wire a_awready;
 wire [31:0] a_wdata;
 wire [3:0] a_wstrb;
 wire a_wvalid;
 wire a_wready;
 wire [1:0] a_bresp;
 wire a_bvalid;
 wire a_bready;
 wire [11:0] a_araddr;
 wire [2:0] a_arprot;
 wire a_arvalid;
 wire a_arready;
 wire [31:0] a_rdata;
 wire [1:0] a_rresp;
 wire a_rvalid;
 wire a_rready;
 wire reset;
 xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1)) reset_boundary(
  .src_rst(!rst_n),.dest_clk(clk),.dest_rst(reset));
 axil_register #(.DATA_WIDTH(32),.ADDR_WIDTH(12),.AW_REG_TYPE(2),.W_REG_TYPE(2),.B_REG_TYPE(2),.AR_REG_TYPE(2),.R_REG_TYPE(2)) boundary(
 .clk(clk),.rst(reset),
 .s_axil_awaddr(csr_awaddr),.m_axil_awaddr(a_awaddr),
 .s_axil_awprot(csr_awprot),.m_axil_awprot(a_awprot),
 .s_axil_awvalid(csr_awvalid),.m_axil_awvalid(a_awvalid),
 .s_axil_awready(csr_awready),.m_axil_awready(a_awready),
 .s_axil_wdata(csr_wdata),.m_axil_wdata(a_wdata),
 .s_axil_wstrb(csr_wstrb),.m_axil_wstrb(a_wstrb),
 .s_axil_wvalid(csr_wvalid),.m_axil_wvalid(a_wvalid),
 .s_axil_wready(csr_wready),.m_axil_wready(a_wready),
 .s_axil_bresp(csr_bresp),.m_axil_bresp(a_bresp),
 .s_axil_bvalid(csr_bvalid),.m_axil_bvalid(a_bvalid),
 .s_axil_bready(csr_bready),.m_axil_bready(a_bready),
 .s_axil_araddr(csr_araddr),.m_axil_araddr(a_araddr),
 .s_axil_arprot(csr_arprot),.m_axil_arprot(a_arprot),
 .s_axil_arvalid(csr_arvalid),.m_axil_arvalid(a_arvalid),
 .s_axil_arready(csr_arready),.m_axil_arready(a_arready),
 .s_axil_rdata(csr_rdata),.m_axil_rdata(a_rdata),
 .s_axil_rresp(csr_rresp),.m_axil_rresp(a_rresp),
 .s_axil_rvalid(csr_rvalid),.m_axil_rvalid(a_rvalid),
 .s_axil_rready(csr_rready),.m_axil_rready(a_rready)
 );
 wire [9:0] phy;
 wire [1:0] present,los;
 wire tx_pending_sync;
 // These are independent levels, never a coherent multi-bit counter snapshot.
 xpm_cdc_array_single #(.WIDTH(10),.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) phy_sync(
  .src_clk(clk),.src_in(phy_raw),.dest_clk(clk),.dest_out(phy));
 xpm_cdc_array_single #(.WIDTH(2),.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) present_sync(
  .src_clk(clk),.src_in(present_raw),.dest_clk(clk),.dest_out(present));
 xpm_cdc_array_single #(.WIDTH(2),.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) los_sync(
  .src_clk(clk),.src_in(los_raw),.dest_clk(clk),.dest_out(los));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.SRC_INPUT_REG(0),.INIT_SYNC_FF(1)) pending_sync(
  .src_clk(clk),.src_in(tx_pending),.dest_clk(clk),.dest_out(tx_pending_sync));
 reg [2:0] error_observed;
 reg [1:0] native_error_observed;
 wire native_error=(|native_error_observed) || (|native_error_events);
 reg [8:0] reset_hold,config_hold;
 wire config_ready=config_hold==400;
 wire reset_held=gt_reset && reset_hold==400;
 wire phy_qualified=axis_clock_locked && phy_por_done && (&phy[2:0]) && !(|phy[4:3]) && (&phy[6:5]);
 assign app_fault=session_fault || link_fault || mac_quarantined || gt_quarantined || native_error;
 assign app_ready=started && session_ready && !app_fault;
 wire [31:0] status={7'b0,native_error_observed,phy_por_done,axis_clock_locked,config_ready,reset_held,app_ready,link_fault,started,
   (mac_native_pending || gt_native_pending),gt_quarantined,mac_quarantined,
   error_observed,tx_pending_sync,session_fault,session_ready,phy[6:0]};
 reg bvalid,rvalid;reg [1:0] bresp,rresp;reg [31:0] rdata;
 assign a_awready=!reset && a_wvalid && !bvalid;
 assign a_wready=!reset && a_awvalid && !bvalid;
 assign a_bvalid=bvalid;assign a_bresp=bresp;
 assign a_arready=!reset && !rvalid;
 assign a_rvalid=rvalid;assign a_rdata=rdata;assign a_rresp=rresp;
 always @(posedge clk)begin
  if(reset)begin
   started<=0;gt_reset<=1;link_fault<=0;error_observed<=0;native_error_observed<=0;reset_hold<=0;config_hold<=0;
   bvalid<=0;rvalid<=0;bresp<=0;rresp<=0;rdata<=0;
  end else begin
   if(gt_reset && reset_hold<400)reset_hold<=reset_hold+1'b1;
   // Original native example waits 400 management cycles after GT done.
   // Require real user clocks out of reset as well; alignment needs later MAC config.
   if(gt_reset || !axis_clock_locked || !phy_por_done || !(&phy[2:0]) || (|phy[4:3]))config_hold<=0;
   else if(config_hold<400)config_hold<=config_hold+1'b1;
   if(started && (!phy_qualified || session_fault || mac_quarantined || gt_quarantined || native_error))link_fault<=1;
   error_observed<=error_observed | phy[9:7];
   native_error_observed<=native_error_observed | native_error_events;
   if(a_bvalid && a_bready)bvalid<=0;
   if(a_rvalid && a_rready)rvalid<=0;
   if(a_awvalid && a_awready)begin
    bvalid<=1;bresp<=0;
    if(a_awaddr[1:0]!=0)bresp<=3;
    else case(a_awaddr)
     12'h010:if(a_wstrb!=0)begin
      if(a_wstrb!=4'hf || started || a_wdata>1 || mac_quarantined || gt_quarantined ||
         mac_native_pending || gt_native_pending || session_fault || native_error ||
         (a_wdata==0 && gt_reset && !reset_held))bresp<=2;
      else begin gt_reset<=a_wdata[0];reset_hold<=0;end
     end
     12'h014:if(a_wstrb!=0)begin
      if(a_wstrb!=4'hf || a_wdata!=1 || started || gt_reset || !config_ready || !phy_qualified ||
         session_fault || native_error || mac_quarantined || gt_quarantined || mac_native_pending || gt_native_pending || link_fault)bresp<=2;
      else started<=1;
     end
     12'h000,12'h004,12'h008,12'h00c,12'h018,12'h01c,12'h020,12'h024,12'h028,12'h02c,12'h030,12'h034:bresp<=2;
     default:bresp<=3;
    endcase
   end
   if(a_arvalid && a_arready)begin
    rvalid<=1;rresp<=0;rdata<=0;
    if(a_araddr[1:0]!=0)rresp<=3;
    else case(a_araddr)
     12'h000:rdata<=32'h554f5054;
     12'h004:rdata<=1;
     12'h008:rdata<=15;
     12'h00c:rdata<=status;
     12'h010:rdata<={31'b0,gt_reset};
     12'h014:rdata<={31'b0,started};
     12'h018:rdata<={30'b0,present};
     12'h01c:rdata<={30'b0,los};
     12'h020:rdata<=12; // Driven LPMODE=00/Fiber_RST=11, not pad feedback.
     12'h024:rdata<=0; // Actual generated LR0=25.78125Gb/s, LR1/2 are NA.
     12'h028:rdata<=77; // Actual GT XCI port driver default.
     12'h02c:rdata<=0; // External loopback profile, not an internal test mode.
     12'h030:rdata<=BUILD_ID[31:0];12'h034:rdata<=BUILD_ID[63:32];
     default:rresp<=3;
    endcase
   end
  end
 end
 // No command clears data references, observed errors, START or link_fault.
 // Coordinated global reset is required for a new epoch after quarantine.
 // synthesis translate_off
 initial if(BUILD_ID==0)$fatal(1,"explicit nonzero optical build ID required");
 // synthesis translate_on
endmodule
