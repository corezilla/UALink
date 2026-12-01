`timescale 1ns/1ps
module ualink_pattern_source_tb;
    parameter integer TAG_COUNT=128;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,ctx_valid=0,out_ready=0;
    wire ctx_ready,out_valid,fault;
    reg [7:0] ctx_tag=0;
    reg [63:0] ctx_address=0,ctx_logical_base=0;
    reg [15:0] ctx_length=0,ctx_pattern=0;
    reg [31:0] ctx_seed=0;
    wire [7:0] out_tag;
    wire [15:0] out_beat;
    wire [511:0] out_data;
    wire [63:0] out_be;
    wire out_last;
    localparam [7:0] TAG=8'(TAG_COUNT-1);
    integer sizes[0:9];integer p,o,l,i,j,cases=0;
    reg [63:0] boundary;
    ualink_pattern_source #(.TAG_COUNT(TAG_COUNT)) dut(.*);
    function automatic [7:0] reference_byte(input integer pattern,input [31:0] seed,
                                          input [63:0] address,logical_base);
        reg [7:0] x;integer k;
        begin
            if(pattern==0)reference_byte=seed[7:0];
            else if(pattern==1)reference_byte=8'({32'b0,seed}+address-logical_base);
            else begin
                x=0;for(k=0;k<8;k=k+1)x=x^address[k*8+:8];
                for(k=0;k<4;k=k+1)x=x^seed[k*8+:8];reference_byte=x;
            end
        end
    endfunction
    task reset_dut;
        begin @(negedge clk);rst=1;ctx_valid=0;out_ready=0;@(posedge clk);#1;@(negedge clk);rst=0;end
    endtask
    task check_case(input integer pattern,length,input [63:0] address,logical_base,input [31:0] seed);
        integer beat,k,t,wait_i,n;reg [511:0] expected;reg [63:0] mask;
        begin
            @(negedge clk);ctx_tag=TAG;ctx_address=address;ctx_logical_base=logical_base;
            ctx_length=16'(length);ctx_pattern=16'(pattern);ctx_seed=seed;ctx_valid=1;#1;
            if(!ctx_ready)$fatal(1,"context blocked");
            @(posedge clk);#1;@(negedge clk);ctx_valid=0;ctx_address=0;ctx_length=0;ctx_pattern=16'hffff;ctx_seed=0;
            n=(length+63)/64;
            for(beat=0;beat<n;beat=beat+1)begin
                wait_i=0;while(!out_valid)begin @(posedge clk);#1;wait_i=wait_i+1;
                    if(wait_i>8 || fault)$fatal(1,"no pattern output");end
                expected=0;mask=0;
                for(k=0;k<64;k=k+1)if(beat*64+k<length)begin
                    expected[k*8+:8]=reference_byte(pattern,seed,address+beat*64+k,logical_base);mask[k]=1;
                end
                for(t=0;t<2;t=t+1)begin @(posedge clk);#1;
                    if(!out_valid || out_tag!=TAG || out_beat!=beat || out_last!=(beat==n-1) || out_be!==mask || out_data!==expected)
                        $fatal(1,"pattern mismatch id=%0d address=%h len=%0d beat=%0d",pattern,address,length,beat);
                end
                @(negedge clk);out_ready=1;@(posedge clk);#1;@(negedge clk);out_ready=0;
            end
            if(out_valid || fault || !ctx_ready)$fatal(1,"pattern slot not retired");cases=cases+1;
        end
    endtask
    task invalid_context(input [63:0] address,logical_base,input integer length,pattern,tag);
        begin
            reset_dut();@(negedge clk);ctx_tag=8'(tag);ctx_address=address;ctx_logical_base=logical_base;
            ctx_length=16'(length);ctx_pattern=16'(pattern);ctx_valid=1;@(posedge clk);#1;
            @(negedge clk);ctx_valid=0;
            repeat(6)begin @(posedge clk);#1;if(out_valid)$fatal(1,"invalid pattern emitted");end
            if(!fault || ctx_ready)$fatal(1,"invalid context not quarantined");
        end
    endtask
    initial begin
        sizes[0]=1;sizes[1]=8;sizes[2]=63;sizes[3]=64;sizes[4]=65;sizes[5]=127;sizes[6]=128;sizes[7]=129;sizes[8]=255;sizes[9]=256;
        if(reference_byte(0,7,4096,4096)!=7 || reference_byte(1,7,4097,4096)!=8 ||
           reference_byte(2,7,4096,4096)!=8'h17)$fatal(1,"hand reference vector failed");
        reset_dut();
        for(p=0;p<3;p=p+1)begin
            for(o=0;o<64;o=o+1)for(l=0;l<10;l=l+1)check_case(p,sizes[l],4096+o,4079,32'ha5b6c7d8);
            for(l=1;l<=256;l=l+1)check_case(p,l,4159,4096,7);
            for(i=0;i<7;i=i+1)begin boundary=(64'h1<<((i+1)*8))-1;
                check_case(p,256,boundary,boundary-17,32'hfedcba98);end
            check_case(p,256,64'hffffffffffffff00,64'hfffffffffffffe00,32'hffffffff);
            check_case(p,1,64'hffffffffffffffff,64'hffffffffffffffff,7);
            check_case(p,65,0,0,0);
        end
        invalid_context(0,1,1,0,TAG);invalid_context(0,0,0,0,TAG);invalid_context(0,0,257,0,TAG);
        invalid_context(0,0,1,3,TAG);invalid_context(0,0,1,0,TAG_COUNT);
        invalid_context(64'hffffffffffffffff,0,2,2,TAG);
        $display("PASS pattern source TAG_COUNT=%0d cases=%0d",TAG_COUNT,cases);$finish;
    end
    initial begin #10000000;$fatal(1,"timeout");end
endmodule
