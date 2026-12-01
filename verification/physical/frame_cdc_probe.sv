// Physical measurement fixture only, NOT a functional stream adapter/top.
// Boundary registers expose all payload/control paths to internal STA.
module frame_cdc_probe # (parameter bit RX=1)(
    input wire arst,wr_clk,rd_clk,
    input wire s_valid,s_last,s_error,m_ready,
    input wire [383:0] s_data,
    input wire [47:0] s_keep,
    output reg [383:0] observed_data,
    output reg [47:0] observed_keep,
    output reg observed_last,
    output reg [178:0] wr_status,
    output reg [33:0] rd_status
);
    reg valid_q,last_q,error_q,ready_q;
    reg [383:0] data_q;
    reg [47:0] keep_q;
    wire sr,mv,ml,wa,ra,wf,rf;
    wire [383:0] md;
    wire [47:0] mk;
    wire [31:0] p,d,b,n,s,r;
    wire [15:0] busy;
    always @(posedge wr_clk)begin
        valid_q<=s_valid;last_q<=s_last;error_q<=s_error;data_q<=s_data;keep_q<=s_keep;
        wr_status<={sr,wa,wf,busy,p,d,b,n,s};
    end
    always @(posedge rd_clk)begin
        ready_q<=m_ready;
        if(mv && ready_q)begin observed_data<=md;observed_keep<=mk;observed_last<=ml;end
        rd_status<={ra,rf,r};
    end
    ualink_frame_cdc #(.SLOT_COUNT(16),.DROP_WHEN_FULL(RX)) dut(
        .arst(arst),.wr_clk(wr_clk),.rd_clk(rd_clk),.s_valid(valid_q),.s_ready(sr),.s_data(data_q),.s_keep(keep_q),
        .s_last(last_q),.s_error(error_q),.m_valid(mv),.m_ready(ready_q),.m_data(md),.m_keep(mk),.m_last(ml),
        .wr_active(wa),.rd_active(ra),.wr_fault(wf),.rd_fault(rf),.wr_published(p),.wr_dropped(d),
        .wr_drop_bad(b),.wr_drop_no_slot(n),.wr_drop_resync(s),.rd_delivered(r),.wr_busy_slots(busy));
endmodule
