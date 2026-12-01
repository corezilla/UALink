// Private test patterns, not PHY PRBS/CRC or UALink wire data encoding.
module ualink_pattern_source #(
    parameter integer TAG_COUNT=128
)(
    input wire clk,rst,
    input wire ctx_valid,
    output wire ctx_ready,
    input wire [7:0] ctx_tag,
    input wire [63:0] ctx_address,ctx_logical_base,
    input wire [15:0] ctx_length,ctx_pattern,
    input wire [31:0] ctx_seed,
    output wire out_valid,
    input wire out_ready,
    output reg [7:0] out_tag,
    output reg [15:0] out_beat,
    output reg [511:0] out_data,
    output reg [63:0] out_be,
    output reg out_last,
    output reg fault
);
    localparam [2:0] IDLE=0,CHECK=1,PREPARE=2,BUILD=3,EMIT=4;
    reg [2:0] state;
    reg [63:0] address_q,base_q;
    reg [15:0] remaining,pattern_q;
    reg [31:0] seed_q;
    reg [5:0] offset_q;
    reg [6:0] valid_bytes_q;
    reg [7:0] xor0,xor1,seed_xor,increment_q;
    function automatic [7:0] xor64(input [63:0] address);
        integer j;
        begin xor64=0;for(j=0;j<8;j=j+1)xor64=xor64^address[j*8+:8];end
    endfunction
    wire ctx_ok=({24'b0,out_tag}<TAG_COUNT) && remaining>=1 && remaining<=256 && pattern_q<=2 &&
                address_q>=base_q && ({48'b0,remaining}-64'd1<=64'hffffffffffffffff-address_q);
    assign ctx_ready=!rst && !fault && state==IDLE;
    assign out_valid=!rst && state==EMIT;
    always @(posedge clk)begin
        if(rst)begin
            state<=IDLE;address_q<=0;base_q<=0;remaining<=0;pattern_q<=0;seed_q<=0;
            offset_q<=0;valid_bytes_q<=0;xor0<=0;xor1<=0;seed_xor<=0;increment_q<=0;
            out_tag<=0;out_beat<=0;out_be<=0;out_last<=0;fault<=0;
        end else case(state)
            IDLE:if(ctx_valid && ctx_ready)begin
                out_tag<=ctx_tag;out_beat<=0;address_q<=ctx_address;base_q<=ctx_logical_base;
                remaining<=ctx_length;pattern_q<=ctx_pattern;seed_q<=ctx_seed;state<=CHECK;
            end
            CHECK:if(!ctx_ok)fault<=1;else if(!fault)state<=PREPARE;
            PREPARE:begin
                xor0<=xor64(address_q & 64'hffffffffffffffc0);
                xor1<=xor64((address_q & 64'hffffffffffffffc0)+64'd64);
                seed_xor<=seed_q[7:0]^seed_q[15:8]^seed_q[23:16]^seed_q[31:24];
                increment_q<=seed_q[7:0]+address_q[7:0]-base_q[7:0];
                offset_q<=address_q[5:0];valid_bytes_q<=remaining>=64?7'd64:7'(remaining);
                out_last<=remaining<=64;state<=BUILD;
            end
            BUILD:begin
                for(integer k=0;k<64;k=k+1)begin
                    out_be[k]<=k<integer'(valid_bytes_q);
                    if(k>=integer'(valid_bytes_q))out_data[k*8+:8]<=0;
                    else case(pattern_q)
                        0:out_data[k*8+:8]<=seed_q[7:0];
                        1:out_data[k*8+:8]<=increment_q+8'(k);
                        2:out_data[k*8+:8]<=(({1'b0,offset_q}+7'(k))>=7'd64 ? xor1 : xor0)^seed_xor^
                                             {2'b0,6'(offset_q+6'(k))};
                        default:out_data[k*8+:8]<=0;
                    endcase
                end
                state<=EMIT;
            end
            EMIT:if(out_valid && out_ready)begin
                if(out_last)state<=IDLE;
                else begin address_q<=address_q+64'd64;remaining<=remaining-16'd64;out_beat<=out_beat+1'b1;state<=PREPARE;end
            end
            default:state<=IDLE;
        endcase
    end
    // synthesis translate_off
    initial if(TAG_COUNT<1 || TAG_COUNT>128)$fatal(1,"invalid pattern source parameters");
    // synthesis translate_on
endmodule
