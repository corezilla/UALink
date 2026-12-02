// Registered boundary timing fixture only; not a protocol-compatible platform wrapper.
module ualink_optical_ddr_tx_probe(
 input wire clk,rst,lease_valid,
 input wire [63:0] lease_base,lease_bytes,
 input wire frame_valid,output wire frame_ready,
 input wire [63:0] frame_offset,input wire [10:0] frame_bytes,input wire [7:0] frame_tag,
 input wire app_qualified,app_fault,
 output wire app_valid,input wire app_ready,
 output wire [383:0] app_data,output wire [47:0] app_keep,output wire app_last,
 output wire result_valid,input wire result_ready,
 output wire [3:0] result_error,source_error,output wire result_unknown,
 output wire [7:0] result_tag,output wire busy,source_owned,output wire fault,
 output wire [3:0] arid,output wire [63:0] araddr,output wire [7:0] arlen,
 output wire [2:0] arsize,output wire [1:0] arburst,
 output wire arlock,output wire [3:0] arcache,output wire [2:0] arprot,
 output wire arvalid,input wire arready,
 input wire [3:0] rid,input wire [511:0] rdata,input wire [1:0] rresp,
 input wire rlast,rvalid,output wire rready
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
 reg  frame_valid_q;
 always @(posedge bclk) frame_valid_q<=frame_valid;
 reg  frame_ready_q;
 wire  frame_ready_d;
 always @(posedge bclk) frame_ready_q<=frame_ready_d;
 assign frame_ready=frame_ready_q;
 reg [63:0] frame_offset_q;
 always @(posedge bclk) frame_offset_q<=frame_offset;
 reg [10:0] frame_bytes_q;
 always @(posedge bclk) frame_bytes_q<=frame_bytes;
 reg [7:0] frame_tag_q;
 always @(posedge bclk) frame_tag_q<=frame_tag;
 reg  app_qualified_q;
 always @(posedge bclk) app_qualified_q<=app_qualified;
 reg  app_fault_q;
 always @(posedge bclk) app_fault_q<=app_fault;
 reg  app_valid_q;
 wire  app_valid_d;
 always @(posedge bclk) app_valid_q<=app_valid_d;
 assign app_valid=app_valid_q;
 reg  app_ready_q;
 always @(posedge bclk) app_ready_q<=app_ready;
 reg [383:0] app_data_q;
 wire [383:0] app_data_d;
 always @(posedge bclk) app_data_q<=app_data_d;
 assign app_data=app_data_q;
 reg [47:0] app_keep_q;
 wire [47:0] app_keep_d;
 always @(posedge bclk) app_keep_q<=app_keep_d;
 assign app_keep=app_keep_q;
 reg  app_last_q;
 wire  app_last_d;
 always @(posedge bclk) app_last_q<=app_last_d;
 assign app_last=app_last_q;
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
 reg [3:0] source_error_q;
 wire [3:0] source_error_d;
 always @(posedge bclk) source_error_q<=source_error_d;
 assign source_error=source_error_q;
 reg  result_unknown_q;
 wire  result_unknown_d;
 always @(posedge bclk) result_unknown_q<=result_unknown_d;
 assign result_unknown=result_unknown_q;
 reg [7:0] result_tag_q;
 wire [7:0] result_tag_d;
 always @(posedge bclk) result_tag_q<=result_tag_d;
 assign result_tag=result_tag_q;
 reg  busy_q;
 wire  busy_d;
 always @(posedge bclk) busy_q<=busy_d;
 assign busy=busy_q;
 reg  source_owned_q;
 wire  source_owned_d;
 always @(posedge bclk) source_owned_q<=source_owned_d;
 assign source_owned=source_owned_q;
 reg  fault_q;
 wire  fault_d;
 always @(posedge bclk) fault_q<=fault_d;
 assign fault=fault_q;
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
 ualink_optical_ddr_tx dut(
 .clk(bclk),
 .rst(rst_q),
 .lease_valid(lease_valid_q),
 .lease_base(lease_base_q),
 .lease_bytes(lease_bytes_q),
 .frame_valid(frame_valid_q),
 .frame_ready(frame_ready_d),
 .frame_offset(frame_offset_q),
 .frame_bytes(frame_bytes_q),
 .frame_tag(frame_tag_q),
 .app_qualified(app_qualified_q),
 .app_fault(app_fault_q),
 .app_valid(app_valid_d),
 .app_ready(app_ready_q),
 .app_data(app_data_d),
 .app_keep(app_keep_d),
 .app_last(app_last_d),
 .result_valid(result_valid_d),
 .result_ready(result_ready_q),
 .result_error(result_error_d),
 .source_error(source_error_d),
 .result_unknown(result_unknown_d),
 .result_tag(result_tag_d),
 .busy(busy_d),
 .source_owned(source_owned_d),
 .fault(fault_d),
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
