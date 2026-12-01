// Single expected transaction and full response staging. No tag allocation here.
module ualink_response_hold #(
    parameter integer TAG_COUNT=128,
    parameter integer META_W=1
) (
    input wire clk, rst,
    input wire expect_valid,
    output wire expect_ready,
    input wire [7:0] expect_tag,
    input wire [15:0] expect_op, expect_length,
    input wire [META_W-1:0] expect_meta,
    input wire r_valid,
    output wire r_ready,
    input wire [7:0] r_tag, r_status,
    input wire [15:0] r_beat,
    input wire [511:0] r_data,
    input wire r_last, r_error,
    input wire wrsp_valid,
    output wire wrsp_ready,
    input wire [7:0] wrsp_tag, wrsp_status,
    output wire out_r_valid,
    input wire out_r_ready,
    output wire out_wrsp_valid,
    input wire out_wrsp_ready,
    output reg [7:0] out_tag, out_status,
    output reg [META_W-1:0] out_meta,
    output wire [15:0] out_beat,
    output wire [511:0] out_data,
    output wire out_last, out_error,
    output reg fault
);
    localparam [1:0] IDLE=0, RECEIVE=1, EMIT=2;
    reg [1:0] state;
    reg is_write;
    reg [2:0] beats, received;
    reg [1:0] read_index;
    reg [511:0] data_mem [0:3];
    wire expect_ok = ({24'b0,expect_tag}<TAG_COUNT) &&
        (expect_op==1 || expect_op==2 || expect_op==3) &&
        (expect_length>=1 && expect_length<=256) && (expect_op!=3 || expect_length==8);
    wire read_ok = r_tag==out_tag && r_status<=5 &&
        ((r_status==0 && !r_error && r_beat=={13'b0,received} &&
                                        r_last==(received==beats-1)) ||
         (r_status!=0 && r_error && received==0 && r_beat==0 && r_last));
    wire write_ok = wrsp_tag==out_tag && wrsp_status<=5;
    assign expect_ready = !rst && !fault && state==IDLE && expect_ok && !r_valid && !wrsp_valid;
    assign r_ready = !rst && !fault && state==RECEIVE && !is_write && read_ok && !wrsp_valid;
    assign wrsp_ready = !rst && !fault && state==RECEIVE && is_write && write_ok && !r_valid;
    wire bad_response = (state!=RECEIVE && (r_valid || wrsp_valid)) ||
        (state==RECEIVE && ((r_valid && (is_write || !read_ok || wrsp_valid)) ||
                           (wrsp_valid && (!is_write || !write_ok || r_valid))));
    assign out_r_valid = !rst && state==EMIT && !is_write;
    assign out_wrsp_valid = !rst && state==EMIT && is_write;
    assign out_beat = {14'b0,read_index};
    assign out_data = out_status==0 ? data_mem[read_index] : 512'b0;
    assign out_last = out_status!=0 || {1'b0,read_index}==beats-1;
    assign out_error = out_status!=0;
    always @(posedge clk) begin
        if (rst) begin
            state<=IDLE; is_write<=0; beats<=0; received<=0; read_index<=0; fault<=0;
            out_tag<=0; out_status<=0; out_meta<=0;
        end else begin
            if (!fault && ((expect_valid && state==IDLE && !expect_ok) || bad_response)) fault<=1;
            case (state)
                IDLE: if (expect_valid && expect_ready) begin
                    out_tag<=expect_tag; out_meta<=expect_meta; is_write<=expect_op==2;
                    out_status<=0; received<=0; read_index<=0;
                    beats<=3'((expect_length+16'd63)>>6); state<=RECEIVE;
                end
                RECEIVE: begin
                    if (r_valid && r_ready) begin
                        out_status<=r_status;
                        if (r_status==0) data_mem[received[1:0]]<=r_data;
                        received<=received+1'b1;
                        if (r_last) state<=EMIT;
                    end
                    if (wrsp_valid && wrsp_ready) begin out_status<=wrsp_status; state<=EMIT; end
                end
                EMIT: if ((out_r_valid && out_r_ready) || (out_wrsp_valid && out_wrsp_ready)) begin
                    if (is_write || out_last) state<=IDLE;
                    else read_index<=read_index+1'b1;
                end
                default: state<=IDLE;
            endcase
        end
    end
    // synthesis translate_off
    initial if (TAG_COUNT<1 || TAG_COUNT>128 || META_W<1) $fatal(1,"invalid response parameters");
    // synthesis translate_on
endmodule
