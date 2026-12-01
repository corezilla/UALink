// Unsigned 64-step restoring divider. For job preparation, not a streaming datapath.
module ualink_udiv64(
    input wire clk,rst,
    input wire req_valid,
    output wire req_ready,
    input wire [63:0] dividend,divisor,
    output wire rsp_valid,
    input wire rsp_ready,
    output reg [63:0] quotient,remainder,
    output reg divide_by_zero
);
    localparam [1:0] IDLE=0,DIVIDE=1,RESPONSE=2;
    reg [1:0] state;
    reg [63:0] bits_q,divisor_q;
    reg [63:0] rem_q;
    reg [5:0] count;
    wire [64:0] trial={rem_q,bits_q[63]};
    wire subtract=trial>={1'b0,divisor_q};
    // Comparison keeps bit64; remainder is mathematically < divisor after subtract.
    wire [63:0] next_rem=64'(subtract?trial-{1'b0,divisor_q}:trial);
    wire [63:0] next_quotient={quotient[62:0],subtract};
    assign req_ready=!rst && state==IDLE;
    assign rsp_valid=!rst && state==RESPONSE;
    always @(posedge clk)begin
        if(rst)begin state<=IDLE;bits_q<=0;divisor_q<=0;rem_q<=0;count<=0;quotient<=0;remainder<=0;divide_by_zero<=0;end
        else case(state)
            IDLE:if(req_valid && req_ready)begin
                quotient<=0;remainder<=dividend;divide_by_zero<=divisor==0;
                bits_q<=dividend;divisor_q<=divisor;rem_q<=0;count<=0;
                state<=divisor==0?RESPONSE:DIVIDE;
            end
            DIVIDE:begin
                bits_q<={bits_q[62:0],1'b0};rem_q<=next_rem;quotient<=next_quotient;
                if(count==63)begin remainder<=next_rem;state<=RESPONSE;end
                else count<=count+1'b1;
            end
            RESPONSE:if(rsp_valid && rsp_ready)state<=IDLE;
            default:state<=IDLE;
        endcase
    end
endmodule
