`timescale 1ns/1ps
module ualink_watchdog_tb;
    reg clk=0;always #5 clk=!clk;
    reg rst=1,timer_valid=1,arm_valid=0,acknowledge=0;
    reg [63:0] now_tick=0,threshold_ticks=0;
    wire arm_ready,active,expired,fault;
    wire [2:0] first_error;
    ualink_watchdog dut(.*);
    task arm(input [63:0] tick,threshold);
        begin @(negedge clk);now_tick=tick;threshold_ticks=threshold;arm_valid=1;#1;
            if(!arm_ready)$fatal(1,"arm blocked");@(posedge clk);#1;@(negedge clk);arm_valid=0;threshold_ticks=0;end
    endtask
    task ack;
        begin @(negedge clk);acknowledge=1;@(posedge clk);#1;@(negedge clk);acknowledge=0;end
    endtask
    task tick(input [63:0] current_tick);
        begin @(negedge clk);now_tick=current_tick;@(posedge clk);#1;end
    endtask
    initial begin
        repeat(2)@(posedge clk);@(negedge clk);rst=0;
        arm(100,7);tick(106);if(!active || expired || fault)$fatal(1,"expired early");
        tick(107);if(active || !expired || fault)$fatal(1,"did not expire at threshold");
        repeat(3)begin @(posedge clk);#1;if(!expired || arm_ready)$fatal(1,"expired not held");end
        ack();arm(64'hfffffffffffffffc,7);tick(2);if(!active || expired)$fatal(1,"wrap early");
        tick(3);if(active || !expired || fault)$fatal(1,"wrap threshold");ack();
        arm(0,0);if(!fault || active || first_error!=1)$fatal(1,"zero threshold accepted");ack();
        arm(0,64'h8000000000000000);if(!fault || first_error!=1)$fatal(1,"ambiguous threshold");ack();
        arm(0,10);tick(64'h8000000000000000);if(!fault || active || !expired || first_error!=2)$fatal(1,"tick ambiguity ignored");ack();
        timer_valid=0;arm(0,10);if(!fault || active || first_error!=3)$fatal(1,"invalid timer arm");ack();timer_valid=1;
        arm(0,10);@(negedge clk);timer_valid=0;@(posedge clk);#1;
        if(!fault || !expired || active || first_error!=3)$fatal(1,"lost timer ignored");ack();timer_valid=1;
        arm(20,10);ack();if(!active || !fault || first_error!=4)$fatal(1,"ack cancelled active episode");
        tick(29);if(!active || expired)$fatal(1,"busy ack changed deadline");
        tick(30);if(active || !expired)$fatal(1,"deadline lost");ack();
        arm(1000,2);repeat(5)begin @(posedge clk);#1;if(!active || expired)$fatal(1,"invented progress from stalled tick");end
        tick(1002);if(active || !expired)$fatal(1,"stalled tick resume");
        ack();arm(2000,5);
        @(negedge clk);threshold_ticks=100;arm_valid=1;
        tick(2004);if(!active || expired || arm_ready)$fatal(1,"queued arm changed old episode");
        tick(2005);if(active || !expired || arm_ready)$fatal(1,"old deadline not preserved");
        ack();@(posedge clk);#1;
        if(!active || expired)$fatal(1,"queued episode not accepted after ack");
        @(negedge clk);arm_valid=0;
        tick(2104);if(!active || expired)$fatal(1,"new episode early expiry");
        tick(2105);if(active || !expired || fault)$fatal(1,"new episode deadline");
        $display("PASS watchdog");$finish;
    end
    initial begin #100000;$fatal(1,"timeout");end
endmodule
