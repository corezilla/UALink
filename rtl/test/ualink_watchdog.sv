// Local same-domain watchdog facts only. Expiry never means memory/request cancellation.
module ualink_watchdog(
    input wire clk,rst,
    input wire [63:0] now_tick,
    input wire timer_valid,
    input wire arm_valid,
    output wire arm_ready,
    input wire [63:0] threshold_ticks,
    input wire acknowledge,
    output reg active,expired,fault,
    output reg [2:0] first_error
);
    reg [63:0] start_tick,limit_q;
    wire [63:0] elapsed=now_tick-start_tick;
    assign arm_ready=!rst && !active && !expired && !fault;
    always @(posedge clk)begin
        if(rst)begin start_tick<=0;limit_q<=0;active<=0;expired<=0;fault<=0;first_error<=0;end
        else begin
            if(acknowledge)begin
                if(!active)begin expired<=0;fault<=0;first_error<=0;end
                else begin fault<=1;if(first_error==0)first_error<=4;end
            end
            if(arm_valid && arm_ready)begin
                if(threshold_ticks==0 || threshold_ticks[63])begin fault<=1;first_error<=1;end
                else if(!timer_valid)begin fault<=1;first_error<=3;end
                else begin start_tick<=now_tick;limit_q<=threshold_ticks;active<=1;end
            end
            if(active)begin
                if(!timer_valid)begin active<=0;expired<=1;fault<=1;if(first_error==0)first_error<=3;end
                else if(elapsed[63])begin active<=0;expired<=1;fault<=1;if(first_error==0)first_error<=2;end
                else if(elapsed>=limit_q)begin active<=0;expired<=1;end
            end
        end
    end
endmodule
