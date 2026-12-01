// Single-slot engineering request assembly; parent owns transaction tags/resources.
module ualink_request_collector #(
    parameter integer TAG_COUNT = 128,
    parameter integer META_W = 1
) (
    input wire clk, rst,
    input wire req_valid,
    output wire req_ready,
    input wire [7:0] req_tag,
    input wire [15:0] req_op, req_length,
    input wire [63:0] req_address,
    input wire [META_W-1:0] req_meta,
    input wire w_valid,
    output wire w_ready,
    input wire [7:0] w_tag,
    input wire [15:0] w_beat,
    input wire [511:0] w_data,
    input wire [63:0] w_be,
    input wire w_last, w_error,
    output wire out_req_valid,
    input wire out_req_ready,
    output reg [7:0] out_tag,
    output reg [15:0] out_op, out_length,
    output reg [63:0] out_address,
    output reg [META_W-1:0] out_meta,
    output reg [7:0] out_status,
    output wire out_w_valid,
    input wire out_w_ready,
    output wire [15:0] out_w_beat,
    output wire [511:0] out_w_data,
    output wire [63:0] out_w_be,
    output wire out_w_last,
    output reg fault
);
    localparam [1:0] IDLE=0, COLLECT=1, HEADER=2, DATA=3;
    reg [1:0] state;
    reg [2:0] beats, collected;
    reg [1:0] read_index;
    reg [511:0] data_mem [0:3];
    reg [63:0] be_mem [0:3];
    wire has_data = req_op == 16'd2 || req_op == 16'd3;
    wire header_ok = ({24'b0,req_tag} < TAG_COUNT) &&
        (req_op == 16'd1 || req_op == 16'd2 || req_op == 16'd3) &&
        (req_length >= 1 && req_length <= 256) &&
        (req_op != 16'd3 || (req_length == 8 && req_address[2:0] == 0));
    // Permit data valid alongside its not-yet-accepted header, but never accept it early.
    wire idle_stray = w_valid && !(req_valid && header_ok && has_data);
    assign req_ready = !rst && !fault && state==IDLE && header_ok && !idle_stray;
    assign w_ready = !rst && !fault && state==COLLECT && w_tag==out_tag;
    wire expected_last = collected == beats-1;
    wire [15:0] bytes_before = {13'b0,collected} << 6;
    wire [15:0] remaining = out_length - bytes_before;
    wire [63:0] allowed_be = remaining >= 64 ? 64'hffffffffffffffff :
                                                       (64'hffffffffffffffff >> (64-remaining));
    wire framing_bad = w_beat != {13'b0,collected} || w_last != expected_last || w_error ||
                       ((w_be & ~allowed_be) != 0) ||
                       (out_op == 16'd3 && w_be != 64'hff);
    wire stream_fault = (state==IDLE && ((req_valid && !header_ok) || idle_stray)) ||
        (state==COLLECT && w_valid && w_tag!=out_tag) ||
        ((state==HEADER || state==DATA) && w_valid);
    assign out_req_valid = !rst && state==HEADER;
    assign out_w_valid = !rst && state==DATA;
    assign out_w_beat = {14'b0,read_index};
    assign out_w_data = data_mem[read_index];
    assign out_w_be = be_mem[read_index];
    assign out_w_last = {1'b0,read_index} == beats-1;

    always @(posedge clk) begin
        if (rst) begin
            state<=IDLE; beats<=0; collected<=0; read_index<=0; fault<=0;
            out_tag<=0; out_op<=0; out_length<=0; out_address<=0; out_meta<=0; out_status<=0;
        end else begin
            if (!fault && stream_fault) fault<=1;
            case (state)
                IDLE: if (req_valid && req_ready) begin
                    out_tag<=req_tag; out_op<=req_op; out_length<=req_length;
                    out_address<=req_address; out_meta<=req_meta; out_status<=0;
                    collected<=0; read_index<=0;
                    beats<=3'((req_length+16'd63)>>6);
                    state<=has_data ? COLLECT : HEADER;
                end
                COLLECT: if (w_valid && w_ready) begin
                    if (framing_bad) out_status<=8'd1;
                    if (out_status==0 && !framing_bad) begin
                        data_mem[collected[1:0]]<=w_data;
                        be_mem[collected[1:0]]<=w_be;
                    end
                    collected<=collected+1'b1;
                    if (expected_last) state<=HEADER;
                end
                HEADER: if (out_req_valid && out_req_ready) begin
                    if (out_status==0 && out_op!=16'd1) state<=DATA;
                    else state<=IDLE;
                end
                DATA: if (out_w_valid && out_w_ready) begin
                    if (out_w_last) state<=IDLE;
                    else read_index<=read_index+1'b1;
                end
                default: state<=IDLE;
            endcase
        end
    end
    // synthesis translate_off
    initial if (TAG_COUNT<1 || TAG_COUNT>128 || META_W<1) $fatal(1,"invalid collector parameters");
    // synthesis translate_on
endmodule
