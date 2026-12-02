// Registered nominal 100MHz MAC/GT management boundary; not native IP/board STA.
module axil_fullword_probe(
 input wire clk,
 output wire mac_quarantined,
 output wire mac_native_pending,
 input wire [16-1:0] mac_s_awaddr,
 input wire [2:0] mac_s_awprot,
 input wire mac_s_awvalid,
 output wire mac_s_awready,
 input wire [31:0] mac_s_wdata,
 input wire [3:0] mac_s_wstrb,
 input wire mac_s_wvalid,
 output wire mac_s_wready,
 output wire [1:0] mac_s_bresp,
 output wire mac_s_bvalid,
 input wire mac_s_bready,
 input wire [16-1:0] mac_s_araddr,
 input wire [2:0] mac_s_arprot,
 input wire mac_s_arvalid,
 output wire mac_s_arready,
 output wire [31:0] mac_s_rdata,
 output wire [1:0] mac_s_rresp,
 output wire mac_s_rvalid,
 input wire mac_s_rready,
 output wire [16-1:0] mac_m_awaddr,
 output wire mac_m_awvalid,
 input wire mac_m_awready,
 output wire [31:0] mac_m_wdata,
 output wire mac_m_wvalid,
 input wire mac_m_wready,
 input wire [1:0] mac_m_bresp,
 input wire mac_m_bvalid,
 output wire mac_m_bready,
 output wire [16-1:0] mac_m_araddr,
 output wire mac_m_arvalid,
 input wire mac_m_arready,
 input wire [31:0] mac_m_rdata,
 input wire [1:0] mac_m_rresp,
 input wire mac_m_rvalid,
 output wire mac_m_rready,
 output wire gt_quarantined,
 output wire gt_native_pending,
 input wire [18-1:0] gt_s_awaddr,
 input wire [2:0] gt_s_awprot,
 input wire gt_s_awvalid,
 output wire gt_s_awready,
 input wire [31:0] gt_s_wdata,
 input wire [3:0] gt_s_wstrb,
 input wire gt_s_wvalid,
 output wire gt_s_wready,
 output wire [1:0] gt_s_bresp,
 output wire gt_s_bvalid,
 input wire gt_s_bready,
 input wire [18-1:0] gt_s_araddr,
 input wire [2:0] gt_s_arprot,
 input wire gt_s_arvalid,
 output wire gt_s_arready,
 output wire [31:0] gt_s_rdata,
 output wire [1:0] gt_s_rresp,
 output wire gt_s_rvalid,
 input wire gt_s_rready,
 output wire [18-1:0] gt_m_awaddr,
 output wire gt_m_awvalid,
 input wire gt_m_awready,
 output wire [31:0] gt_m_wdata,
 output wire gt_m_wvalid,
 input wire gt_m_wready,
 input wire [1:0] gt_m_bresp,
 input wire gt_m_bvalid,
 output wire gt_m_bready,
 output wire [18-1:0] gt_m_araddr,
 output wire gt_m_arvalid,
 input wire gt_m_arready,
 input wire [31:0] gt_m_rdata,
 input wire [1:0] gt_m_rresp,
 input wire gt_m_rvalid,
 output wire gt_m_rready
);
 wire clock;BUFG buf_clk(.I(clk),.O(clock));
 reg mac_quarantined_q;
 wire mac_quarantined_d;
 always @(posedge clock)mac_quarantined_q<=mac_quarantined_d;
 assign mac_quarantined=mac_quarantined_q;
 reg mac_native_pending_q;
 wire mac_native_pending_d;
 always @(posedge clock)mac_native_pending_q<=mac_native_pending_d;
 assign mac_native_pending=mac_native_pending_q;
 reg [16-1:0] mac_s_awaddr_q;
 always @(posedge clock)mac_s_awaddr_q<=mac_s_awaddr;
 reg [2:0] mac_s_awprot_q;
 always @(posedge clock)mac_s_awprot_q<=mac_s_awprot;
 reg mac_s_awvalid_q;
 always @(posedge clock)mac_s_awvalid_q<=mac_s_awvalid;
 reg mac_s_awready_q;
 wire mac_s_awready_d;
 always @(posedge clock)mac_s_awready_q<=mac_s_awready_d;
 assign mac_s_awready=mac_s_awready_q;
 reg [31:0] mac_s_wdata_q;
 always @(posedge clock)mac_s_wdata_q<=mac_s_wdata;
 reg [3:0] mac_s_wstrb_q;
 always @(posedge clock)mac_s_wstrb_q<=mac_s_wstrb;
 reg mac_s_wvalid_q;
 always @(posedge clock)mac_s_wvalid_q<=mac_s_wvalid;
 reg mac_s_wready_q;
 wire mac_s_wready_d;
 always @(posedge clock)mac_s_wready_q<=mac_s_wready_d;
 assign mac_s_wready=mac_s_wready_q;
 reg [1:0] mac_s_bresp_q;
 wire [1:0] mac_s_bresp_d;
 always @(posedge clock)mac_s_bresp_q<=mac_s_bresp_d;
 assign mac_s_bresp=mac_s_bresp_q;
 reg mac_s_bvalid_q;
 wire mac_s_bvalid_d;
 always @(posedge clock)mac_s_bvalid_q<=mac_s_bvalid_d;
 assign mac_s_bvalid=mac_s_bvalid_q;
 reg mac_s_bready_q;
 always @(posedge clock)mac_s_bready_q<=mac_s_bready;
 reg [16-1:0] mac_s_araddr_q;
 always @(posedge clock)mac_s_araddr_q<=mac_s_araddr;
 reg [2:0] mac_s_arprot_q;
 always @(posedge clock)mac_s_arprot_q<=mac_s_arprot;
 reg mac_s_arvalid_q;
 always @(posedge clock)mac_s_arvalid_q<=mac_s_arvalid;
 reg mac_s_arready_q;
 wire mac_s_arready_d;
 always @(posedge clock)mac_s_arready_q<=mac_s_arready_d;
 assign mac_s_arready=mac_s_arready_q;
 reg [31:0] mac_s_rdata_q;
 wire [31:0] mac_s_rdata_d;
 always @(posedge clock)mac_s_rdata_q<=mac_s_rdata_d;
 assign mac_s_rdata=mac_s_rdata_q;
 reg [1:0] mac_s_rresp_q;
 wire [1:0] mac_s_rresp_d;
 always @(posedge clock)mac_s_rresp_q<=mac_s_rresp_d;
 assign mac_s_rresp=mac_s_rresp_q;
 reg mac_s_rvalid_q;
 wire mac_s_rvalid_d;
 always @(posedge clock)mac_s_rvalid_q<=mac_s_rvalid_d;
 assign mac_s_rvalid=mac_s_rvalid_q;
 reg mac_s_rready_q;
 always @(posedge clock)mac_s_rready_q<=mac_s_rready;
 reg [16-1:0] mac_m_awaddr_q;
 wire [16-1:0] mac_m_awaddr_d;
 always @(posedge clock)mac_m_awaddr_q<=mac_m_awaddr_d;
 assign mac_m_awaddr=mac_m_awaddr_q;
 reg mac_m_awvalid_q;
 wire mac_m_awvalid_d;
 always @(posedge clock)mac_m_awvalid_q<=mac_m_awvalid_d;
 assign mac_m_awvalid=mac_m_awvalid_q;
 reg mac_m_awready_q;
 always @(posedge clock)mac_m_awready_q<=mac_m_awready;
 reg [31:0] mac_m_wdata_q;
 wire [31:0] mac_m_wdata_d;
 always @(posedge clock)mac_m_wdata_q<=mac_m_wdata_d;
 assign mac_m_wdata=mac_m_wdata_q;
 reg mac_m_wvalid_q;
 wire mac_m_wvalid_d;
 always @(posedge clock)mac_m_wvalid_q<=mac_m_wvalid_d;
 assign mac_m_wvalid=mac_m_wvalid_q;
 reg mac_m_wready_q;
 always @(posedge clock)mac_m_wready_q<=mac_m_wready;
 reg [1:0] mac_m_bresp_q;
 always @(posedge clock)mac_m_bresp_q<=mac_m_bresp;
 reg mac_m_bvalid_q;
 always @(posedge clock)mac_m_bvalid_q<=mac_m_bvalid;
 reg mac_m_bready_q;
 wire mac_m_bready_d;
 always @(posedge clock)mac_m_bready_q<=mac_m_bready_d;
 assign mac_m_bready=mac_m_bready_q;
 reg [16-1:0] mac_m_araddr_q;
 wire [16-1:0] mac_m_araddr_d;
 always @(posedge clock)mac_m_araddr_q<=mac_m_araddr_d;
 assign mac_m_araddr=mac_m_araddr_q;
 reg mac_m_arvalid_q;
 wire mac_m_arvalid_d;
 always @(posedge clock)mac_m_arvalid_q<=mac_m_arvalid_d;
 assign mac_m_arvalid=mac_m_arvalid_q;
 reg mac_m_arready_q;
 always @(posedge clock)mac_m_arready_q<=mac_m_arready;
 reg [31:0] mac_m_rdata_q;
 always @(posedge clock)mac_m_rdata_q<=mac_m_rdata;
 reg [1:0] mac_m_rresp_q;
 always @(posedge clock)mac_m_rresp_q<=mac_m_rresp;
 reg mac_m_rvalid_q;
 always @(posedge clock)mac_m_rvalid_q<=mac_m_rvalid;
 reg mac_m_rready_q;
 wire mac_m_rready_d;
 always @(posedge clock)mac_m_rready_q<=mac_m_rready_d;
 assign mac_m_rready=mac_m_rready_q;
 ualink_axil_fullword #(.ADDR_WIDTH(16)) mac(
 .clk(clock),
 .quarantined(mac_quarantined_d),
 .native_pending(mac_native_pending_d),
 .s_awaddr(mac_s_awaddr_q),
 .s_awprot(mac_s_awprot_q),
 .s_awvalid(mac_s_awvalid_q),
 .s_awready(mac_s_awready_d),
 .s_wdata(mac_s_wdata_q),
 .s_wstrb(mac_s_wstrb_q),
 .s_wvalid(mac_s_wvalid_q),
 .s_wready(mac_s_wready_d),
 .s_bresp(mac_s_bresp_d),
 .s_bvalid(mac_s_bvalid_d),
 .s_bready(mac_s_bready_q),
 .s_araddr(mac_s_araddr_q),
 .s_arprot(mac_s_arprot_q),
 .s_arvalid(mac_s_arvalid_q),
 .s_arready(mac_s_arready_d),
 .s_rdata(mac_s_rdata_d),
 .s_rresp(mac_s_rresp_d),
 .s_rvalid(mac_s_rvalid_d),
 .s_rready(mac_s_rready_q),
 .m_awaddr(mac_m_awaddr_d),
 .m_awvalid(mac_m_awvalid_d),
 .m_awready(mac_m_awready_q),
 .m_wdata(mac_m_wdata_d),
 .m_wvalid(mac_m_wvalid_d),
 .m_wready(mac_m_wready_q),
 .m_bresp(mac_m_bresp_q),
 .m_bvalid(mac_m_bvalid_q),
 .m_bready(mac_m_bready_d),
 .m_araddr(mac_m_araddr_d),
 .m_arvalid(mac_m_arvalid_d),
 .m_arready(mac_m_arready_q),
 .m_rdata(mac_m_rdata_q),
 .m_rresp(mac_m_rresp_q),
 .m_rvalid(mac_m_rvalid_q),
 .m_rready(mac_m_rready_d)
 );
 reg gt_quarantined_q;
 wire gt_quarantined_d;
 always @(posedge clock)gt_quarantined_q<=gt_quarantined_d;
 assign gt_quarantined=gt_quarantined_q;
 reg gt_native_pending_q;
 wire gt_native_pending_d;
 always @(posedge clock)gt_native_pending_q<=gt_native_pending_d;
 assign gt_native_pending=gt_native_pending_q;
 reg [18-1:0] gt_s_awaddr_q;
 always @(posedge clock)gt_s_awaddr_q<=gt_s_awaddr;
 reg [2:0] gt_s_awprot_q;
 always @(posedge clock)gt_s_awprot_q<=gt_s_awprot;
 reg gt_s_awvalid_q;
 always @(posedge clock)gt_s_awvalid_q<=gt_s_awvalid;
 reg gt_s_awready_q;
 wire gt_s_awready_d;
 always @(posedge clock)gt_s_awready_q<=gt_s_awready_d;
 assign gt_s_awready=gt_s_awready_q;
 reg [31:0] gt_s_wdata_q;
 always @(posedge clock)gt_s_wdata_q<=gt_s_wdata;
 reg [3:0] gt_s_wstrb_q;
 always @(posedge clock)gt_s_wstrb_q<=gt_s_wstrb;
 reg gt_s_wvalid_q;
 always @(posedge clock)gt_s_wvalid_q<=gt_s_wvalid;
 reg gt_s_wready_q;
 wire gt_s_wready_d;
 always @(posedge clock)gt_s_wready_q<=gt_s_wready_d;
 assign gt_s_wready=gt_s_wready_q;
 reg [1:0] gt_s_bresp_q;
 wire [1:0] gt_s_bresp_d;
 always @(posedge clock)gt_s_bresp_q<=gt_s_bresp_d;
 assign gt_s_bresp=gt_s_bresp_q;
 reg gt_s_bvalid_q;
 wire gt_s_bvalid_d;
 always @(posedge clock)gt_s_bvalid_q<=gt_s_bvalid_d;
 assign gt_s_bvalid=gt_s_bvalid_q;
 reg gt_s_bready_q;
 always @(posedge clock)gt_s_bready_q<=gt_s_bready;
 reg [18-1:0] gt_s_araddr_q;
 always @(posedge clock)gt_s_araddr_q<=gt_s_araddr;
 reg [2:0] gt_s_arprot_q;
 always @(posedge clock)gt_s_arprot_q<=gt_s_arprot;
 reg gt_s_arvalid_q;
 always @(posedge clock)gt_s_arvalid_q<=gt_s_arvalid;
 reg gt_s_arready_q;
 wire gt_s_arready_d;
 always @(posedge clock)gt_s_arready_q<=gt_s_arready_d;
 assign gt_s_arready=gt_s_arready_q;
 reg [31:0] gt_s_rdata_q;
 wire [31:0] gt_s_rdata_d;
 always @(posedge clock)gt_s_rdata_q<=gt_s_rdata_d;
 assign gt_s_rdata=gt_s_rdata_q;
 reg [1:0] gt_s_rresp_q;
 wire [1:0] gt_s_rresp_d;
 always @(posedge clock)gt_s_rresp_q<=gt_s_rresp_d;
 assign gt_s_rresp=gt_s_rresp_q;
 reg gt_s_rvalid_q;
 wire gt_s_rvalid_d;
 always @(posedge clock)gt_s_rvalid_q<=gt_s_rvalid_d;
 assign gt_s_rvalid=gt_s_rvalid_q;
 reg gt_s_rready_q;
 always @(posedge clock)gt_s_rready_q<=gt_s_rready;
 reg [18-1:0] gt_m_awaddr_q;
 wire [18-1:0] gt_m_awaddr_d;
 always @(posedge clock)gt_m_awaddr_q<=gt_m_awaddr_d;
 assign gt_m_awaddr=gt_m_awaddr_q;
 reg gt_m_awvalid_q;
 wire gt_m_awvalid_d;
 always @(posedge clock)gt_m_awvalid_q<=gt_m_awvalid_d;
 assign gt_m_awvalid=gt_m_awvalid_q;
 reg gt_m_awready_q;
 always @(posedge clock)gt_m_awready_q<=gt_m_awready;
 reg [31:0] gt_m_wdata_q;
 wire [31:0] gt_m_wdata_d;
 always @(posedge clock)gt_m_wdata_q<=gt_m_wdata_d;
 assign gt_m_wdata=gt_m_wdata_q;
 reg gt_m_wvalid_q;
 wire gt_m_wvalid_d;
 always @(posedge clock)gt_m_wvalid_q<=gt_m_wvalid_d;
 assign gt_m_wvalid=gt_m_wvalid_q;
 reg gt_m_wready_q;
 always @(posedge clock)gt_m_wready_q<=gt_m_wready;
 reg [1:0] gt_m_bresp_q;
 always @(posedge clock)gt_m_bresp_q<=gt_m_bresp;
 reg gt_m_bvalid_q;
 always @(posedge clock)gt_m_bvalid_q<=gt_m_bvalid;
 reg gt_m_bready_q;
 wire gt_m_bready_d;
 always @(posedge clock)gt_m_bready_q<=gt_m_bready_d;
 assign gt_m_bready=gt_m_bready_q;
 reg [18-1:0] gt_m_araddr_q;
 wire [18-1:0] gt_m_araddr_d;
 always @(posedge clock)gt_m_araddr_q<=gt_m_araddr_d;
 assign gt_m_araddr=gt_m_araddr_q;
 reg gt_m_arvalid_q;
 wire gt_m_arvalid_d;
 always @(posedge clock)gt_m_arvalid_q<=gt_m_arvalid_d;
 assign gt_m_arvalid=gt_m_arvalid_q;
 reg gt_m_arready_q;
 always @(posedge clock)gt_m_arready_q<=gt_m_arready;
 reg [31:0] gt_m_rdata_q;
 always @(posedge clock)gt_m_rdata_q<=gt_m_rdata;
 reg [1:0] gt_m_rresp_q;
 always @(posedge clock)gt_m_rresp_q<=gt_m_rresp;
 reg gt_m_rvalid_q;
 always @(posedge clock)gt_m_rvalid_q<=gt_m_rvalid;
 reg gt_m_rready_q;
 wire gt_m_rready_d;
 always @(posedge clock)gt_m_rready_q<=gt_m_rready_d;
 assign gt_m_rready=gt_m_rready_q;
 ualink_axil_fullword #(.ADDR_WIDTH(18)) gt(
 .clk(clock),
 .quarantined(gt_quarantined_d),
 .native_pending(gt_native_pending_d),
 .s_awaddr(gt_s_awaddr_q),
 .s_awprot(gt_s_awprot_q),
 .s_awvalid(gt_s_awvalid_q),
 .s_awready(gt_s_awready_d),
 .s_wdata(gt_s_wdata_q),
 .s_wstrb(gt_s_wstrb_q),
 .s_wvalid(gt_s_wvalid_q),
 .s_wready(gt_s_wready_d),
 .s_bresp(gt_s_bresp_d),
 .s_bvalid(gt_s_bvalid_d),
 .s_bready(gt_s_bready_q),
 .s_araddr(gt_s_araddr_q),
 .s_arprot(gt_s_arprot_q),
 .s_arvalid(gt_s_arvalid_q),
 .s_arready(gt_s_arready_d),
 .s_rdata(gt_s_rdata_d),
 .s_rresp(gt_s_rresp_d),
 .s_rvalid(gt_s_rvalid_d),
 .s_rready(gt_s_rready_q),
 .m_awaddr(gt_m_awaddr_d),
 .m_awvalid(gt_m_awvalid_d),
 .m_awready(gt_m_awready_q),
 .m_wdata(gt_m_wdata_d),
 .m_wvalid(gt_m_wvalid_d),
 .m_wready(gt_m_wready_q),
 .m_bresp(gt_m_bresp_q),
 .m_bvalid(gt_m_bvalid_q),
 .m_bready(gt_m_bready_d),
 .m_araddr(gt_m_araddr_d),
 .m_arvalid(gt_m_arvalid_d),
 .m_arready(gt_m_arready_q),
 .m_rdata(gt_m_rdata_q),
 .m_rresp(gt_m_rresp_q),
 .m_rvalid(gt_m_rvalid_q),
 .m_rready(gt_m_rready_d)
 );
endmodule
