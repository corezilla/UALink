`timescale 1ns/1ps
// One UPLI port/channel sender-credit slice, Common 2.0 section 2.6.
// Caller has completed connection handshake. No wire codec, TL credits or CDC.
module ualink_upli_tx_credit #(
    parameter integer MAX_CREDITS=255,
    parameter integer INIT_STABLE_CYCLES=2,
    parameter integer COUNT_W=(MAX_CREDITS<=1)?1:$clog2(MAX_CREDITS+1),
    localparam integer INIT_W=(INIT_STABLE_CYCLES<=2)?1:$clog2(INIT_STABLE_CYCLES)
)(
    input wire clk,rst,
    input wire credit_valid,credit_pool,
    input wire [1:0] credit_vc,credit_num,
    input wire credit_init_done,
    input wire issue_valid,issue_pool,
    input wire [1:0] issue_vc,
    output wire can_issue,
    output wire [COUNT_W-1:0] pool_credits,
    output wire [4*COUNT_W-1:0] vc_credits,
    output reg init_complete,fault
);
    // Banks 0..3 are VC-specific; bank 4 is shared Pool. One sequential writer.
    reg [COUNT_W-1:0] available[0:4];
    reg [COUNT_W-1:0] initial_capacity[0:4];
    reg [INIT_W-1:0] qualified_cycles;
    wire [2:0] return_bank=credit_pool?3'd4:{1'b0,credit_vc};
    wire [2:0] issue_bank=issue_pool?3'd4:{1'b0,issue_vc};
    wire [2:0] returned={1'b0,credit_num}+3'd1;
    wire old_available=available[issue_bank]!=0;
    assign can_issue=!rst && !fault && init_complete && old_available;
    assign pool_credits=available[4];
    for(genvar v=0;v<4;v=v+1)begin:outputs
        assign vc_credits[v*COUNT_W+:COUNT_W]=available[v];
    end

    // Extra bits hold a return of four even when COUNT_W is only one.
    reg [COUNT_W+2:0] next_available[0:4];
    reg illegal;
    always @* begin
        illegal=issue_valid && (!init_complete || !old_available);
        for(integer b=0;b<5;b=b+1)begin
            next_available[b]={{3{1'b0}},available[b]};
            if(credit_valid && return_bank==b)next_available[b]=next_available[b]+returned;
            if(issue_valid && issue_bank==b)next_available[b]=next_available[b]-1'b1;
            if(next_available[b]>MAX_CREDITS ||
               (init_complete && next_available[b]>{{3{1'b0}},initial_capacity[b]}))illegal=1;
        end
    end
    always @(posedge clk)begin
        if(rst)begin
            qualified_cycles<=0;init_complete<=0;fault<=0;
            for(integer b=0;b<5;b=b+1)begin available[b]<=0;initial_capacity[b]<=0;end
        end else if(!fault)begin
            if(illegal)fault<=1;
            else begin
                for(integer b=0;b<5;b=b+1)available[b]<=next_available[b][COUNT_W-1:0];
                if(!init_complete)begin
                    if(!credit_init_done)qualified_cycles<=0;
                    else if(qualified_cycles==INIT_STABLE_CYCLES-1)begin
                        init_complete<=1;
                        for(integer b=0;b<5;b=b+1)initial_capacity[b]<=next_available[b][COUNT_W-1:0];
                    end else qualified_cycles<=qualified_cycles+1'b1;
                end
            end
        end
    end
    // synthesis translate_off
    initial begin
        if(MAX_CREDITS<1 || MAX_CREDITS>65535 || COUNT_W!=((MAX_CREDITS<=1)?1:$clog2(MAX_CREDITS+1)))
            $fatal(1,"unsupported credit count envelope/width");
        if(INIT_STABLE_CYCLES<2 || INIT_STABLE_CYCLES>16)$fatal(1,"initial qualification must be 2..16 cycles");
    end
    // synthesis translate_on
endmodule
