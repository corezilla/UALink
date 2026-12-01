`timescale 1ns/1ps
module ualink_arithmetic_tb;
    parameter integer MODE=0;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,req_valid=0,rsp_ready=0;
    wire req_ready,rsp_valid;
    reg [63:0] dividend=0,divisor=0;
    wire [63:0] quotient,remainder;
    wire divide_by_zero;
    reg [31:0] timeout_us=0,timer_hz=0;
    reg [63:0] remote_span=0;
    reg [15:0] transfer_bytes=0;
    wire [63:0] timeout_ticks,slot_count;
    wire [3:0] reject_code;
    string vectors;
    integer fd,n,cases=0,code,steps;
    reg [63:0] a,b,c,d,expected_q,expected_r;
    generate if(MODE==0)begin
        ualink_udiv64 dut(.clk(clk),.rst(rst),.req_valid(req_valid),.req_ready(req_ready),
            .dividend(dividend),.divisor(divisor),.rsp_valid(rsp_valid),.rsp_ready(rsp_ready),
            .quotient(quotient),.remainder(remainder),.divide_by_zero(divide_by_zero));
    end else begin
        ualink_prepare_arithmetic dut(.clk(clk),.rst(rst),.req_valid(req_valid),.req_ready(req_ready),
            .timeout_us(timeout_us),.timer_hz(timer_hz),.remote_span(remote_span),.transfer_bytes(transfer_bytes),
            .result_valid(rsp_valid),.result_ready(rsp_ready),.timeout_ticks(timeout_ticks),.slot_count(slot_count),.reject_code(reject_code));
    end endgenerate
    initial begin
        if(!$value$plusargs("vectors=%s",vectors))$fatal(1,"missing vectors");
        fd=$fopen(vectors,"r");if(!fd)$fatal(1,"open vectors");
        repeat(2)@(posedge clk);@(negedge clk);rst=0;
        while(!$feof(fd))begin
            if(MODE==0)n=$fscanf(fd,"%h %h %h %h %d\n",a,b,expected_q,expected_r,code);
            else n=$fscanf(fd,"%h %h %h %h %h %h %d\n",a,b,c,d,expected_q,expected_r,code);
            if(n==(MODE==0?5:7))begin
                @(negedge clk);dividend=a;divisor=b;timeout_us=a[31:0];timer_hz=b[31:0];remote_span=c;transfer_bytes=d[15:0];req_valid=1;#1;
                if(!req_ready)$fatal(1,"request not ready");
                @(posedge clk);#1;@(negedge clk);req_valid=0;
                dividend=0;divisor=0;timeout_us=0;timer_hz=0;remote_span=0;transfer_bytes=0;
                steps=0;while(!rsp_valid)begin @(posedge clk);#1;steps=steps+1;
                    if(steps>150)$fatal(1,"arithmetic timeout");end
                repeat(3)begin @(posedge clk);#1;
                    if(!rsp_valid || req_ready)$fatal(1,"unstable result valid");
                    if(MODE==0 && (quotient!==expected_q || remainder!==expected_r || divide_by_zero!=(code!=0)))
                        $fatal(1,"division mismatch %h / %h got q=%h r=%h",a,b,quotient,remainder);
                    if(MODE==1 && (timeout_ticks!==expected_q || slot_count!==expected_r || reject_code!=code))
                        $fatal(1,"prepare mismatch");
                end
                @(negedge clk);rsp_ready=1;@(posedge clk);#1;@(negedge clk);rsp_ready=0;
                if(rsp_valid)$fatal(1,"arithmetic response repeated");cases=cases+1;
            end else if(n!=-1)$fatal(1,"bad vector row");
        end
        $display("PASS arithmetic MODE=%0d cases=%0d",MODE,cases);$finish;
    end
    initial begin #10000000;$fatal(1,"global timeout");end
endmodule
