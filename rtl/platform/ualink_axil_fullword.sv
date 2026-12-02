`timescale 1ns/1ps
// Native MAC/GT AXI-Lite ports lack WSTRB. Never silently expand a byte write.
module ualink_axil_fullword #(parameter integer ADDR_WIDTH=16,parameter integer TIMEOUT_CYCLES=65536)(
 input wire clk,rst_n,output wire quarantined,output wire native_pending,
 input wire [ADDR_WIDTH-1:0] s_awaddr,input wire [2:0] s_awprot,input wire s_awvalid,output wire s_awready,
 input wire [31:0] s_wdata,input wire [3:0] s_wstrb,input wire s_wvalid,output wire s_wready,
 output wire [1:0] s_bresp,output wire s_bvalid,input wire s_bready,
 input wire [ADDR_WIDTH-1:0] s_araddr,input wire [2:0] s_arprot,input wire s_arvalid,output wire s_arready,
 output wire [31:0] s_rdata,output wire [1:0] s_rresp,output wire s_rvalid,input wire s_rready,
 output wire [ADDR_WIDTH-1:0] m_awaddr,output wire m_awvalid,input wire m_awready,
 output wire [31:0] m_wdata,output wire m_wvalid,input wire m_wready,
 input wire [1:0] m_bresp,input wire m_bvalid,output wire m_bready,
 output wire [ADDR_WIDTH-1:0] m_araddr,output wire m_arvalid,input wire m_arready,
 input wire [31:0] m_rdata,input wire [1:0] m_rresp,input wire m_rvalid,output wire m_rready
);
 wire reset;
 xpm_cdc_sync_rst #(.DEST_SYNC_FF(3),.INIT(1),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1)) reset_boundary(
  .src_rst(!rst_n),.dest_clk(clk),.dest_rst(reset));
 wire [ADDR_WIDTH-1:0] a_awaddr,a_araddr;wire [31:0] a_wdata;
 wire [3:0] a_wstrb;wire a_awvalid,a_awready,a_wvalid,a_wready,a_bvalid,a_bready;
 wire a_arvalid,a_arready,a_rvalid,a_rready;wire [1:0] a_bresp,a_rresp;wire [31:0] a_rdata;
 axil_register #(.DATA_WIDTH(32),.ADDR_WIDTH(ADDR_WIDTH),.AW_REG_TYPE(2),.W_REG_TYPE(2),.B_REG_TYPE(2),.AR_REG_TYPE(2),.R_REG_TYPE(2)) boundary(
  .clk(clk),.rst(reset),
  .s_axil_awaddr(s_awaddr),.s_axil_awprot(s_awprot),.s_axil_awvalid(s_awvalid),.s_axil_awready(s_awready),
  .s_axil_wdata(s_wdata),.s_axil_wstrb(s_wstrb),.s_axil_wvalid(s_wvalid),.s_axil_wready(s_wready),
  .s_axil_bresp(s_bresp),.s_axil_bvalid(s_bvalid),.s_axil_bready(s_bready),
  .s_axil_araddr(s_araddr),.s_axil_arprot(s_arprot),.s_axil_arvalid(s_arvalid),.s_axil_arready(s_arready),
  .s_axil_rdata(s_rdata),.s_axil_rresp(s_rresp),.s_axil_rvalid(s_rvalid),.s_axil_rready(s_rready),
  .m_axil_awaddr(a_awaddr),.m_axil_awprot(),.m_axil_awvalid(a_awvalid),.m_axil_awready(a_awready),
  .m_axil_wdata(a_wdata),.m_axil_wstrb(a_wstrb),.m_axil_wvalid(a_wvalid),.m_axil_wready(a_wready),
  .m_axil_bresp(a_bresp),.m_axil_bvalid(a_bvalid),.m_axil_bready(a_bready),
  .m_axil_araddr(a_araddr),.m_axil_arprot(),.m_axil_arvalid(a_arvalid),.m_axil_arready(a_arready),
  .m_axil_rdata(a_rdata),.m_axil_rresp(a_rresp),.m_axil_rvalid(a_rvalid),.m_axil_rready(a_rready));
 localparam [1:0] IDLE=0,SEND=1,RECEIVE=2,REPLY=3;
 reg [1:0] ws,rs;
 reg [ADDR_WIDTH-1:0] write_address,read_address;
 reg [31:0] write_data,read_data;
 reg [1:0] write_response,read_response;
 reg aw_pending,w_pending,ar_pending,write_expected,read_expected;
 reg write_fault,read_fault;
 localparam integer AGE_WIDTH=$clog2(TIMEOUT_CYCLES);
 reg [AGE_WIDTH-1:0] write_age,read_age;
 assign quarantined=write_fault || read_fault;
 assign native_pending=write_expected || read_expected;
 wire native_b_take=m_bvalid && m_bready;
 wire native_r_take=m_rvalid && m_rready;
 assign a_awready=!reset && ws==IDLE && a_wvalid;
 assign a_wready=!reset && ws==IDLE && a_awvalid;
 assign a_arready=!reset && rs==IDLE;
 assign a_bvalid=!reset && ws==REPLY;assign a_bresp=write_response;
 assign a_rvalid=!reset && rs==REPLY;assign a_rresp=read_response;assign a_rdata=read_data;
 assign m_awaddr=write_address;assign m_wdata=write_data;
 assign m_awvalid=!reset && aw_pending;assign m_wvalid=!reset && w_pending;
 assign m_bready=!reset && write_expected && !aw_pending && !w_pending;
 assign m_araddr=read_address;assign m_arvalid=!reset && ar_pending;
 assign m_rready=!reset && read_expected && !ar_pending;
 always @(posedge clk)begin
  if(reset)begin
   ws<=IDLE;rs<=IDLE;aw_pending<=0;w_pending<=0;ar_pending<=0;write_expected<=0;read_expected<=0;
   write_fault<=0;read_fault<=0;write_age<=0;read_age<=0;write_response<=0;read_response<=0;
   write_address<=0;read_address<=0;write_data<=0;read_data<=0;
  end else begin
   // Native ownership is independent of the upstream response FSM. A timeout
   // never withdraws an unaccepted offer or discards the expected late reply.
   if(m_awvalid && m_awready)aw_pending<=0;
   if(m_wvalid && m_wready)w_pending<=0;
   if(m_arvalid && m_arready)ar_pending<=0;
   if(native_b_take)write_expected<=0;
   if(native_r_take)read_expected<=0;
   if(ws==SEND || ws==RECEIVE)write_age<=write_age+1'b1;else write_age<=0;
   if(rs==SEND || rs==RECEIVE)read_age<=read_age+1'b1;else read_age<=0;
   case(ws)
    IDLE:if(a_awvalid && a_awready)begin
     write_response<=0;
     if(quarantined)begin write_response<=2;ws<=REPLY;end
     else if(a_awaddr[1:0]!=0)begin write_response<=3;ws<=REPLY;end
     else if(a_wstrb==0)ws<=REPLY;
     else if(a_wstrb!=4'hf)begin write_response<=2;ws<=REPLY;end
     else begin
      write_address<=a_awaddr;write_data<=a_wdata;aw_pending<=1;w_pending<=1;write_expected<=1;ws<=SEND;
     end
    end
    SEND:begin
     if((!aw_pending || m_awready) && (!w_pending || m_wready))ws<=RECEIVE;
    end
    RECEIVE:if(native_b_take)begin write_response<=m_bresp;ws<=REPLY;end
    REPLY:if(a_bvalid && a_bready)ws<=IDLE;
   endcase
   case(rs)
    IDLE:if(a_arvalid && a_arready)begin
     read_response<=0;read_data<=0;
     if(quarantined)begin read_response<=2;rs<=REPLY;end
     else if(a_araddr[1:0]!=0)begin read_response<=3;rs<=REPLY;end
     else begin read_address<=a_araddr;ar_pending<=1;read_expected<=1;rs<=SEND;end
    end
    SEND:if(m_arvalid && m_arready)rs<=RECEIVE;
    RECEIVE:if(native_r_take)begin read_data<=m_rdata;read_response<=m_rresp;rs<=REPLY;end
    REPLY:if(a_rvalid && a_rready)rs<=IDLE;
   endcase
   if((ws==SEND || ws==RECEIVE) && !native_b_take && write_age==AGE_WIDTH'(TIMEOUT_CYCLES-1))begin
    write_fault<=1;write_response<=2;ws<=REPLY;
   end
   if((rs==SEND || rs==RECEIVE) && !native_r_take && read_age==AGE_WIDTH'(TIMEOUT_CYCLES-1))begin
    read_fault<=1;read_response<=2;read_data<=0;rs<=REPLY;
   end
  end
 end
 // synthesis translate_off
 initial if(TIMEOUT_CYCLES<8)$fatal(1,"fullword timeout must allow normal AXI progress");
 // synthesis translate_on
 // Global reset requires caller-coordinated isolation, not timeout cancellation.
 // Upstream timeout means unknown side effect, never native AXI cancellation.
endmodule
