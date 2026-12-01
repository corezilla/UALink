`timescale 1ns/1ps
module ualink_request_collector_tb;
    parameter integer TAG_COUNT=128;
    reg clk=0; always #5 clk=!clk;
    reg rst=1, req_valid=0, w_valid=0, out_req_ready=0, out_w_ready=0;
    wire req_ready,w_ready,out_req_valid,out_w_valid,fault;
    reg [7:0] req_tag=0,w_tag=0;
    reg [15:0] req_op=0,req_length=0,w_beat=0;
    reg [63:0] req_address=0,w_be=0;
    reg [16:0] req_meta=0;
    reg [511:0] w_data=0;
    reg w_last=0,w_error=0;
    wire [7:0] out_tag,out_status;
    wire [15:0] out_op,out_length,out_w_beat;
    wire [63:0] out_address,out_w_be;
    wire [16:0] out_meta;
    wire [511:0] out_w_data;
    wire out_w_last;
    integer len,b,k,nb;
    localparam [7:0] TAG=8'(TAG_COUNT-1);
    ualink_request_collector #(.TAG_COUNT(TAG_COUNT),.META_W(17)) dut(.*);
    function automatic [511:0] payload(input integer beat);
        integer j;
        begin for(j=0;j<64;j=j+1) payload[j*8+:8]=8'(beat*64+j); end
    endfunction
    function automatic [63:0] enables(input integer length,beat);
        integer j;
        begin
            enables=0;
            for(j=0;j<64;j=j+1) if(beat*64+j<length && j%3!=0) enables[j]=1;
        end
    endfunction
    task reset_dut;
        begin
            @(negedge clk); rst=1;req_valid=0;w_valid=0;out_req_ready=0;out_w_ready=0;
            @(posedge clk); #1; @(negedge clk);rst=0;
        end
    endtask
    task header(input integer op,length);
        begin
            @(negedge clk);req_tag=TAG;req_op=16'(op);req_length=16'(length);
            req_address=64'h12340;req_meta=17'h1abcd;req_valid=1;#1;
            if(!req_ready) $fatal(1,"header rejected");
            @(posedge clk);#1;@(negedge clk);req_valid=0;
        end
    endtask
    task input_beat(input integer beat,length,early,missing);
        begin
            @(negedge clk);w_tag=TAG;w_beat=16'(beat);w_data=payload(beat);
            w_be=enables(length,beat);w_last=early!=0 || (beat==(length+63)/64-1 && missing==0);
            w_error=0;w_valid=1;#1;
            if(!w_ready) $fatal(1,"data rejected");
            @(posedge clk);#1;@(negedge clk);w_valid=0;
        end
    endtask
    task output_header(input integer op,length,status);
        integer t;
        begin
            for(t=0;t<3;t=t+1) begin
                @(posedge clk);#1;
                if(!out_req_valid || out_tag!=TAG || out_op!=op || out_length!=length ||
                   out_address!=64'h12340 || out_meta!=17'h1abcd || out_status!=status || out_w_valid)
                    $fatal(1,"header unstable/wrong");
            end
            @(negedge clk);out_req_ready=1;@(posedge clk);#1;
            @(negedge clk);out_req_ready=0;
        end
    endtask
    initial begin
        for(len=1;len<=256;len=len+1) begin
            reset_dut();header(2,len);nb=(len+63)/64;
            for(b=0;b<nb;b=b+1) begin
                if(out_req_valid) $fatal(1,"partial request published");
                input_beat(b,len,0,0);
            end
            output_header(2,len,0);
            for(b=0;b<nb;b=b+1) begin
                repeat(3) begin
                    @(posedge clk);#1;
                    if(!out_w_valid || out_w_beat!=b || out_w_data!==payload(b) ||
                       out_w_be!==enables(len,b) || out_w_last!=(b==nb-1)) $fatal(1,"payload unstable/wrong");
                end
                @(negedge clk);out_w_ready=1;@(posedge clk);#1;
                @(negedge clk);out_w_ready=0;
            end
            if(fault || out_w_valid || out_req_valid) $fatal(1,"request not retired");
            header(1,len);output_header(1,len,0);
            if(out_w_valid || fault) $fatal(1,"READ waited for data");
        end
        reset_dut();header(2,128);input_beat(0,128,1,0);input_beat(1,128,0,0);
        output_header(2,128,1);
        if(out_w_valid || fault) $fatal(1,"early-last request executed");
        header(2,64);input_beat(0,64,0,1);output_header(2,64,1);
        if(out_w_valid || fault) $fatal(1,"missing-last request executed");
        header(2,1);@(negedge clk);w_tag=TAG;w_beat=0;w_be=64'h2;w_last=1;w_valid=1;
        @(posedge clk);#1;@(negedge clk);w_valid=0;output_header(2,1,1);
        reset_dut();header(3,8);@(negedge clk);w_tag=TAG;w_beat=0;w_be=64'hff;w_data=64'h1234;
        w_last=1;w_valid=1;@(posedge clk);#1;@(negedge clk);w_valid=0;
        output_header(3,8,0);
        if(!out_w_valid || out_w_be!=64'hff || out_w_data!=64'h1234) $fatal(1,"atomic operand");
        @(negedge clk);out_w_ready=1;@(posedge clk);#1;
        reset_dut();header(2,128);
        repeat(8) begin @(posedge clk);#1;if(out_req_valid || fault) $fatal(1,"missing beat fabricated completion");end
        @(negedge clk);w_tag=TAG^1;w_valid=1;#1;
        if(w_ready) $fatal(1,"wrong tag consumed");
        @(posedge clk);#1;
        if(!fault || out_req_valid || req_ready) $fatal(1,"wrong tag not quarantined");
        reset_dut();@(negedge clk);req_tag=8'(TAG_COUNT);req_op=1;req_length=8;req_valid=1;#1;
        if(req_ready) $fatal(1,"invalid tag accepted");
        @(posedge clk);#1;if(!fault) $fatal(1,"bad header not faulted");
        // Fault cannot withdraw an already published header.
        reset_dut();header(1,8);@(negedge clk);w_tag=TAG;w_valid=1;
        @(posedge clk);#1;if(!fault || !out_req_valid) $fatal(1,"fault withdrew header");
        @(negedge clk);w_valid=0;out_req_ready=1;@(posedge clk);#1;
        if(out_req_valid || !fault) $fatal(1,"faulted output repeated");
        reset_dut();header(2,64);@(negedge clk);w_tag=TAG;w_beat=0;w_be=~64'b0;
        w_last=1;w_error=1;w_valid=1;@(posedge clk);#1;@(negedge clk);w_valid=0;
        output_header(2,64,1);if(out_w_valid)$fatal(1,"w_error executed");
        reset_dut();header(2,64);@(negedge clk);w_tag=TAG;w_beat=7;w_be=~64'b0;
        w_last=1;w_error=0;w_valid=1;@(posedge clk);#1;@(negedge clk);w_valid=0;
        output_header(2,64,1);if(out_w_valid)$fatal(1,"wrong beat executed");
        reset_dut();header(3,8);@(negedge clk);w_tag=TAG;w_beat=0;w_be=64'h7f;
        w_last=1;w_valid=1;@(posedge clk);#1;@(negedge clk);w_valid=0;
        output_header(3,8,1);if(out_w_valid)$fatal(1,"bad atomic BE executed");
        reset_dut();header(2,128);input_beat(0,128,0,0);input_beat(1,128,0,0);
        output_header(2,128,0);@(negedge clk);w_valid=1;
        @(posedge clk);#1;
        if(!fault || !out_w_valid || out_w_data!==payload(0))$fatal(1,"fault withdrew held data");
        @(negedge clk);w_valid=0;
        for(b=0;b<2;b=b+1)begin
            repeat(3)begin @(posedge clk);#1;
                if(!out_w_valid || out_w_data!==payload(b) || out_w_beat!=b)$fatal(1,"fault changed data");end
            @(negedge clk);out_w_ready=1;@(posedge clk);#1;@(negedge clk);out_w_ready=0;
        end
        if(out_w_valid || req_ready || !fault)$fatal(1,"faulted data repeated/reused");
        $display("PASS request collector lengths=256 TAG_COUNT=%0d",TAG_COUNT);$finish;
    end
    initial begin #1000000;$fatal(1,"timeout");end
endmodule
