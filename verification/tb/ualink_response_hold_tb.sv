`timescale 1ns/1ps
module ualink_response_hold_tb;
    parameter integer TAG_COUNT=128;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,expect_valid=0,r_valid=0,wrsp_valid=0,out_r_ready=0,out_wrsp_ready=0;
    wire expect_ready,r_ready,wrsp_ready,out_r_valid,out_wrsp_valid,fault;
    reg [7:0] expect_tag=0,r_tag=0,r_status=0,wrsp_tag=0,wrsp_status=0;
    reg [15:0] expect_op=0,expect_length=0,r_beat=0;
    reg [16:0] expect_meta=0;
    reg [511:0] r_data=0;
    reg r_last=0,r_error=0;
    wire [7:0] out_tag,out_status;
    wire [16:0] out_meta;
    wire [15:0] out_beat;
    wire [511:0] out_data;
    wire out_last,out_error;
    integer len,b,nb;
    localparam [7:0] TAG=8'(TAG_COUNT-1);
    ualink_response_hold #(.TAG_COUNT(TAG_COUNT),.META_W(17)) dut(.*);
    function automatic [511:0] payload(input integer beat);
        integer j;
        begin for(j=0;j<64;j=j+1)payload[j*8+:8]=8'(255-beat*64-j);end
    endfunction
    task reset_dut;
        begin
            @(negedge clk);rst=1;expect_valid=0;r_valid=0;wrsp_valid=0;out_r_ready=0;out_wrsp_ready=0;
            @(posedge clk);#1;@(negedge clk);rst=0;
        end
    endtask
    task install_context(input integer op,length);
        begin
            @(negedge clk);expect_tag=TAG;expect_op=16'(op);expect_length=16'(length);
            expect_meta=17'h1beef;expect_valid=1;#1;
            if(!expect_ready)$fatal(1,"expect rejected");
            @(posedge clk);#1;@(negedge clk);expect_valid=0;
        end
    endtask
    task response_beat(input integer beat,length,status);
        begin
            @(negedge clk);r_tag=TAG;r_beat=16'(beat);r_status=8'(status);r_error=status!=0;
            r_last=status!=0 || beat==(length+63)/64-1;r_data=payload(beat);r_valid=1;#1;
            if(!r_ready)$fatal(1,"response rejected");
            @(posedge clk);#1;@(negedge clk);r_valid=0;
        end
    endtask
    task consume(input integer length,status);
        integer j,t,n;
        begin
            n=status!=0?1:(length+63)/64;
            for(j=0;j<n;j=j+1) begin
                for(t=0;t<3;t=t+1)begin
                    @(posedge clk);#1;
                    if(!out_r_valid || out_wrsp_valid || out_tag!=TAG || out_meta!=17'h1beef ||
                       out_beat!=j || out_status!=status || out_error!=(status!=0) || out_last!=(j==n-1))
                        $fatal(1,"response fields unstable");
                    if(status==0 && out_data!==payload(j))$fatal(1,"response data wrong");
                    if(status!=0 && out_data!==512'b0)$fatal(1,"error leaked stale payload");
                end
                @(negedge clk);out_r_ready=1;@(posedge clk);#1;@(negedge clk);out_r_ready=0;
            end
        end
    endtask
    initial begin
        for(len=1;len<=256;len=len+1)begin
            reset_dut();install_context(1,len);nb=(len+63)/64;
            for(b=0;b<nb;b=b+1)begin
                if(out_r_valid)$fatal(1,"partial response published");
                response_beat(b,len,0);
            end
            consume(len,0);if(out_r_valid || fault)$fatal(1,"response not retired");
        end
        reset_dut();install_context(3,8);response_beat(0,8,0);consume(8,0);
        install_context(1,256);response_beat(0,256,4);consume(256,4);
        install_context(2,64);@(negedge clk);wrsp_tag=TAG;wrsp_status=3;wrsp_valid=1;#1;
        if(!wrsp_ready)$fatal(1,"wrsp rejected");
        @(posedge clk);#1;@(negedge clk);wrsp_valid=0;
        repeat(3)begin @(posedge clk);#1;
            if(!out_wrsp_valid || out_r_valid || out_status!=3 || out_tag!=TAG)$fatal(1,"wrsp unstable");end
        @(negedge clk);out_wrsp_ready=1;@(posedge clk);#1;
        if(out_wrsp_valid)$fatal(1,"wrsp repeated");
        reset_dut();install_context(1,128);response_beat(0,128,0);
        @(negedge clk);r_tag=TAG;r_status=4;r_error=1;r_beat=0;r_last=1;r_valid=1;#1;
        if(r_ready)$fatal(1,"late error accepted after success prefix");
        @(posedge clk);#1;if(!fault || out_r_valid)$fatal(1,"late error published partial success");
        reset_dut();install_context(1,64);@(negedge clk);r_tag=TAG^1;r_status=0;r_error=0;r_beat=0;r_last=1;r_valid=1;#1;
        if(r_ready)$fatal(1,"wrong response tag consumed");
        @(posedge clk);#1;if(!fault || out_r_valid)$fatal(1,"wrong tag not isolated");
        reset_dut();install_context(1,128);@(negedge clk);r_tag=TAG;r_status=0;r_error=0;r_beat=0;r_last=1;r_valid=1;
        @(posedge clk);#1;if(!fault || out_r_valid)$fatal(1,"truncated response not isolated");
        reset_dut();install_context(1,8);response_beat(0,8,0);
        // A duplicate arrives while the original complete response is held.
        @(negedge clk);r_valid=1;r_tag=TAG;r_status=0;r_error=0;r_beat=0;r_last=1;
        @(posedge clk);#1;if(!fault || !out_r_valid)$fatal(1,"duplicate withdrew held response");
        @(negedge clk);r_valid=0;out_r_ready=1;@(posedge clk);#1;
        if(out_r_valid || expect_ready || !fault)$fatal(1,"faulted response repeated/reused");
        reset_dut();install_context(1,8);@(negedge clk);wrsp_tag=TAG;wrsp_status=0;wrsp_valid=1;
        @(posedge clk);#1;if(!fault || out_wrsp_valid)$fatal(1,"wrong response channel");
        reset_dut();install_context(1,8);@(negedge clk);r_tag=TAG;r_status=0;r_error=1;
        r_beat=0;r_last=1;r_valid=1;@(posedge clk);#1;
        if(!fault || out_r_valid)$fatal(1,"contradictory error accepted");
        reset_dut();install_context(1,8);@(negedge clk);r_tag=TAG;r_status=6;r_error=1;
        r_beat=0;r_last=1;r_valid=1;@(posedge clk);#1;
        if(!fault || out_r_valid)$fatal(1,"unknown status accepted");
        reset_dut();install_context(1,8);@(negedge clk);r_tag=TAG;r_status=0;r_error=0;
        r_beat=0;r_last=0;r_valid=1;@(posedge clk);#1;
        if(!fault || out_r_valid)$fatal(1,"missing final last accepted");
        reset_dut();install_context(2,8);@(negedge clk);wrsp_tag=TAG;wrsp_status=0;
        wrsp_valid=1;r_valid=1;r_tag=TAG;r_status=0;r_error=0;r_beat=0;r_last=1;#1;
        if(wrsp_ready || r_ready)$fatal(1,"two response channels accepted for same context");
        @(posedge clk);#1;if(!fault || out_wrsp_valid || out_r_valid)$fatal(1,"dual response not quarantined");
        $display("PASS response hold lengths=256 TAG_COUNT=%0d",TAG_COUNT);$finish;
    end
    initial begin #1000000;$fatal(1,"timeout");end
endmodule
