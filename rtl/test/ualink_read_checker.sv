// Single READ transaction checker; expected data is an independent frozen source.
module ualink_read_checker #(
    parameter integer TAG_COUNT=128
) (
    input wire clk, rst,
    input wire ctx_valid,
    output wire ctx_ready,
    output wire prepared,
    input wire [7:0] ctx_tag,
    input wire [63:0] ctx_address,
    input wire [15:0] ctx_length,
    input wire ctx_verify,
    input wire expected_valid,
    output wire expected_ready,
    input wire [15:0] expected_beat,
    input wire [511:0] expected_data,
    input wire expected_last,
    input wire r_valid,
    output wire r_ready,
    input wire [7:0] r_tag, r_status,
    input wire [15:0] r_beat,
    input wire [511:0] r_data,
    input wire r_last, r_error,
    output wire result_valid,
    input wire result_ready,
    output reg [7:0] result_tag, result_response_status,
    output reg result_completion_ok, result_verification_performed,
    output reg [15:0] result_verified_bytes,
    output reg result_mismatch, result_compare_values_valid,
    output reg [63:0] result_first_error_address, result_expected_low64, result_actual_low64,
    output reg fault
);
    localparam [3:0] IDLE=0, EXPECT=1, RECEIVE=2, COMPARE=3, DECIDE=4,
                     SELECT_BYTE=5, ADVANCE=6, FINISH=7, WINDOW_READ=8, WINDOW_BYTE=9, RESULT=10;
    reg [3:0] state;
    reg [63:0] base;
    reg [15:0] length;
    reg verify_data;
    reg [2:0] beats, received, expected_count;
    reg [511:0] expected_mem[0:3], actual_mem[0:3];
    reg [511:0] actual_q, expected_q;
    reg [63:0] difference;
    reg [7:0] group_bits;
    reg [2:0] group_index;
    reg [7:0] first_offset;
    reg [2:0] window_index;
    reg [3:0] window_bytes;
    wire ctx_ok = ({24'b0,ctx_tag}<TAG_COUNT) && ctx_length>=1 && ctx_length<=256 &&
        ({48'b0,ctx_length}-64'd1 <= 64'hffffffffffffffff-ctx_address);
    wire expected_ok = expected_beat=={13'b0,expected_count} && expected_last==(expected_count==beats-1);
    wire response_ok = r_tag==result_tag && r_status<=5 &&
        ((r_status==0 && !r_error && r_beat=={13'b0,received} && r_last==(received==beats-1)) ||
         (r_status!=0 && r_error && received==0 && r_beat==0 && r_last));
    assign ctx_ready = !rst && !fault && state==IDLE && ctx_ok && !r_valid && !expected_valid;
    assign expected_ready = !rst && !fault && state==EXPECT && expected_ok;
    assign r_ready = !rst && !fault && state==RECEIVE && response_ok;
    assign prepared = !rst && !fault && state==RECEIVE && received==0;
    assign result_valid = !rst && state==RESULT;
    wire [15:0] checked_base = ({13'b0,received}-16'd1)<<6;
    reg [63:0] diff_comb;
    reg [7:0] nonempty_groups;
    always @* begin
        diff_comb=0;
        for(integer j=0;j<64;j=j+1)
            if (checked_base+16'(j)<length)
                diff_comb[j]=(actual_q[j*8+:8]!=expected_q[j*8+:8]);
        for(integer j=0;j<8;j=j+1) nonempty_groups[j]=|difference[j*8+:8];
    end
    function automatic [2:0] first_set(input [7:0] bits);
        begin
            casez(bits)
                8'b???????1:first_set=0; 8'b??????10:first_set=1;
                8'b?????100:first_set=2; 8'b????1000:first_set=3;
                8'b???10000:first_set=4; 8'b??100000:first_set=5;
                8'b?1000000:first_set=6; default:first_set=7;
            endcase
        end
    endfunction
    wire [2:0] first_group=first_set(nonempty_groups);
    wire [7:0] window_offset=first_offset+{5'b0,window_index};
    wire input_fault = (state==IDLE && (r_valid || expected_valid || (ctx_valid && !ctx_ok))) ||
        (state==EXPECT && expected_valid && !expected_ok) ||
        (state==RECEIVE && r_valid && !response_ok) ||
        (state==RESULT && (r_valid || expected_valid));
    always @(posedge clk) begin
        if(rst) begin
            state<=IDLE;base<=0;length<=0;verify_data<=0;beats<=0;received<=0;expected_count<=0;
            difference<=0;group_bits<=0;group_index<=0;
            first_offset<=0;window_index<=0;window_bytes<=0;
            result_tag<=0;result_response_status<=0;result_completion_ok<=0;
            result_verification_performed<=0;result_verified_bytes<=0;result_mismatch<=0;
            result_compare_values_valid<=0;result_first_error_address<=0;
            result_expected_low64<=0;result_actual_low64<=0;fault<=0;
        end else begin
            if(!fault && input_fault)fault<=1;
            case(state)
                IDLE: if(ctx_valid && ctx_ready) begin
                    base<=ctx_address;length<=ctx_length;verify_data<=ctx_verify;
                    beats<=3'((ctx_length+16'd63)>>6);received<=0;expected_count<=0;
                    result_tag<=ctx_tag;result_response_status<=0;result_completion_ok<=0;
                    result_verification_performed<=0;result_verified_bytes<=0;result_mismatch<=0;
                    result_compare_values_valid<=0;result_first_error_address<=0;
                    result_expected_low64<=0;result_actual_low64<=0;
                    state<=ctx_verify?EXPECT:RECEIVE;
                end
                EXPECT: if(expected_valid && expected_ready) begin
                    expected_mem[expected_count[1:0]]<=expected_data;
                    expected_count<=expected_count+1'b1;
                    if(expected_last)state<=RECEIVE;
                end
                RECEIVE: if(r_valid && r_ready) begin
                    result_response_status<=r_status;
                    if(r_status!=0)state<=FINISH;
                    else begin
                        actual_mem[received[1:0]]<=r_data;
                        actual_q<=r_data;
                        if(verify_data)expected_q<=expected_mem[received[1:0]];
                        received<=received+1'b1;
                        state<=verify_data?COMPARE:ADVANCE;
                    end
                end
                COMPARE: begin difference<=diff_comb;state<=DECIDE;end
                DECIDE: begin
                    if(difference!=0 && !result_mismatch)begin
                        group_index<=first_group;group_bits<=difference[first_group*8+:8];state<=SELECT_BYTE;
                    end else state<=ADVANCE;
                end
                SELECT_BYTE: begin
                    first_offset<=checked_base[7:0]+{2'b0,group_index,first_set(group_bits)};
                    result_mismatch<=1;state<=ADVANCE;
                end
                ADVANCE: state<=received==beats?FINISH:RECEIVE;
                FINISH: begin
                    result_completion_ok<=result_response_status==0 && !result_mismatch;
                    result_verification_performed<=verify_data && result_response_status==0;
                    result_verified_bytes<=verify_data && result_response_status==0?length:16'd0;
                    if(result_mismatch) begin
                        result_first_error_address<=base+{56'b0,first_offset};
                        result_compare_values_valid<=1;
                        window_bytes<=length-{8'b0,first_offset}>=8?4'd8:4'(length-{8'b0,first_offset});
                        window_index<=0;state<=WINDOW_READ;
                    end else state<=RESULT;
                end
                WINDOW_READ: begin
                    actual_q<=actual_mem[window_offset[7:6]];
                    expected_q<=expected_mem[window_offset[7:6]];state<=WINDOW_BYTE;
                end
                WINDOW_BYTE: begin
                    result_actual_low64[window_index*8+:8]<=actual_q[window_offset[5:0]*8+:8];
                    result_expected_low64[window_index*8+:8]<=expected_q[window_offset[5:0]*8+:8];
                    if({1'b0,window_index}+1'b1==window_bytes)state<=RESULT;
                    else begin window_index<=window_index+1'b1;state<=WINDOW_READ;end
                end
                RESULT: if(result_valid && result_ready)state<=IDLE;
                default:state<=IDLE;
            endcase
        end
    end
    // synthesis translate_off
    initial if(TAG_COUNT<1 || TAG_COUNT>128)$fatal(1,"invalid checker parameters");
    // synthesis translate_on
endmodule
