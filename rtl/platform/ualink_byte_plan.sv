// Engineering address/byte fragment plan only. No HIFM memory bus or completion.
module ualink_byte_plan #(
    parameter integer WORD_BYTES=64,
    parameter integer TAG_COUNT=128,
    localparam integer SHIFT=$clog2(WORD_BYTES)
)(
    input wire clk,rst,
    input wire req_valid,
    output wire req_ready,
    input wire [7:0] req_tag,
    input wire [63:0] req_address,
    input wire [15:0] req_length,
    output wire footprint_valid,
    output reg [63:0] footprint_base,
    output reg [15:0] footprint_bytes,
    output wire fragment_valid,
    input wire fragment_ready,
    output reg [7:0] fragment_tag,
    output reg [63:0] fragment_word_address,
    output reg [15:0] fragment_logical_offset,
    output reg [7:0] fragment_word_offset,fragment_chunk_bytes,
    output reg [WORD_BYTES-1:0] fragment_byte_mask,
    output reg fragment_last,
    output reg fault
);
    localparam [1:0] IDLE=0,CHECK=1,BUILD=2,EMIT=3;
    localparam [63:0] ALIGN_MASK=~(64'(WORD_BYTES)-64'd1);
    reg [1:0] state;
    reg [63:0] address_q;
    reg [15:0] length_q,remaining;
    wire [15:0] initial_offset=16'(address_q & ~ALIGN_MASK);
    wire [15:0] room=16'(WORD_BYTES)-{8'b0,fragment_word_offset};
    wire [15:0] next_chunk=remaining<room?remaining:room;
    wire legal=({24'b0,fragment_tag}< TAG_COUNT) && length_q>=1 && length_q<=256 &&
               ({48'b0,length_q}-64'd1<=64'hffffffffffffffff-address_q);
    assign req_ready=!rst && !fault && state==IDLE;
    assign footprint_valid=!rst && (state==BUILD || state==EMIT);
    assign fragment_valid=!rst && state==EMIT;
    always @(posedge clk)begin
        if(rst)begin
            state<=IDLE;address_q<=0;length_q<=0;remaining<=0;
            footprint_base<=0;footprint_bytes<=0;fragment_tag<=0;
            fragment_word_address<=0;fragment_logical_offset<=0;fragment_word_offset<=0;
            fragment_chunk_bytes<=0;fragment_byte_mask<=0;fragment_last<=0;fault<=0;
        end else begin
            case(state)
                IDLE:if(req_valid && req_ready)begin
                    fragment_tag<=req_tag;address_q<=req_address;length_q<=req_length;state<=CHECK;
                end
                CHECK:begin
                    if(!legal)fault<=1;
                    else if(!fault)begin
                        footprint_base<=address_q & ALIGN_MASK;
                        footprint_bytes<=((initial_offset+length_q+16'(WORD_BYTES-1))>>SHIFT)<<SHIFT;
                        fragment_word_address<=address_q & ALIGN_MASK;
                        fragment_word_offset<=8'(initial_offset);fragment_logical_offset<=0;
                        remaining<=length_q;state<=BUILD;
                    end
                end
                BUILD:begin
                    fragment_chunk_bytes<=8'(next_chunk);fragment_last<=next_chunk==remaining;
                    for(integer k=0;k<WORD_BYTES;k=k+1)
                        fragment_byte_mask[k]<=k>=integer'(fragment_word_offset) &&
                                                 k<integer'(fragment_word_offset)+integer'(next_chunk);
                    state<=EMIT;
                end
                EMIT:if(fragment_valid && fragment_ready)begin
                    if(fragment_last)state<=IDLE;
                    else begin
                        fragment_word_address<=fragment_word_address+64'(WORD_BYTES);
                        fragment_logical_offset<=fragment_logical_offset+{8'b0,fragment_chunk_bytes};
                        remaining<=remaining-{8'b0,fragment_chunk_bytes};fragment_word_offset<=0;state<=BUILD;
                    end
                end
            endcase
        end
    end
    // synthesis translate_off
    initial if(WORD_BYTES<1 || WORD_BYTES>64 || (WORD_BYTES & (WORD_BYTES-1))!=0 || TAG_COUNT<1 || TAG_COUNT>128)
        $fatal(1,"invalid planner parameters");
    // synthesis translate_on
endmodule
