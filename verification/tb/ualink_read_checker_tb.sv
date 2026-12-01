`timescale 1ns/1ps
module ualink_read_checker_tb;
    parameter integer TAG_COUNT=128;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,ctx_valid=0,ctx_verify=0,expected_valid=0,r_valid=0,result_ready=0;
    wire ctx_ready,prepared,expected_ready,r_ready,result_valid,fault;
    reg [7:0] ctx_tag=0,r_tag=0,r_status=0;
    reg [63:0] ctx_address=0;
    reg [15:0] ctx_length=0,expected_beat=0,r_beat=0;
    reg [511:0] expected_data=0,r_data=0;
    reg expected_last=0,r_last=0,r_error=0;
    wire [7:0] result_tag,result_response_status;
    wire result_completion_ok,result_verification_performed,result_mismatch,result_compare_values_valid;
    wire [15:0] result_verified_bytes;
    wire [63:0] result_first_error_address,result_expected_low64,result_actual_low64;
    localparam [7:0] TAG=8'(TAG_COUNT-1);
    integer length_i,offset_i,b,n,loops=0;
    reg [63:0] ew,aw;
    ualink_read_checker #(.TAG_COUNT(TAG_COUNT)) dut(.*);
    function automatic [7:0] reference_byte(input integer index);
        reference_byte=8'(index*7+3);
    endfunction
    function automatic [511:0] reference_word(input integer beat);
        integer k;
        begin for(k=0;k<64;k=k+1)reference_word[k*8+:8]=reference_byte(beat*64+k);end
    endfunction
    function automatic [511:0] actual_word(input integer beat,length,bad0,bad1);
        integer k,pos;reg [7:0] value;
        begin
            for(k=0;k<64;k=k+1)begin
                pos=beat*64+k;value=reference_byte(pos);
                if(pos>=length)value=value^8'h55; // ignored tail must not contribute mismatch
                if(pos==bad0 || pos==bad1)value=value^8'h80;
                actual_word[k*8+:8]=value;
            end
        end
    endfunction
    task reset_dut;
        begin
            @(negedge clk);rst=1;ctx_valid=0;expected_valid=0;r_valid=0;result_ready=0;
            @(posedge clk);#1;@(negedge clk);rst=0;
        end
    endtask
    task install(input integer length,verify);
        begin
            @(negedge clk);ctx_tag=TAG;ctx_address=64'h1000;ctx_length=16'(length);ctx_verify=verify!=0;
            ctx_valid=1;r_tag=TAG^1;#1;
            if(!ctx_ready)$fatal(1,"context rejected");
            @(posedge clk);#1;@(negedge clk);ctx_valid=0;
        end
    endtask
    task load_expected(input integer length);
        integer j,nb;
        begin
            nb=(length+63)/64;
            for(j=0;j<nb;j=j+1)begin
                @(negedge clk);expected_valid=1;expected_beat=16'(j);
                expected_data=reference_word(j);expected_last=j==nb-1;#1;
                if(!expected_ready)$fatal(1,"expected rejected");
                if(prepared)$fatal(1,"prepared before expected complete");
                @(posedge clk);#1;@(negedge clk);expected_valid=0;
            end
            if(!prepared)$fatal(1,"prepared depends on response fields");
        end
    endtask
    task send_beat(input integer beat,length,bad0,bad1,status);
        begin
            @(negedge clk);r_valid=1;r_tag=TAG;r_status=8'(status);r_error=status!=0;
            r_beat=16'(beat);r_data=actual_word(beat,length,bad0,bad1);
            r_last=status!=0 || beat==(length+63)/64-1;#1;
            while(!r_ready)begin @(negedge clk);#1;if(fault)$fatal(1,"legal response fault");end
            @(posedge clk);#1;@(negedge clk);r_valid=0;
        end
    endtask
    task await_result;
        integer timeout_i;
        begin
            timeout_i=0;
            while(!result_valid)begin
                @(posedge clk);#1;timeout_i=timeout_i+1;
                if(timeout_i>64 || fault)$fatal(1,"no result/fault");
            end
        end
    endtask
    task consume_result;
        begin @(negedge clk);result_ready=1;@(posedge clk);#1;
            @(negedge clk);result_ready=0;if(result_valid)$fatal(1,"result repeated");end
    endtask
    task check_case(input integer length,verify,bad0,bad1,status);
        integer j,nb,first,t;reg mismatch;reg [63:0] expected_window,actual_window;
        begin
            install(length,verify);if(verify!=0)load_expected(length);
            nb=status!=0?1:(length+63)/64;
            for(j=0;j<nb;j=j+1)begin
                if(result_valid)$fatal(1,"partial result");send_beat(j,length,bad0,bad1,status);
            end
            await_result();
            first=bad0<0?bad1:(bad1<0?bad0:(bad0<bad1?bad0:bad1));
            mismatch=verify!=0 && status==0 && first>=0 && first<length;
            expected_window=0;actual_window=0;
            if(mismatch)for(j=0;j<8;j=j+1)if(first+j<length)begin
                expected_window[j*8+:8]=reference_byte(first+j);
                actual_window[j*8+:8]=reference_byte(first+j)^((first+j==bad0 || first+j==bad1)?8'h80:8'h0);
            end
            for(t=0;t<4;t=t+1)begin
                @(posedge clk);#1;
                if(!result_valid || result_tag!=TAG || result_response_status!=status ||
                   result_completion_ok!=(status==0 && !mismatch) ||
                   result_verification_performed!=(verify!=0 && status==0) ||
                   result_verified_bytes!=((verify!=0 && status==0)?length:0) ||
                   result_mismatch!=mismatch || result_compare_values_valid!=mismatch)
                    $fatal(1,"result flags mismatch length=%0d first=%0d",length,first);
                if(result_first_error_address!=(mismatch?64'h1000+first:0) ||
                   result_expected_low64!==expected_window || result_actual_low64!==actual_window)
                    $fatal(1,"first error/window mismatch length=%0d first=%0d",length,first);
            end
            consume_result();loops=loops+1;
        end
    endtask
    initial begin
        reset_dut();
        for(length_i=1;length_i<=256;length_i=length_i+1)begin
            check_case(length_i,1,-1,-1,0);
            check_case(length_i,1,length_i-1,-1,0); // all short-tail lengths, including address offset 255
        end
        for(offset_i=0;offset_i<256;offset_i=offset_i+1)
            check_case(256,1,offset_i,255,0); // every byte/group; second error must not change first
        check_case(128,1,65,63,0); // lowest offset wins, independent of supplied error ordering
        check_case(65,0,0,64,0); // no expected data; completion-only, zero verified bytes
        check_case(128,1,-1,-1,4); // terminal target error has no payload verification
        reset_dut();install(8,1);load_expected(8);
        repeat(8)begin @(posedge clk);#1;if(result_valid || fault)$fatal(1,"missing response fabricated result");end
        @(negedge clk);r_tag=TAG^1;r_valid=1;r_status=0;r_error=0;r_beat=0;r_last=1;#1;
        if(r_ready)$fatal(1,"wrong tag accepted");
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"wrong tag not quarantined");
        reset_dut();install(128,1);@(negedge clk);expected_valid=1;expected_beat=0;expected_last=1;
        @(posedge clk);#1;if(!fault || prepared || result_valid)$fatal(1,"bad expected boundary accepted");
        reset_dut();install(128,1);load_expected(128);
        @(negedge clk);r_tag=TAG;r_valid=1;r_status=0;r_error=0;r_beat=0;r_last=1;
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"truncated response accepted");
        reset_dut();install(8,0);send_beat(0,8,-1,-1,0);await_result();
        @(negedge clk);r_valid=1;r_tag=TAG;r_beat=0;r_last=1;r_status=0;r_error=0;
        @(posedge clk);#1;if(!fault || !result_valid || !result_completion_ok)$fatal(1,"duplicate withdrew result");
        @(negedge clk);r_valid=0;consume_result();if(ctx_ready || !fault)$fatal(1,"fault reused context");
        reset_dut();@(negedge clk);ctx_tag=TAG;ctx_address=64'hffffffffffffffff;ctx_length=2;ctx_valid=1;#1;
        if(ctx_ready)$fatal(1,"overflow context accepted");
        @(posedge clk);#1;if(!fault)$fatal(1,"overflow not faulted");
        reset_dut();install(8,0);@(negedge clk);r_tag=TAG;r_status=6;r_error=1;r_beat=0;r_last=1;r_valid=1;
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"unknown status accepted");
        reset_dut();install(8,0);@(negedge clk);r_tag=TAG;r_status=0;r_error=1;r_beat=0;r_last=1;r_valid=1;
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"contradictory error accepted");
        reset_dut();install(8,0);@(negedge clk);r_tag=TAG;r_status=0;r_error=0;r_beat=1;r_last=1;r_valid=1;
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"wrong beat accepted");
        reset_dut();install(8,0);@(negedge clk);r_tag=TAG;r_status=0;r_error=0;r_beat=0;r_last=0;r_valid=1;
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"missing last accepted");
        reset_dut();install(128,0);send_beat(0,128,-1,-1,0);
        while(!r_ready)begin @(negedge clk);r_tag=TAG;r_status=0;r_error=0;r_beat=1;r_last=1;#1;end
        @(negedge clk);r_tag=TAG;r_status=4;r_error=1;r_beat=0;r_last=1;r_valid=1;
        @(posedge clk);#1;if(!fault || result_valid)$fatal(1,"late error after prefix accepted");
        reset_dut();@(negedge clk);ctx_tag=TAG;ctx_address=64'hffffffffffffffff;ctx_length=1;ctx_verify=0;ctx_valid=1;#1;
        if(!ctx_ready)$fatal(1,"last legal address rejected");
        @(posedge clk);#1;@(negedge clk);ctx_valid=0;send_beat(0,1,-1,-1,0);await_result();
        if(!result_completion_ok || result_verified_bytes!=0)$fatal(1,"last address result");consume_result();
        reset_dut();@(negedge clk);ctx_tag=8'(TAG_COUNT);ctx_address=0;ctx_length=1;ctx_valid=1;#1;
        if(ctx_ready)$fatal(1,"out of range tag accepted");
        @(posedge clk);#1;if(!fault)$fatal(1,"bad context tag not faulted");
        $display("PASS read checker TAG_COUNT=%0d cases=%0d",TAG_COUNT,loops);$finish;
    end
    initial begin #5000000;$fatal(1,"global timeout");end
endmodule
