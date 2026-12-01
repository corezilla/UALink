`timescale 1ns/1ps
// Interface stimulus only. This is not an AMD MRMAC behavioral replacement.
module ualink_mrmac_debug_datapath_case #(parameter integer SLOTS=16)(output reg done=0);
    reg arst=1,app_clk=0,mac_tx_clk=0,mac_rx_clk=0;
    always #1.667 app_clk=~app_clk;
    always #1.280 mac_tx_clk=~mac_tx_clk;
    always #1.310 mac_rx_clk=~mac_rx_clk;
    reg app_tx_valid=0,app_tx_last=0,app_rx_ready=0,mac_tx_ready=0;
    reg [383:0] app_tx_data=0,mac_rx_data=0;
    reg [47:0] app_tx_keep=0;
    reg [65:0] mac_rx_keep_user=0;
    reg mac_rx_valid=0,mac_rx_last=0;
    wire app_tx_ready,app_rx_valid,app_rx_last,mac_tx_valid,mac_tx_last;
    wire [383:0] app_rx_data,mac_tx_data;
    wire [47:0] app_rx_keep;
    wire [65:0] mac_tx_keep_user;
    wire tx_app_active,tx_mac_active,rx_mac_active,rx_app_active;
    wire tx_app_fault,tx_mac_fault,rx_mac_fault,rx_app_fault;
    wire [31:0] tx_published,tx_dropped,tx_bad,tx_delivered;
    wire [31:0] rx_published,rx_dropped,rx_bad,rx_no_slot,rx_resync,rx_delivered;
    ualink_mrmac_debug_datapath #(.SLOT_COUNT(SLOTS)) dut(.*);
    integer tx_ids[0:255],tx_lens[0:255],rx_ids[0:255],rx_lens[0:255];
    integer th=0,tt=0,rh=0,rt=0,toff=0,roff=0;
    reg tx_held=0,rx_held=0;
    reg [450:0] tx_previous;
    reg [432:0] rx_previous;
    function automatic [7:0] pattern(input integer id,input integer pos);
        case(pos%8)
            0:pattern=8'(id);1:pattern=8'(id>>8);2:pattern=8'(id>>16);3:pattern=8'(id>>24);
            4:pattern=8'(pos>>3);5:pattern=~8'(pos>>3);6:pattern=8'(id^(pos>>3));7:pattern=8'(id+pos*13);
        endcase
    endfunction
    always @(posedge mac_tx_clk or posedge arst)begin
        if(arst)begin th=0;toff=0;tx_held=0;end
        else begin
            if(tx_held && (!mac_tx_valid || {mac_tx_data,mac_tx_keep_user,mac_tx_last}!==tx_previous))$fatal(1,"TX stall violation");
            tx_held=mac_tx_valid && !mac_tx_ready;tx_previous={mac_tx_data,mac_tx_keep_user,mac_tx_last};
            if(mac_tx_valid && mac_tx_ready)begin
                if(th>=tt)$fatal(1,"unexpected TX");
                for(integer k=0;k<48;k=k+1)begin
                    if(mac_tx_keep_user[(k/8)*11+k%8] !== (toff+k<tx_lens[th]))$fatal(1,"TX keep");
                    if(toff+k<tx_lens[th] && mac_tx_data[k*8+:8]!==pattern(tx_ids[th],toff+k))$fatal(1,"TX data");
                end
                for(integer j=0;j<6;j=j+1)if(mac_tx_keep_user[j*11+8+:3]!==0)$fatal(1,"TX metadata");
                if(mac_tx_last!==(toff+48>=tx_lens[th]))$fatal(1,"TX boundary");
                if(mac_tx_last)begin th=th+1;toff=0;end else toff=toff+48;
            end
        end
    end
    always @(posedge app_clk or posedge arst)begin
        if(arst)begin rh=0;roff=0;rx_held=0;end
        else begin
            if(rx_held && (!app_rx_valid || {app_rx_data,app_rx_keep,app_rx_last}!==rx_previous))$fatal(1,"RX stall violation");
            rx_held=app_rx_valid && !app_rx_ready;rx_previous={app_rx_data,app_rx_keep,app_rx_last};
            if(app_rx_valid && app_rx_ready)begin
                if(rh>=rt)$fatal(1,"unexpected RX");
                for(integer k=0;k<48;k=k+1)begin
                    if(app_rx_keep[k] !== (roff+k<rx_lens[rh]))$fatal(1,"RX keep");
                    if(roff+k<rx_lens[rh] && app_rx_data[k*8+:8]!==pattern(rx_ids[rh],roff+k))$fatal(1,"RX data");
                end
                if(app_rx_last!==(roff+48>=rx_lens[rh]))$fatal(1,"RX boundary");
                if(app_rx_last)begin rh=rh+1;roff=0;end else roff=roff+48;
            end
            if(tx_app_fault || tx_mac_fault || rx_mac_fault || rx_app_fault)$fatal(1,"internal fault");
        end
    end
    task automatic reset_all;
        @(negedge app_clk);arst=1;app_tx_valid=0;mac_rx_valid=0;tt=0;rt=0;
        mac_tx_ready=0;app_rx_ready=0;
        repeat(30)@(negedge app_clk);arst=0;
        wait(tx_app_active && tx_mac_active && rx_mac_active && rx_app_active);
        repeat(10)@(negedge app_clk);
    endtask
    task automatic send_tx(input integer id,input integer len,input bit expect_good=1);
        if(expect_good)begin tx_ids[tt]=id;tx_lens[tt]=len;tt=tt+1;end
        for(integer p=0;p<len;p=p+48)begin
            @(negedge app_clk);app_tx_valid=1;app_tx_last=(p+48>=len);
            for(integer k=0;k<48;k=k+1)begin app_tx_data[k*8+:8]=pattern(id,p+k);app_tx_keep[k]=(p+k<len);end
            do @(posedge app_clk);while(!app_tx_ready);
        end
        @(negedge app_clk);app_tx_valid=0;app_tx_last=0;
    endtask
    // errword selects any of the six independent ERR flags; preempt is separate.
    task automatic send_rx(input integer id,input integer len,input integer errword=-1,input integer preempt=0,input bit expect_good=1);
        if(expect_good)begin rx_ids[rt]=id;rx_lens[rt]=len;rt=rt+1;end
        for(integer p=0;p<len;p=p+48)begin
            @(negedge mac_rx_clk);mac_rx_valid=1;mac_rx_last=(p+48>=len);mac_rx_keep_user=0;
            for(integer k=0;k<48;k=k+1)begin
                mac_rx_data[k*8+:8]=pattern(id,p+k);mac_rx_keep_user[(k/8)*11+k%8]=(p+k<len);
            end
            if(errword>=0 && mac_rx_last)mac_rx_keep_user[errword*11+8]=1;
            if(preempt && p==0)mac_rx_keep_user[9+(preempt==2)]=1;
        end
        @(negedge mac_rx_clk);mac_rx_valid=0;mac_rx_last=0;
    endtask
    task automatic drain;
        wait(th==tt && rh==rt);
        repeat(100)@(negedge app_clk);
        if(tx_published!==tx_delivered || rx_published!==rx_delivered)$fatal(1,"completion accounting");
    endtask
    initial begin
        reset_all();
        send_rx(0,60,-1,0,0); // mandatory RX resynchronization frame
        @(negedge mac_tx_clk);mac_tx_ready=1;
        @(negedge app_clk);app_rx_ready=1;
        fork
            begin for(integer n=0;n<48;n=n+1)send_tx('h12345678+n,60+n);send_tx('hfedcba98,1514);end
            begin
                for(integer n=0;n<48;n=n+1)begin send_rx('h87654321+n,60+n);repeat(20)@(negedge mac_rx_clk);end
                send_rx('h98765432,1514);
            end
        join
        drain();
        // Each word's end-of-frame ERR and preempt/resume must quarantine the whole frame.
        for(integer n=0;n<6;n=n+1)send_rx(100+n,1514,n,0,0);
        send_rx(110,96,-1,1,0);send_rx(113,96,-1,2,0);send_rx(111,59,-1,0,0);send_tx(112,59,0);
        repeat(100)@(negedge app_clk);
        if(rx_bad!==9 || tx_bad!==1 || rx_resync!==1)$fatal(1,"bad/resync classification");
        // TX: no consumer; next frame cannot enter until a bank is really returned.
        @(negedge mac_tx_clk);mac_tx_ready=0;
        repeat(10)@(negedge app_clk);
        for(integer n=0;n<SLOTS;n=n+1)send_tx(200+n,60);
        repeat(50)@(negedge app_clk);
        if(app_tx_ready!==0)$fatal(1,"TX over-admission");
        repeat(20)@(negedge mac_tx_clk);mac_tx_ready=1;drain();
        // RX: no ready exists at MAC, so full banks reject complete subsequent frames.
        @(negedge app_clk);app_rx_ready=0;
        for(integer n=0;n<SLOTS;n=n+1)send_rx(300+n,60);
        for(integer n=0;n<6;n=n+1)send_rx(400+n,60,-1,0,0);
        repeat(100)@(negedge app_clk);
        if(rx_no_slot!==6)$fatal(1,"RX full-frame drop accounting");
        app_rx_ready=1;drain();send_rx(500,1514);drain();
        // Reset while both directions own published, blocked data; old epochs cannot leak.
        @(negedge app_clk);app_rx_ready=0;
        @(negedge mac_tx_clk);mac_tx_ready=0;
        send_tx(600,1514);send_rx(601,1514);repeat(30)@(negedge app_clk);
        reset_all();send_rx(602,60,-1,0,0);
        @(negedge mac_tx_clk);mac_tx_ready=1;
        @(negedge app_clk);app_rx_ready=1;
        send_tx('ha1b2c3d4,1514);send_rx('hffeeddcc,1514);drain();
        if(tx_published!==1 || rx_published!==1 || rx_dropped!==1)$fatal(1,"reset epoch counters");
        $display("PASS MRMAC debug datapath SLOTS=%0d",SLOTS);done=1;
    end
    initial begin #1000000;$fatal(1,"datapath timeout");end
endmodule

module ualink_mrmac_debug_datapath_tb;
    wire d2,d4,d8,d16;
    ualink_mrmac_debug_datapath_case #(.SLOTS(2)) c2(d2);
    ualink_mrmac_debug_datapath_case #(.SLOTS(4)) c4(d4);
    ualink_mrmac_debug_datapath_case #(.SLOTS(8)) c8(d8);
    ualink_mrmac_debug_datapath_case #(.SLOTS(16)) c16(d16);
    initial begin
        wait(d2 && d4 && d8 && d16);
        $display("PASS MRMAC debug datapath real XPM; interface stimulus, not MAC/GT simulation");$finish;
    end
endmodule
