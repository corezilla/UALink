`timescale 1ns/1ps
module ma_x3_p0_smoke_tb;
    logic clk = 0;
    logic rst = 1;
    wire [31:0] build_id, heartbeat;
    wire done, failed;
    wire [4:0] first_bad_address;
    ma_x3_smoke dut(.*);
    always #5 clk = ~clk;
    task automatic restart;
        @(negedge clk); rst = 1;
        repeat (2) @(negedge clk);
        if (done || failed || heartbeat != 0) $fatal(1, "reset state");
        rst = 0;
    endtask
    initial begin
        restart();
        if (build_id !== 32'h55414c30) $fatal(1, "build identifier");
        wait (done); @(negedge clk);
        if (failed) $fatal(1, "clean BIST failed");
        // Inspect stored data with an independent arithmetic expression.
        for (int i = 0; i < 32; i++)
            if (dut.mem[i] !== (32'ha55a0000 ^ (i * 33))) $fatal(1, "RAM pattern %0d", i);
        begin
            logic [31:0] before_count;
            before_count = heartbeat;
            repeat (8) @(negedge clk);
            if (heartbeat != before_count + 8 || !done) $fatal(1, "heartbeat/sticky done");
        end
        restart();
        repeat (7) @(negedge clk);
        restart(); // reset while test is in progress
        wait (done); @(negedge clk);
        if (failed) $fatal(1, "mid-test reset recovery");
        restart();
        wait (dut.state == 1 && dut.address == 7);
        @(negedge clk); dut.mem[7] = 32'h0;
        wait (done); @(negedge clk);
        if (!failed || first_bad_address != 7) $fatal(1, "corruption escaped or wrong address");
        restart(); wait (done); @(negedge clk);
        if (failed) $fatal(1, "reset did not clear failure");
        $display("PASS MA-X3 P0 smoke: ID, RAM, heartbeat, reset, injected corruption");
        $finish;
    end
    initial begin #20000; $fatal(1, "timeout"); end
endmodule
