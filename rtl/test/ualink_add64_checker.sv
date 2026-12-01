// ADD64 operand=1 old-value set checker; final memory value must be read separately.
module ualink_add64_checker(
    input wire clk,rst,
    input wire start_valid,
    output wire start_ready,
    input wire refs_quiesced,
    input wire [63:0] start_initial,
    input wire [12:0] start_count,
    output wire prepared,
    input wire value_valid,
    output wire value_ready,
    input wire [7:0] value_tag,value_status,
    input wire [63:0] value_old,
    input wire finish_valid,
    output wire finish_ready,
    output wire result_valid,
    input wire result_ready,
    output reg result_bitmap_pass,result_unknown,
    output reg [12:0] result_responses,result_unique,result_missing,
    output reg [63:0] result_expected_final,
    output reg [2:0] result_first_code,
    output reg result_first_tag_valid,
    output reg [7:0] result_first_tag,result_first_status,
    output reg [63:0] result_first_old,
    output reg fault
);
    localparam [3:0] IDLE=0,VALIDATE=1,CLEAR=2,ACTIVE=3,CHECK_VALUE=4,READ_BIT=5,
                     UPDATE=6,FINALIZE=7,RESULT=8;
    reg [3:0] state;
    reg [63:0] initial_q,value_q,word_q;
    reg [12:0] count_q,responses,unique_values;
    reg [5:0] clear_index,word_index,bit_index;
    reg [7:0] tag_q,status_q;
    reg bad,unknown_seen,config_ok;
    reg [63:0] bitmap[0:63];
    wire [63:0] delta=value_q-initial_q;
    wire extra=value_valid && responses>=count_q;
    assign start_ready=!rst && state==IDLE && refs_quiesced && !value_valid;
    assign prepared=!rst && state==ACTIVE && !fault;
    assign value_ready=!rst && state==ACTIVE && responses<count_q;
    // A real response wins over a simultaneous finish; both cannot wait on each other.
    assign finish_ready=!rst && state==ACTIVE && (!value_valid || responses>=count_q);
    assign result_valid=!rst && state==RESULT;
    task record_bad(input [2:0] code,input [7:0] tag,status,input [63:0] old_value);
        begin
            bad<=1;
            if(result_first_code==0)begin
                result_first_code<=code;result_first_tag_valid<=1;
                result_first_tag<=tag;result_first_status<=status;result_first_old<=old_value;
            end
        end
    endtask
    always @(posedge clk)begin
        if(rst)begin
            state<=IDLE;initial_q<=0;value_q<=0;count_q<=0;responses<=0;unique_values<=0;
            clear_index<=0;word_index<=0;bit_index<=0;tag_q<=0;status_q<=0;
            bad<=0;unknown_seen<=0;config_ok<=0;fault<=0;
            result_bitmap_pass<=0;result_unknown<=0;result_responses<=0;result_unique<=0;result_missing<=0;
            result_expected_final<=0;result_first_code<=0;result_first_tag_valid<=0;
            result_first_tag<=0;result_first_status<=0;result_first_old<=0;
        end else begin
            if((state==IDLE || state==RESULT) && value_valid)fault<=1;
            case(state)
                IDLE:if(start_valid && start_ready)begin
                    initial_q<=start_initial;count_q<=start_count;responses<=0;unique_values<=0;
                    bad<=0;unknown_seen<=0;config_ok<=0;fault<=0;
                    result_first_code<=0;result_first_tag_valid<=0;result_first_tag<=0;
                    result_first_status<=0;result_first_old<=0;result_expected_final<=0;
                    state<=VALIDATE;
                end
                VALIDATE:begin
                    if(count_q<1 || count_q>4096 || {51'b0,count_q}>64'hffffffffffffffff-initial_q)begin
                        bad<=1;result_first_code<=6;state<=FINALIZE;
                    end else begin
                        config_ok<=1;result_expected_final<=initial_q+{51'b0,count_q};
                        clear_index<=0;state<=CLEAR;
                    end
                end
                CLEAR:begin
                    bitmap[clear_index]<=0;
                    if(clear_index==63)state<=ACTIVE;else clear_index<=clear_index+1'b1;
                end
                ACTIVE:begin
                    if(extra)begin fault<=1;record_bad(4,value_tag,value_status,value_old);end
                    if(value_valid && value_ready)begin
                        tag_q<=value_tag;status_q<=value_status;value_q<=value_old;
                        responses<=responses+1'b1;state<=CHECK_VALUE;
                    end else if(finish_valid && finish_ready)state<=FINALIZE;
                end
                CHECK_VALUE:begin
                    if(status_q!=0)begin
                        record_bad(3,tag_q,status_q,value_q);
                        if(status_q==5)unknown_seen<=1;
                        if(status_q>5)fault<=1;
                        state<=ACTIVE;
                    end else if(value_q<initial_q || delta>={51'b0,count_q})begin
                        record_bad(2,tag_q,0,value_q);state<=ACTIVE;
                    end else begin
                        word_index<=delta[11:6];bit_index<=delta[5:0];state<=READ_BIT;
                    end
                end
                READ_BIT:begin word_q<=bitmap[word_index];state<=UPDATE;end
                UPDATE:begin
                    if(word_q[bit_index])record_bad(1,tag_q,0,value_q);
                    else begin bitmap[word_index]<=word_q|(64'h1<<bit_index);unique_values<=unique_values+1'b1;end
                    state<=ACTIVE;
                end
                FINALIZE:begin
                    result_bitmap_pass<=config_ok && !bad && !fault && unique_values==count_q && responses==count_q;
                    result_unknown<=unknown_seen;result_responses<=responses;result_unique<=unique_values;
                    result_missing<=count_q-unique_values;
                    if(unique_values!=count_q && result_first_code==0)result_first_code<=5;
                    state<=RESULT;
                end
                RESULT:if(result_valid && result_ready)state<=IDLE;
                default:state<=IDLE;
            endcase
        end
    end
endmodule
