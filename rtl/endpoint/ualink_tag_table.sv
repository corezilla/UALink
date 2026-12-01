// Local caller-selected tag ownership only; not UPLI/wire transaction identity.
module ualink_tag_table #(
    parameter integer TAG_COUNT=128,
    localparam integer COUNT_W=$clog2(TAG_COUNT+1),
    localparam integer INDEX_W=(TAG_COUNT<=1)?1:$clog2(TAG_COUNT)
)(
    input wire clk,rst,
    output reg initialized,
    input wire cmd_valid,
    output wire cmd_ready,
    input wire [7:0] cmd_tag,
    input wire [2:0] cmd_action,
    input wire isolation_proven,
    output wire rsp_valid,
    input wire rsp_ready,
    output reg [7:0] rsp_tag,
    output reg [2:0] rsp_action,rsp_before,rsp_after,
    output reg [1:0] rsp_code,
    output reg [COUNT_W-1:0] in_use,issued_pending,held,unknown_pending,
    output reg fault
);
    localparam [1:0] IDLE=0,EXECUTE=1,RESPONSE=2;
    // QUERY0, RESERVE1, ISSUE2, COMPLETE3, CONSUME4, UNKNOWN5, RECOVER6.
    localparam [2:0] FREE=0,RESERVED=1,ISSUED=2,HELD=3,UNKNOWN=4;
    reg [2:0] slots[0:TAG_COUNT-1];
    reg [1:0] state;
    reg [INDEX_W-1:0] init_index,index_q;
    reg isolate_q,tag_ok;
    reg [2:0] next_slot;
    reg [1:0] code;
    assign cmd_ready=!rst && initialized && state==IDLE;
    assign rsp_valid=!rst && initialized && state==RESPONSE;
    always @* begin
        next_slot=rsp_before;code=0;
        if(!tag_ok)code=1;
        else case(rsp_action)
            0:next_slot=rsp_before;
            1:if(rsp_before==FREE && !fault)next_slot=RESERVED;else code=2;
            2:if(rsp_before==RESERVED)next_slot=ISSUED;else code=2;
            3:if(rsp_before==ISSUED)next_slot=HELD;else code=2;
            4:if(rsp_before==HELD)next_slot=FREE;else code=2;
            5:if(rsp_before!=FREE)next_slot=UNKNOWN;else code=2;
            6:if(rsp_before!=UNKNOWN)code=2;else if(!isolate_q)code=3;else next_slot=FREE;
            default:code=2;
        endcase
    end
    always @(posedge clk)begin
        if(rst)begin
            initialized<=0;init_index<=0;state<=IDLE;index_q<=0;isolate_q<=0;tag_ok<=0;
            rsp_tag<=0;rsp_action<=0;rsp_before<=0;rsp_after<=0;rsp_code<=0;
            in_use<=0;issued_pending<=0;held<=0;unknown_pending<=0;fault<=0;
        end else if(!initialized)begin
            slots[init_index]<=FREE;
            if(integer'(init_index)==TAG_COUNT-1)initialized<=1;
            else init_index<=init_index+1'b1;
        end else case(state)
            IDLE:if(cmd_valid && cmd_ready)begin
                rsp_tag<=cmd_tag;rsp_action<=cmd_action;isolate_q<=isolation_proven;
                tag_ok<=({24'b0,cmd_tag}<TAG_COUNT);index_q<=INDEX_W'(cmd_tag);
                if({24'b0,cmd_tag}<TAG_COUNT)rsp_before<=slots[INDEX_W'(cmd_tag)];
                else rsp_before<=FREE;
                state<=EXECUTE;
            end
            EXECUTE:begin
                rsp_code<=code;rsp_after<=next_slot;
                if(code!=0)fault<=1;
                else if(next_slot!=rsp_before)begin
                    slots[index_q]<=next_slot;
                    in_use<=in_use+COUNT_W'(next_slot!=FREE)-COUNT_W'(rsp_before!=FREE);
                    issued_pending<=issued_pending+COUNT_W'(next_slot==ISSUED)-COUNT_W'(rsp_before==ISSUED);
                    held<=held+COUNT_W'(next_slot==HELD)-COUNT_W'(rsp_before==HELD);
                    unknown_pending<=unknown_pending+COUNT_W'(next_slot==UNKNOWN)-COUNT_W'(rsp_before==UNKNOWN);
                end
                state<=RESPONSE;
            end
            RESPONSE:if(rsp_valid && rsp_ready)state<=IDLE;
            default:state<=IDLE;
        endcase
    end
    // synthesis translate_off
    initial if(TAG_COUNT<1 || TAG_COUNT>128)$fatal(1,"invalid tag table parameters");
    // synthesis translate_on
endmodule
