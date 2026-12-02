// Registered boundary timing fixture only, not a protocol-compatible system wrapper.
module ualink_optical_ddr_rx_probe(
 input wire clk,rst,lease_valid,input wire [63:0] lease_base,lease_bytes,
 input wire capture_valid,output wire capture_ready,
 input wire [63:0] capture_offset,input wire [10:0] capture_bytes,input wire [7:0] capture_tag,
 input wire app_qualified,app_fault,
 input wire app_valid,output wire app_ready,
 input wire [383:0] app_data,input wire [47:0] app_keep,input wire app_last,
 output wire result_valid,input wire result_ready,output wire [3:0] result_error,output wire result_unknown,
 output wire [7:0] result_tag,output wire [10:0] result_bytes,
 output wire busy,ddr_owned,output wire fault,
 output wire [31:0] w_accepted_bytes,output wire [15:0] bursts_retired,output wire aw_pending,
 output wire [3:0] awid,output wire [63:0] awaddr,output wire [7:0] awlen,
 output wire [2:0] awsize,output wire [1:0] awburst,output wire awlock,output wire [3:0] awcache,output wire [2:0] awprot,
 output wire awvalid,input wire awready,
 output wire [511:0] wdata,output wire [63:0] wstrb,output wire wlast,wvalid,input wire wready,
 input wire [3:0] bid,input wire [1:0] bresp,input wire bvalid,output wire bready,
 output wire [3:0] arid,output wire [63:0] araddr,output wire [7:0] arlen,
 output wire [2:0] arsize,output wire [1:0] arburst,output wire arlock,output wire [3:0] arcache,output wire [2:0] arprot,
 output wire arvalid,input wire arready,
 input wire [3:0] rid,input wire [511:0] rdata,input wire [1:0] rresp,input wire rlast,rvalid,output wire rready
);
 wire bclk;BUFG clock_buffer(.I(clk),.O(bclk));
 reg  rst_q;
 always @(posedge bclk) rst_q<=rst;
 reg  lease_valid_q;
 always @(posedge bclk) lease_valid_q<=lease_valid;
 reg [63:0] lease_base_q;
 always @(posedge bclk) lease_base_q<=lease_base;
 reg [63:0] lease_bytes_q;
 always @(posedge bclk) lease_bytes_q<=lease_bytes;
 reg  capture_valid_q;
 always @(posedge bclk) capture_valid_q<=capture_valid;
 reg  capture_ready_q;
 wire  capture_ready_d;
 always @(posedge bclk) capture_ready_q<=capture_ready_d;
 assign capture_ready=capture_ready_q;
 reg [63:0] capture_offset_q;
 always @(posedge bclk) capture_offset_q<=capture_offset;
 reg [10:0] capture_bytes_q;
 always @(posedge bclk) capture_bytes_q<=capture_bytes;
 reg [7:0] capture_tag_q;
 always @(posedge bclk) capture_tag_q<=capture_tag;
 reg  app_qualified_q;
 always @(posedge bclk) app_qualified_q<=app_qualified;
 reg  app_fault_q;
 always @(posedge bclk) app_fault_q<=app_fault;
 reg  app_valid_q;
 always @(posedge bclk) app_valid_q<=app_valid;
 reg  app_ready_q;
 wire  app_ready_d;
 always @(posedge bclk) app_ready_q<=app_ready_d;
 assign app_ready=app_ready_q;
 reg [383:0] app_data_q;
 always @(posedge bclk) app_data_q<=app_data;
 reg [47:0] app_keep_q;
 always @(posedge bclk) app_keep_q<=app_keep;
 reg  app_last_q;
 always @(posedge bclk) app_last_q<=app_last;
 reg  result_valid_q;
 wire  result_valid_d;
 always @(posedge bclk) result_valid_q<=result_valid_d;
 assign result_valid=result_valid_q;
 reg  result_ready_q;
 always @(posedge bclk) result_ready_q<=result_ready;
 reg [3:0] result_error_q;
 wire [3:0] result_error_d;
 always @(posedge bclk) result_error_q<=result_error_d;
 assign result_error=result_error_q;
 reg  result_unknown_q;
 wire  result_unknown_d;
 always @(posedge bclk) result_unknown_q<=result_unknown_d;
 assign result_unknown=result_unknown_q;
 reg [7:0] result_tag_q;
 wire [7:0] result_tag_d;
 always @(posedge bclk) result_tag_q<=result_tag_d;
 assign result_tag=result_tag_q;
 reg [10:0] result_bytes_q;
 wire [10:0] result_bytes_d;
 always @(posedge bclk) result_bytes_q<=result_bytes_d;
 assign result_bytes=result_bytes_q;
 reg  busy_q;
 wire  busy_d;
 always @(posedge bclk) busy_q<=busy_d;
 assign busy=busy_q;
 reg  ddr_owned_q;
 wire  ddr_owned_d;
 always @(posedge bclk) ddr_owned_q<=ddr_owned_d;
 assign ddr_owned=ddr_owned_q;
 reg  fault_q;
 wire  fault_d;
 always @(posedge bclk) fault_q<=fault_d;
 assign fault=fault_q;
 reg [31:0] w_accepted_bytes_q;
 wire [31:0] w_accepted_bytes_d;
 always @(posedge bclk) w_accepted_bytes_q<=w_accepted_bytes_d;
 assign w_accepted_bytes=w_accepted_bytes_q;
 reg [15:0] bursts_retired_q;
 wire [15:0] bursts_retired_d;
 always @(posedge bclk) bursts_retired_q<=bursts_retired_d;
 assign bursts_retired=bursts_retired_q;
 reg  aw_pending_q;
 wire  aw_pending_d;
 always @(posedge bclk) aw_pending_q<=aw_pending_d;
 assign aw_pending=aw_pending_q;
 reg [3:0] awid_q;
 wire [3:0] awid_d;
 always @(posedge bclk) awid_q<=awid_d;
 assign awid=awid_q;
 reg [63:0] awaddr_q;
 wire [63:0] awaddr_d;
 always @(posedge bclk) awaddr_q<=awaddr_d;
 assign awaddr=awaddr_q;
 reg [7:0] awlen_q;
 wire [7:0] awlen_d;
 always @(posedge bclk) awlen_q<=awlen_d;
 assign awlen=awlen_q;
 reg [2:0] awsize_q;
 wire [2:0] awsize_d;
 always @(posedge bclk) awsize_q<=awsize_d;
 assign awsize=awsize_q;
 reg [1:0] awburst_q;
 wire [1:0] awburst_d;
 always @(posedge bclk) awburst_q<=awburst_d;
 assign awburst=awburst_q;
 reg  awlock_q;
 wire  awlock_d;
 always @(posedge bclk) awlock_q<=awlock_d;
 assign awlock=awlock_q;
 reg [3:0] awcache_q;
 wire [3:0] awcache_d;
 always @(posedge bclk) awcache_q<=awcache_d;
 assign awcache=awcache_q;
 reg [2:0] awprot_q;
 wire [2:0] awprot_d;
 always @(posedge bclk) awprot_q<=awprot_d;
 assign awprot=awprot_q;
 reg  awvalid_q;
 wire  awvalid_d;
 always @(posedge bclk) awvalid_q<=awvalid_d;
 assign awvalid=awvalid_q;
 reg  awready_q;
 always @(posedge bclk) awready_q<=awready;
 reg [511:0] wdata_q;
 wire [511:0] wdata_d;
 always @(posedge bclk) wdata_q<=wdata_d;
 assign wdata=wdata_q;
 reg [63:0] wstrb_q;
 wire [63:0] wstrb_d;
 always @(posedge bclk) wstrb_q<=wstrb_d;
 assign wstrb=wstrb_q;
 reg  wlast_q;
 wire  wlast_d;
 always @(posedge bclk) wlast_q<=wlast_d;
 assign wlast=wlast_q;
 reg  wvalid_q;
 wire  wvalid_d;
 always @(posedge bclk) wvalid_q<=wvalid_d;
 assign wvalid=wvalid_q;
 reg  wready_q;
 always @(posedge bclk) wready_q<=wready;
 reg [3:0] bid_q;
 always @(posedge bclk) bid_q<=bid;
 reg [1:0] bresp_q;
 always @(posedge bclk) bresp_q<=bresp;
 reg  bvalid_q;
 always @(posedge bclk) bvalid_q<=bvalid;
 reg  bready_q;
 wire  bready_d;
 always @(posedge bclk) bready_q<=bready_d;
 assign bready=bready_q;
 reg [3:0] arid_q;
 wire [3:0] arid_d;
 always @(posedge bclk) arid_q<=arid_d;
 assign arid=arid_q;
 reg [63:0] araddr_q;
 wire [63:0] araddr_d;
 always @(posedge bclk) araddr_q<=araddr_d;
 assign araddr=araddr_q;
 reg [7:0] arlen_q;
 wire [7:0] arlen_d;
 always @(posedge bclk) arlen_q<=arlen_d;
 assign arlen=arlen_q;
 reg [2:0] arsize_q;
 wire [2:0] arsize_d;
 always @(posedge bclk) arsize_q<=arsize_d;
 assign arsize=arsize_q;
 reg [1:0] arburst_q;
 wire [1:0] arburst_d;
 always @(posedge bclk) arburst_q<=arburst_d;
 assign arburst=arburst_q;
 reg  arlock_q;
 wire  arlock_d;
 always @(posedge bclk) arlock_q<=arlock_d;
 assign arlock=arlock_q;
 reg [3:0] arcache_q;
 wire [3:0] arcache_d;
 always @(posedge bclk) arcache_q<=arcache_d;
 assign arcache=arcache_q;
 reg [2:0] arprot_q;
 wire [2:0] arprot_d;
 always @(posedge bclk) arprot_q<=arprot_d;
 assign arprot=arprot_q;
 reg  arvalid_q;
 wire  arvalid_d;
 always @(posedge bclk) arvalid_q<=arvalid_d;
 assign arvalid=arvalid_q;
 reg  arready_q;
 always @(posedge bclk) arready_q<=arready;
 reg [3:0] rid_q;
 always @(posedge bclk) rid_q<=rid;
 reg [511:0] rdata_q;
 always @(posedge bclk) rdata_q<=rdata;
 reg [1:0] rresp_q;
 always @(posedge bclk) rresp_q<=rresp;
 reg  rlast_q;
 always @(posedge bclk) rlast_q<=rlast;
 reg  rvalid_q;
 always @(posedge bclk) rvalid_q<=rvalid;
 reg  rready_q;
 wire  rready_d;
 always @(posedge bclk) rready_q<=rready_d;
 assign rready=rready_q;
 ualink_optical_ddr_rx dut(
 .clk(bclk),
 .rst(rst_q),
 .lease_valid(lease_valid_q),
 .lease_base(lease_base_q),
 .lease_bytes(lease_bytes_q),
 .capture_valid(capture_valid_q),
 .capture_ready(capture_ready_d),
 .capture_offset(capture_offset_q),
 .capture_bytes(capture_bytes_q),
 .capture_tag(capture_tag_q),
 .app_qualified(app_qualified_q),
 .app_fault(app_fault_q),
 .app_valid(app_valid_q),
 .app_ready(app_ready_d),
 .app_data(app_data_q),
 .app_keep(app_keep_q),
 .app_last(app_last_q),
 .result_valid(result_valid_d),
 .result_ready(result_ready_q),
 .result_error(result_error_d),
 .result_unknown(result_unknown_d),
 .result_tag(result_tag_d),
 .result_bytes(result_bytes_d),
 .busy(busy_d),
 .ddr_owned(ddr_owned_d),
 .fault(fault_d),
 .w_accepted_bytes(w_accepted_bytes_d),
 .bursts_retired(bursts_retired_d),
 .aw_pending(aw_pending_d),
 .awid(awid_d),
 .awaddr(awaddr_d),
 .awlen(awlen_d),
 .awsize(awsize_d),
 .awburst(awburst_d),
 .awlock(awlock_d),
 .awcache(awcache_d),
 .awprot(awprot_d),
 .awvalid(awvalid_d),
 .awready(awready_q),
 .wdata(wdata_d),
 .wstrb(wstrb_d),
 .wlast(wlast_d),
 .wvalid(wvalid_d),
 .wready(wready_q),
 .bid(bid_q),
 .bresp(bresp_q),
 .bvalid(bvalid_q),
 .bready(bready_d),
 .arid(arid_d),
 .araddr(araddr_d),
 .arlen(arlen_d),
 .arsize(arsize_d),
 .arburst(arburst_d),
 .arlock(arlock_d),
 .arcache(arcache_d),
 .arprot(arprot_d),
 .arvalid(arvalid_d),
 .arready(arready_q),
 .rid(rid_q),
 .rdata(rdata_q),
 .rresp(rresp_q),
 .rlast(rlast_q),
 .rvalid(rvalid_q),
 .rready(rready_d));
endmodule
