// Registered boundary measurement only, not the complete board.
module ualink_hifm_prefetch_probe(
 input wire clk,rst,lease_valid,
 input wire [63:0] lease_base,lease_bytes,
 input wire req_valid,output wire req_ready,
 input wire [63:0] req_offset,input wire [8:0] req_bytes,input wire [7:0] req_tag,
 output wire prepared_valid,input wire prepared_ready,
 output wire [3:0] prepared_error,output wire [7:0] prepared_tag,
 output wire data_valid,input wire data_ready,
 output wire [511:0] data,output wire [63:0] keep,output wire last,
 output wire done_valid,input wire done_ready,output wire busy,output wire fault,
 output wire [3:0] arid,output wire [63:0] araddr,output wire [7:0] arlen,
 output wire [2:0] arsize,output wire [1:0] arburst,
 output wire arlock,output wire [3:0] arcache,output wire [2:0] arprot,
 output wire arvalid,input wire arready,
 input wire [3:0] rid,input wire [511:0] rdata,input wire [1:0] rresp,
 input wire rlast,rvalid,output wire rready
);
 wire bclk; BUFG clock_buffer(.I(clk),.O(bclk));
 reg  rst_q;
 always @(posedge bclk) rst_q<=rst;
 reg  lease_valid_q;
 always @(posedge bclk) lease_valid_q<=lease_valid;
 reg [63:0] lease_base_q;
 always @(posedge bclk) lease_base_q<=lease_base;
 reg [63:0] lease_bytes_q;
 always @(posedge bclk) lease_bytes_q<=lease_bytes;
 reg  req_valid_q;
 always @(posedge bclk) req_valid_q<=req_valid;
 wire  req_ready_d;
 reg  req_ready_q;
 always @(posedge bclk) req_ready_q<=req_ready_d;
 assign req_ready=req_ready_q;
 reg [63:0] req_offset_q;
 always @(posedge bclk) req_offset_q<=req_offset;
 reg [8:0] req_bytes_q;
 always @(posedge bclk) req_bytes_q<=req_bytes;
 reg [7:0] req_tag_q;
 always @(posedge bclk) req_tag_q<=req_tag;
 wire  prepared_valid_d;
 reg  prepared_valid_q;
 always @(posedge bclk) prepared_valid_q<=prepared_valid_d;
 assign prepared_valid=prepared_valid_q;
 reg  prepared_ready_q;
 always @(posedge bclk) prepared_ready_q<=prepared_ready;
 wire [3:0] prepared_error_d;
 reg [3:0] prepared_error_q;
 always @(posedge bclk) prepared_error_q<=prepared_error_d;
 assign prepared_error=prepared_error_q;
 wire [7:0] prepared_tag_d;
 reg [7:0] prepared_tag_q;
 always @(posedge bclk) prepared_tag_q<=prepared_tag_d;
 assign prepared_tag=prepared_tag_q;
 wire  data_valid_d;
 reg  data_valid_q;
 always @(posedge bclk) data_valid_q<=data_valid_d;
 assign data_valid=data_valid_q;
 reg  data_ready_q;
 always @(posedge bclk) data_ready_q<=data_ready;
 wire [511:0] data_d;
 reg [511:0] data_q;
 always @(posedge bclk) data_q<=data_d;
 assign data=data_q;
 wire [63:0] keep_d;
 reg [63:0] keep_q;
 always @(posedge bclk) keep_q<=keep_d;
 assign keep=keep_q;
 wire  last_d;
 reg  last_q;
 always @(posedge bclk) last_q<=last_d;
 assign last=last_q;
 wire  done_valid_d;
 reg  done_valid_q;
 always @(posedge bclk) done_valid_q<=done_valid_d;
 assign done_valid=done_valid_q;
 reg  done_ready_q;
 always @(posedge bclk) done_ready_q<=done_ready;
 wire  busy_d;
 reg  busy_q;
 always @(posedge bclk) busy_q<=busy_d;
 assign busy=busy_q;
 wire  fault_d;
 reg  fault_q;
 always @(posedge bclk) fault_q<=fault_d;
 assign fault=fault_q;
 wire [3:0] arid_d;
 reg [3:0] arid_q;
 always @(posedge bclk) arid_q<=arid_d;
 assign arid=arid_q;
 wire [63:0] araddr_d;
 reg [63:0] araddr_q;
 always @(posedge bclk) araddr_q<=araddr_d;
 assign araddr=araddr_q;
 wire [7:0] arlen_d;
 reg [7:0] arlen_q;
 always @(posedge bclk) arlen_q<=arlen_d;
 assign arlen=arlen_q;
 wire [2:0] arsize_d;
 reg [2:0] arsize_q;
 always @(posedge bclk) arsize_q<=arsize_d;
 assign arsize=arsize_q;
 wire [1:0] arburst_d;
 reg [1:0] arburst_q;
 always @(posedge bclk) arburst_q<=arburst_d;
 assign arburst=arburst_q;
 wire  arlock_d;
 reg  arlock_q;
 always @(posedge bclk) arlock_q<=arlock_d;
 assign arlock=arlock_q;
 wire [3:0] arcache_d;
 reg [3:0] arcache_q;
 always @(posedge bclk) arcache_q<=arcache_d;
 assign arcache=arcache_q;
 wire [2:0] arprot_d;
 reg [2:0] arprot_q;
 always @(posedge bclk) arprot_q<=arprot_d;
 assign arprot=arprot_q;
 wire  arvalid_d;
 reg  arvalid_q;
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
 wire  rready_d;
 reg  rready_q;
 always @(posedge bclk) rready_q<=rready_d;
 assign rready=rready_q;
 ualink_hifm_prefetch dut(.clk(bclk),.rst(rst_q),.lease_valid(lease_valid_q),.lease_base(lease_base_q),.lease_bytes(lease_bytes_q),.req_valid(req_valid_q),.req_ready(req_ready_d),.req_offset(req_offset_q),.req_bytes(req_bytes_q),.req_tag(req_tag_q),.prepared_valid(prepared_valid_d),.prepared_ready(prepared_ready_q),.prepared_error(prepared_error_d),.prepared_tag(prepared_tag_d),.data_valid(data_valid_d),.data_ready(data_ready_q),.data(data_d),.keep(keep_d),.last(last_d),.done_valid(done_valid_d),.done_ready(done_ready_q),.busy(busy_d),.fault(fault_d),.arid(arid_d),.araddr(araddr_d),.arlen(arlen_d),.arsize(arsize_d),.arburst(arburst_d),.arlock(arlock_d),.arcache(arcache_d),.arprot(arprot_d),.arvalid(arvalid_d),.arready(arready_q),.rid(rid_q),.rdata(rdata_q),.rresp(rresp_q),.rlast(rlast_q),.rvalid(rvalid_q),.rready(rready_d));
endmodule
