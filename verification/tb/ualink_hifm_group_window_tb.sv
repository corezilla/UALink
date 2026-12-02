`timescale 1ns/1ps
// Test-only MMIO text frontend and memory endpoint around the REAL HIFM window.
module ualink_hifm_group_window_tb;
    reg clk_m=0,rst_m_n=0;
    always #5 clk_m=~clk_m;
    reg awvalid=0,wvalid=0,bready=0,arvalid=0,rready=0;
    reg [11:0] awaddr=0,araddr=0;
    reg [31:0] wdata=0;
    reg [3:0] wstrb=15;
    wire awready,wready,bvalid,arready,rvalid;
    wire [1:0] bresp,rresp;
    wire [31:0] rdata;
    wire req_valid,req_write,rsp_ready;
    wire [15:0] req_group,req_instance;
    wire [31:0] req_offset;
    wire [4:0] req_count;
    wire [511:0] req_data;
    reg req_ready=0,rsp_valid=0;
    reg [3:0] rsp_result=0;
    reg [4:0] rsp_count=0;
    reg [511:0] rsp_data=0;
    fc4_bar_window dut(.*);
    reg [31:0] memory[0:2047];
    reg pending=0,saved_write=0;
    reg [31:0] saved_offset=0;
    reg [4:0] saved_count=0;
    reg [15:0] saved_group=0,saved_instance=0;
    reg [511:0] saved_payload=0;
    integer cycles=0,delay_count=0;
    always @(posedge clk_m)begin
        if(!rst_m_n)begin req_ready<=0;rsp_valid<=0;pending<=0;cycles<=0;end
        else begin
            cycles<=cycles+1;req_ready<=!pending && !rsp_valid && cycles%5==0;
            if(rsp_valid && rsp_ready)rsp_valid<=0;
            if(req_valid && req_ready)begin
                pending<=1;delay_count<=7;saved_write<=req_write;saved_offset<=req_offset;saved_count<=req_count;
                saved_group<=req_group;saved_instance<=req_instance;saved_payload<=req_data;
            end
            if(pending && saved_offset!=32'h1e00)begin
                if(delay_count!=0)delay_count<=delay_count-1;
                else begin
                    pending<=0;rsp_valid<=1;rsp_data<=0;rsp_count<=0;rsp_result<=0;
                    if(saved_group!=16'h2345 || saved_instance!=2 || saved_offset[1:0]!=0 ||
                       saved_count==0 || saved_count>16 || saved_offset+saved_count*4>8192)rsp_result<=3;
                    else if(saved_offset==32'h1d00)rsp_result<=5;
                    else begin
                        rsp_count<=saved_offset==32'h1f00 ? saved_count-1'b1 : saved_count;
                        for(integer j=0;j<16;j=j+1)if(j<saved_count)begin
                            if(saved_write)memory[saved_offset/4+j]<=saved_payload[j*32+:32];
                            else rsp_data[j*32+:32]<=memory[saved_offset/4+j];
                        end
                    end
                end
            end
        end
    end
    task automatic write32(input [31:0] address,input [31:0] value,output bit error);
        @(negedge clk_m);awaddr=address[11:0];wdata=value;awvalid=1;wvalid=1;
        fork
            begin do @(posedge clk_m);while(!awready);@(negedge clk_m);awvalid=0;end
            begin do @(posedge clk_m);while(!wready);@(negedge clk_m);wvalid=0;end
        join
        bready=1;do @(posedge clk_m);while(!bvalid);error=bresp!=0;
        @(negedge clk_m);bready=0;
    endtask
    task automatic read32(input [31:0] address,output [31:0] value,output bit error);
        @(negedge clk_m);araddr=address[11:0];arvalid=1;
        do @(posedge clk_m);while(!arready);
        @(negedge clk_m);arvalid=0;rready=1;
        do @(posedge clk_m);while(!rvalid);value=rdata;error=rresp!=0;
        @(negedge clk_m);rready=0;
    endtask
    reg [7:0] command;
    reg [31:0] address,value;
    integer count;
    bit error;
    initial begin
        for(integer j=0;j<2048;j=j+1)memory[j]=32'hcafe0000^j;
        memory[0]=32'h55415331;memory[1]=32'h00010004;
        memory[14]=32'h01234567;memory[15]=32'h89abcdef;
        memory[28]=8192;memory[29]=64;memory[30]=128;
        repeat(8)@(negedge clk_m);rst_m_n=1;
        forever begin
            count=$fscanf(32'h80000000,"%s %h",command,address);
            if(count!=2)$finish;
            if(command=="W")begin
                count=$fscanf(32'h80000000,"%h",value);
                if(count!=1)$finish;
                write32(address,value,error);
            end else if(command=="R")read32(address,value,error);
            else error=1;
            if(error)$display("ERR AXI");else $display("OK %08h",value);
            $fflush();
        end
    end
endmodule
