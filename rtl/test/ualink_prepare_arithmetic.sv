// Freeze us->tick ceiling and span/transfer slot count before a job is issued.
module ualink_prepare_arithmetic(
    input wire clk,rst,
    input wire req_valid,
    output wire req_ready,
    input wire [31:0] timeout_us,timer_hz,
    input wire [63:0] remote_span,
    input wire [15:0] transfer_bytes,
    output wire result_valid,
    input wire result_ready,
    output reg [63:0] timeout_ticks,slot_count,
    output reg [3:0] reject_code
);
    import ualink_shell_abi_pkg::*;
    localparam [3:0] IDLE=0,VALIDATE=1,MULTIPLY=2,TIMER_REQ=3,TIMER_WAIT=4,
                     SLOTS_REQ=5,SLOTS_WAIT=6,RESULT=7;
    reg [3:0] state;
    reg [31:0] us_q,hz_q;
    reg [63:0] span_q,product_q;
    reg [15:0] bytes_q;
    wire div_req_ready,div_rsp_valid,zero;
    wire [63:0] quotient,remainder;
    wire div_req_valid=state==TIMER_REQ || state==SLOTS_REQ;
    wire div_rsp_ready=state==TIMER_WAIT || state==SLOTS_WAIT;
    ualink_udiv64 divider(.clk(clk),.rst(rst),.req_valid(div_req_valid),.req_ready(div_req_ready),
        .dividend(state==TIMER_REQ?product_q:span_q),
        .divisor(state==TIMER_REQ?64'd1000000:{48'b0,bytes_q}),
        .rsp_valid(div_rsp_valid),.rsp_ready(div_rsp_ready),.quotient(quotient),.remainder(remainder),.divide_by_zero(zero));
    wire [63:0] rounded=quotient+64'(remainder!=0);
    assign req_ready=!rst && state==IDLE;
    assign result_valid=!rst && state==RESULT;
    always @(posedge clk)begin
        if(rst)begin state<=IDLE;us_q<=0;hz_q<=0;span_q<=0;product_q<=0;bytes_q<=0;timeout_ticks<=0;slot_count<=0;reject_code<=0;end
        else case(state)
            IDLE:if(req_valid && req_ready)begin
                us_q<=timeout_us;hz_q<=timer_hz;span_q<=remote_span;bytes_q<=transfer_bytes;
                timeout_ticks<=0;slot_count<=0;reject_code<=0;state<=VALIDATE;
            end
            VALIDATE:begin
                if(us_q==0 || hz_q==0)begin reject_code<=4'(REJECT_TIMEOUT_CONFIG);state<=RESULT;end
                else if(bytes_q==0 || bytes_q>256)begin reject_code<=4'(REJECT_LENGTH);state<=RESULT;end
                else if(span_q<{48'b0,bytes_q})begin reject_code<=4'(REJECT_RANGE);state<=RESULT;end
                else state<=MULTIPLY;
            end
            MULTIPLY:begin product_q<={32'b0,us_q}*{32'b0,hz_q};state<=TIMER_REQ;end
            TIMER_REQ:if(div_req_valid && div_req_ready)state<=TIMER_WAIT;
            TIMER_WAIT:if(div_rsp_valid && div_rsp_ready)begin
                if(zero || rounded==0 || rounded[63])begin reject_code<=4'(REJECT_TIMEOUT_CONFIG);state<=RESULT;end
                else begin timeout_ticks<=rounded;state<=SLOTS_REQ;end
            end
            SLOTS_REQ:if(div_req_valid && div_req_ready)state<=SLOTS_WAIT;
            SLOTS_WAIT:if(div_rsp_valid && div_rsp_ready)begin
                if(zero || quotient==0)reject_code<=4'(REJECT_RANGE);else slot_count<=quotient;
                state<=RESULT;
            end
            RESULT:if(result_valid && result_ready)state<=IDLE;
            default:state<=IDLE;
        endcase
    end
endmodule
