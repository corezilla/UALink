`timescale 1ns/1ps
module ualink_resource_ledger_tb;
    parameter integer CAPACITY = 4;
    localparam integer W = (CAPACITY <= 1) ? 1 : $clog2(CAPACITY + 1);
    reg clk = 0;
    always #5 clk = !clk;
    reg rst = 1, valid = 0;
    wire ready, applied, fault;
    reg [W-1:0] grant_new = 0, reserve_local = 0, arrival = 0;
    reg [W-1:0] commit_local = 0, cancel_local = 0, release_occupied = 0;
    wire [W-1:0] f, g, l, o;
    integer fd, n, cases = 0;
    integer fi, gi, li, oi, ge, re, ae, ce, xe, de, fn, gn, ln, on;
    string vectors;
    ualink_resource_ledger #(.CAPACITY(CAPACITY)) dut (
        .clk(clk), .rst(rst), .event_valid(valid), .event_ready(ready),
        .grant_new(grant_new), .reserve_local(reserve_local), .arrival(arrival),
        .commit_local(commit_local), .cancel_local(cancel_local),
        .release_occupied(release_occupied), .free_unpromised(f),
        .granted_unspent(g), .local_reserved(l), .occupied(o),
        .applied(applied), .fault(fault)
    );
    task reset_pool;
        begin
            @(negedge clk); rst = 1; valid = 0;
            @(posedge clk); #1;
            if (f != CAPACITY || g != 0 || l != 0 || o != 0 || fault || applied)
                $fatal(1, "reset mismatch");
            @(negedge clk); rst = 0;
        end
    endtask
    task apply_event(input integer a, b, c, d, e, h);
        begin
            @(negedge clk);
            grant_new = a; reserve_local = b; arrival = c;
            commit_local = d; cancel_local = e; release_occupied = h;
            valid = 1; #1;
            if (!ready) $fatal(1, "legal event rejected case=%0d", cases);
            @(posedge clk); #1;
            if (!applied || fault) $fatal(1, "legal event not applied");
            @(negedge clk); valid = 0;
        end
    endtask
    task reject_event(input integer a, b, c, d, e, h);
        integer old_f, old_g, old_l, old_o;
        begin
            old_f=f; old_g=g; old_l=l; old_o=o;
            @(negedge clk);
            grant_new=a; reserve_local=b; arrival=c;
            commit_local=d; cancel_local=e; release_occupied=h; valid=1; #1;
            if (ready) $fatal(1, "illegal bundle accepted");
            @(posedge clk); #1;
            if (!fault || applied || f!=old_f || g!=old_g || l!=old_l || o!=old_o)
                $fatal(1, "illegal bundle changed ledger");
            @(negedge clk); valid=0;
        end
    endtask
    initial begin
        if (!$value$plusargs("vectors=%s", vectors)) $fatal(1, "missing vectors");
        fd = $fopen(vectors, "r");
        if (!fd) $fatal(1, "cannot open vectors");
        while (!$feof(fd)) begin
            n = $fscanf(fd, "%d %d %d %d %d %d %d %d %d %d %d %d %d %d\n",
                        fi,gi,li,oi,ge,re,ae,ce,xe,de,fn,gn,ln,on);
            if (n == 14) begin
                reset_pool();
                apply_event(gi, li+oi, 0, 0, 0, 0);
                apply_event(0, 0, 0, oi, 0, 0);
                if (f != fi || g != gi || l != li || o != oi)
                    $fatal(1, "precondition mismatch");
                apply_event(ge,re,ae,ce,xe,de);
                if (f != fn || g != gn || l != ln || o != on)
                    $fatal(1, "event mismatch case=%0d", cases);
                cases = cases + 1;
            end else if (n != -1) $fatal(1, "malformed vector row");
        end
        $fclose(fd);
        // Newly granted credits cannot be spent in the same old-state event.
        reset_pool();
        @(negedge clk); grant_new = 1; reserve_local = 0; arrival = 1;
        commit_local = 0; cancel_local = 0; release_occupied = 0; valid = 1; #1;
        if (ready) $fatal(1, "same-cycle new grant borrowed");
        @(posedge clk); #1;
        if (!fault || applied || f != CAPACITY || g || l || o)
            $fatal(1, "illegal event changed state");
        @(negedge clk); grant_new = 0; arrival = 0;
        @(posedge clk); #1;
        if (!fault || ready || applied || f != CAPACITY) $fatal(1, "fault not sticky");
        reset_pool();
        // Both actors individually see free capacity, but cannot each spend it.
        @(negedge clk); grant_new = CAPACITY; reserve_local = 1;
        arrival = 0; commit_local = 0; cancel_local = 0; release_occupied = 0; valid = 1; #1;
        if (ready) $fatal(1, "double allocation accepted");
        @(posedge clk); #1;
        if (!fault || applied || f != CAPACITY) $fatal(1, "double allocation not rejected");
        reset_pool();
        apply_event(0, 1, 0, 0, 0, 0);
        reject_event(0, 0, 0, 1, 1, 0); // shared old reservation cannot be spent twice
        reset_pool();
        reject_event(0, 0, 0, 0, 0, 1); // no occupied entry exists to release
        reset_pool();
        apply_event(CAPACITY, 0, 0, 0, 0, 0);
        apply_event(0, 0, CAPACITY, 0, 0, 0);
        reject_event(1, 0, 0, 0, 0, CAPACITY); // same-cycle release is not free yet
        reset_pool();
        @(negedge clk); grant_new=CAPACITY; reserve_local=1; valid=0;
        @(posedge clk); #1;
        if (fault || applied || f!=CAPACITY) $fatal(1, "invalid idle fields applied");
        $display("PASS capacity=%0d cases=%0d plus illegal/sticky-fault cases", CAPACITY, cases);
        $finish;
    end
endmodule
