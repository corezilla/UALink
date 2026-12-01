`timescale 1ns/1ps
module ualink_byte_plan_tb;
    parameter integer WORD_BYTES=64,TAG_COUNT=128;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,req_valid=0,fragment_ready=0;
    wire req_ready,footprint_valid,fragment_valid,fault;
    reg [7:0] req_tag=0;
    reg [63:0] req_address=0;
    reg [15:0] req_length=0;
    wire [63:0] footprint_base,fragment_word_address;
    wire [15:0] footprint_bytes,fragment_logical_offset;
    wire [7:0] fragment_tag,fragment_word_offset,fragment_chunk_bytes;
    wire [WORD_BYTES-1:0] fragment_byte_mask;
    wire fragment_last;
    localparam [7:0] TAG=8'(TAG_COUNT-1);
    integer offset_i,length_i,cases=0;
    ualink_byte_plan #(.WORD_BYTES(WORD_BYTES),.TAG_COUNT(TAG_COUNT)) dut(.*);
    task reset_dut;
        begin
            @(negedge clk);rst=1;req_valid=0;fragment_ready=0;
            @(posedge clk);#1;@(negedge clk);rst=0;
        end
    endtask
    task request(input [63:0] address,input integer length,input [7:0] tag);
        begin
            @(negedge clk);req_address=address;req_length=16'(length);req_tag=tag;req_valid=1;#1;
            if(!req_ready)$fatal(1,"request unexpectedly blocked");
            @(posedge clk);#1;@(negedge clk);req_valid=0;
            req_address=~address;req_length=0;req_tag=~tag; // capture must isolate future inputs
        end
    endtask
    task check_case(input [63:0] address,input integer length);
        reg [63:0] base,word_address,end_address,expected_footprint;
        reg [WORD_BYTES-1:0] mask;
        integer consumed,chunk,first,k,t,wait_i;
        begin
            request(address,length,TAG);
            base=address-address%WORD_BYTES;word_address=base;end_address=address+length-1;
            expected_footprint=end_address-end_address%WORD_BYTES-base+WORD_BYTES;
            consumed=0;
            while(consumed<length)begin
                wait_i=0;
                while(!fragment_valid)begin
                    @(posedge clk);#1;wait_i=wait_i+1;
                    if(fault || wait_i>8)$fatal(1,"no fragment");
                end
                mask=0;chunk=0;first=-1;
                for(k=0;k<WORD_BYTES;k=k+1)begin
                    if(word_address+k>=address && word_address+k-address<length)begin
                        mask[k]=1;chunk=chunk+1;if(first<0)first=k;
                    end
                end
                for(t=0;t<2;t=t+1)begin
                    @(posedge clk);#1;
                    if(!fragment_valid || !footprint_valid || fragment_tag!=TAG ||
                       footprint_base!=base || footprint_bytes!=expected_footprint ||
                       fragment_word_address!=word_address || fragment_logical_offset!=consumed ||
                       fragment_word_offset!=first || fragment_chunk_bytes!=chunk ||
                       fragment_byte_mask!==mask || fragment_last!=(consumed+chunk==length))
                        $fatal(1,"fragment mismatch address=%h len=%0d consumed=%0d",address,length,consumed);
                    if(word_address%WORD_BYTES!=0 || word_address[11:0]+WORD_BYTES>4096)
                        $fatal(1,"unaligned/cross4KiB native word");
                    if(req_ready)$fatal(1,"busy request slot reopened");
                end
                @(negedge clk);fragment_ready=1;@(posedge clk);#1;
                @(negedge clk);fragment_ready=0;
                consumed=consumed+chunk;word_address=word_address+WORD_BYTES;
            end
            if(fragment_valid || footprint_valid || fault || !req_ready)$fatal(1,"slot not retired");
            cases=cases+1;
        end
    endtask
    task assert_fault;
        begin
            repeat(5)begin @(posedge clk);#1;
                if(fragment_valid || footprint_valid)$fatal(1,"illegal request emitted plan");end
            if(!fault || req_ready)$fatal(1,"illegal request not quarantined");
        end
    endtask
    initial begin
        reset_dut();
        for(offset_i=0;offset_i<WORD_BYTES;offset_i=offset_i+1)
            for(length_i=1;length_i<=256;length_i=length_i+1)check_case(64'd4096+offset_i,length_i);
        check_case(4095,256);check_case(64'hffffffffffffffff,1);check_case(64'hffffffffffffff00,256);
        request(0,0,TAG);assert_fault();
        reset_dut();request(0,257,TAG);assert_fault();
        reset_dut();request(64'hffffffffffffffff,2,TAG);assert_fault();
        reset_dut();request(0,1,8'(TAG_COUNT));assert_fault();
        $display("PASS byte plan WORD_BYTES=%0d TAG_COUNT=%0d cases=%0d",WORD_BYTES,TAG_COUNT,cases);$finish;
    end
    initial begin #50000000;$fatal(1,"global timeout");end
endmodule
