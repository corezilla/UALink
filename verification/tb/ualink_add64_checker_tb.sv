`timescale 1ns/1ps
module ualink_add64_checker_tb;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,start_valid=0,refs_quiesced=1,value_valid=0,finish_valid=0,result_ready=0;
    wire start_ready,prepared,value_ready,finish_ready,result_valid,fault;
    reg [63:0] start_initial=0,value_old=0;
    reg [12:0] start_count=0;
    reg [7:0] value_tag=0,value_status=0;
    wire result_bitmap_pass,result_unknown,result_first_tag_valid;
    wire [12:0] result_responses,result_unique,result_missing;
    wire [63:0] result_expected_final,result_first_old;
    wire [2:0] result_first_code;
    wire [7:0] result_first_tag,result_first_status;
    integer counts[0:9];integer i,j,n,loops=0;
    ualink_add64_checker dut(.*);
    task reset_dut;
        begin @(negedge clk);rst=1;start_valid=0;value_valid=0;finish_valid=0;result_ready=0;refs_quiesced=1;
            @(posedge clk);#1;@(negedge clk);rst=0;end
    endtask
    task launch(input [63:0] initial_value,input integer count);
        begin
            @(negedge clk);start_initial=initial_value;start_count=13'(count);start_valid=1;#1;
            if(!start_ready)$fatal(1,"start rejected");
            @(posedge clk);#1;@(negedge clk);start_valid=0;
            start_initial=~initial_value;start_count=0;
        end
    endtask
    task wait_prepared;
        integer cycles;
        begin cycles=0;while(!prepared)begin @(posedge clk);#1;cycles=cycles+1;
            if(cycles>70 || result_valid)$fatal(1,"bitmap initialization failed");end end
    endtask
    task value(input [63:0] old_value,input integer tag,status);
        begin
            @(negedge clk);value_valid=1;value_old=old_value;value_tag=8'(tag);value_status=8'(status);#1;
            while(!value_ready)begin @(negedge clk);#1;end
            @(posedge clk);#1;@(negedge clk);value_valid=0;
        end
    endtask
    task close_audit;
        begin
            @(negedge clk);finish_valid=1;#1;
            while(!finish_ready)begin @(negedge clk);#1;end
            @(posedge clk);#1;@(negedge clk);finish_valid=0;
        end
    endtask
    task result_check(input integer pass,unknown,responses,unique_count,missing,code,tag_valid,
                       input [63:0] expected_final);
        integer cycles;
        begin
            cycles=0;while(!result_valid)begin @(posedge clk);#1;cycles=cycles+1;if(cycles>10)$fatal(1,"no result");end
            repeat(4)begin @(posedge clk);#1;
                if(!result_valid || result_bitmap_pass!=(pass!=0) || result_unknown!=(unknown!=0) ||
                   result_responses!=responses || result_unique!=unique_count || result_missing!=missing ||
                   result_first_code!=code || result_first_tag_valid!=(tag_valid!=0) || result_expected_final!=expected_final)
                    $fatal(1,"audit mismatch pass=%0d got=%0d code=%0d got=%0d unique=%0d",pass,result_bitmap_pass,code,result_first_code,result_unique);
            end
            @(negedge clk);result_ready=1;@(posedge clk);#1;@(negedge clk);result_ready=0;
            if(result_valid)$fatal(1,"result repeated");loops=loops+1;
        end
    endtask
    initial begin
        counts[0]=1;counts[1]=2;counts[2]=63;counts[3]=64;counts[4]=65;
        counts[5]=127;counts[6]=128;counts[7]=129;counts[8]=4095;counts[9]=4096;
        reset_dut();
        for(i=0;i<10;i=i+1)begin
            n=counts[i];launch(64'h1000,n);wait_prepared();
            for(j=n-1;j>=0;j=j-1)value(64'h1000+j,j%128,0); // reversed completion order
            close_audit();result_check(1,0,n,n,0,0,0,64'h1000+n);
        end
        launch(64'h1000,4096);wait_prepared();
        for(j=0;j<4096;j=j+1)value(64'h1000+((j*313+17)%4096),j%128,0);
        close_audit();result_check(1,0,4096,4096,0,0,0,64'h2000);
        launch(64'h1000,4);wait_prepared();value(4096,0,0);value(4097,1,0);value(4097,2,0);value(4099,3,0);
        close_audit();if(result_first_tag!=2 || result_first_old!=4097)$fatal(1,"duplicate first evidence");
        result_check(0,0,4,3,1,1,1,4100);
        launch(4096,4);wait_prepared();value(4095,4,0);value(4100,5,0);value(4096,6,0);value(4097,7,0);
        close_audit();result_check(0,0,4,2,2,2,1,4100);
        launch(4096,1);wait_prepared();value(0,1,3);close_audit();result_check(0,0,1,0,1,3,1,4097);
        launch(4096,1);wait_prepared();value(0,2,5);close_audit();result_check(0,1,1,0,1,3,1,4097);
        launch(4096,4);wait_prepared();value(4096,0,0);value(4097,1,0);value(4098,2,0);
        close_audit();result_check(0,0,3,3,1,5,0,4100);
        launch(0,0);result_check(0,0,0,0,0,6,0,0);
        launch(0,4097);result_check(0,0,0,0,4097,6,0,0);
        launch(64'hffffffffffffffff,1);result_check(0,0,0,0,1,6,0,0);
        launch(4096,1);wait_prepared();
        @(negedge clk);value_old=4096;value_tag=0;value_status=0;value_valid=1;finish_valid=1;#1;
        if(!value_ready || finish_ready)$fatal(1,"finish/value arbitration deadlock");
        @(posedge clk);#1;@(negedge clk);value_valid=0;
        while(!finish_ready)begin @(negedge clk);#1;end
        @(posedge clk);#1;@(negedge clk);finish_valid=0;result_check(1,0,1,1,0,0,0,4097);
        launch(4096,1);wait_prepared();value(4096,0,0);
        while(!prepared)begin @(posedge clk);#1;end
        @(negedge clk);value_valid=1;value_old=4096;value_tag=7;value_status=0;
        @(posedge clk);#1;if(!fault || value_ready)$fatal(1,"extra response accepted");
        @(negedge clk);finish_valid=1;#1;if(!finish_ready)$fatal(1,"extra prevented failed audit close");
        @(posedge clk);#1;@(negedge clk);finish_valid=0;value_valid=0;result_check(0,0,1,1,0,4,1,4097);
        launch(64'h123456789abcdef0,65);wait_prepared();
        for(j=64;j>=0;j=j-1)value(64'h123456789abcdef0+j,j,0);
        close_audit();result_check(1,0,65,65,0,0,0,64'h123456789abcdf31);
        launch(64'hfffffffffffffffe,1);wait_prepared();value(64'hfffffffffffffffe,0,0);
        close_audit();result_check(1,0,1,1,0,0,0,64'hffffffffffffffff);
        launch(4096,3);wait_prepared();value(4096,0,0);value(4096,1,0);value(0,2,5);
        close_audit();if(result_first_tag!=1 || result_first_status!=0)$fatal(1,"UNKNOWN overwrote first failure");
        result_check(0,1,3,1,2,1,1,4099);
        launch(4096,1);wait_prepared();value(4096,0,0);close_audit();
        while(!result_valid)begin @(posedge clk);#1;end
        @(negedge clk);value_valid=1;value_tag=9;value_old=4096;value_status=0;
        @(posedge clk);#1;if(!fault || !result_bitmap_pass || result_first_code!=0)$fatal(1,"late value changed published result");
        @(negedge clk);value_valid=0;result_check(1,0,1,1,0,0,0,4097);
        @(negedge clk);refs_quiesced=0;start_valid=1;start_initial=0;start_count=1;
        repeat(4)begin @(posedge clk);#1;if(start_ready || prepared)$fatal(1,"unquiesced restart");end
        @(negedge clk);start_valid=0;
        $display("PASS ADD64 audit cases=%0d",loops);$finish;
    end
    initial begin #5000000;$fatal(1,"timeout");end
endmodule
