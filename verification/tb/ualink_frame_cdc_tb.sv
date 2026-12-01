`timescale 1ns/1ps
module ualink_frame_cdc_case #(parameter integer SLOTS=16, parameter bit RX=0)(output reg done=0);
    reg arst=1,wr_clk=0,rd_clk=0,wr_run=1,rd_run=1;
    always #(RX?1.280:1.667) if(wr_run)wr_clk=~wr_clk;else wr_clk=0;
    always #(RX?1.667:1.280) if(rd_run)rd_clk=~rd_clk;else rd_clk=0;
    reg s_valid=0,s_last=0,s_error=0;
    reg [383:0] s_data=0;
    reg [47:0] s_keep=0;
    wire s_ready,m_valid,m_last,wa,ra,wfault,rfault;
    wire [383:0] m_data;
    wire [47:0] m_keep;
    reg ready_enable=1,random_ready=0;
    integer rc=0;
    reg m_ready=0;
    always @(negedge rd_clk or posedge arst)begin
        if(arst)begin rc<=0;m_ready<=0;end
        else begin rc<=rc+1;m_ready<=ready_enable && (!random_ready || (rc%7>1));end
    end
    wire [47:0] decoded_keep;
    wire decoded_error;
    reg [65:0] raw_rx_user;
    wire [65:0] raw_tx_user;
    always @* begin
        for(integer j=0;j<6;j=j+1)raw_rx_user[j*11+:11]={3'b000,s_keep[j*8+:8]};
        raw_rx_user[8]=s_error && s_last;
        raw_rx_user[9]=s_error && !s_last;
    end
    ualink_mrmac_keep_codec codec(.tx_keep(m_keep),.tx_keep_user(raw_tx_user),
        .rx_keep_user(raw_rx_user),.rx_last(s_last),.rx_keep(decoded_keep),.rx_error(decoded_error));
    wire [31:0] published,dropped,bad,noslot,resync,delivered;
    wire [SLOTS-1:0] busy;
    ualink_frame_cdc #(.SLOT_COUNT(SLOTS),.DROP_WHEN_FULL(RX)) dut(
        .arst(arst),.wr_clk(wr_clk),.rd_clk(rd_clk),.s_valid(s_valid),.s_ready(s_ready),
        .s_data(s_data),.s_keep(RX?decoded_keep:s_keep),.s_last(s_last),.s_error(RX?decoded_error:s_error),
        .m_valid(m_valid),.m_ready(m_ready),.m_data(m_data),.m_keep(m_keep),.m_last(m_last),
        .wr_active(wa),.rd_active(ra),.wr_fault(wfault),.rd_fault(rfault),
        .wr_published(published),.wr_dropped(dropped),.wr_drop_bad(bad),.wr_drop_no_slot(noslot),
        .wr_drop_resync(resync),.rd_delivered(delivered),.wr_busy_slots(busy));
    realtime last_wr_edge=-1,last_rd_edge=-1;
    always @(posedge wr_clk)last_wr_edge=$realtime;
    always @(posedge rd_clk)last_rd_edge=$realtime;
    always @(dut.descriptors.rst)if($realtime>2 && $realtime!=last_wr_edge)
        $fatal(1,"descriptor FIFO reset is asynchronous to its write clock");
    always @(dut.releases.rst)if($realtime>2 && $realtime!=last_rd_edge)
        $fatal(1,"return FIFO reset is asynchronous to its write clock");
    // This is a separate ownership assertion, not the payload oracle.
    reg [SLOTS-1:0] reader_owns=0;
    always @(posedge rd_clk or posedge arst)begin
        if(arst)reader_owns<=0;
        else begin
            if(dut.desc_pop)begin
                if(reader_owns[dut.desc_data[16+$clog2(SLOTS)-1:16]])$fatal(1,"duplicate reader lease");
                reader_owns[dut.desc_data[16+$clog2(SLOTS)-1:16]]<=1;
            end
            if(dut.free_push)begin
                if(!reader_owns[dut.free_in])$fatal(1,"release without reader lease");
                reader_owns[dut.free_in]<=0;
            end
        end
    end
    always @(posedge wr_clk)if(!arst && !dut.wr_rst && dut.p_store && reader_owns[dut.p_address[5+$clog2(SLOTS)-1:5]])
        $fatal(1,"writer overwrites a reader-owned slot");
    integer exp_id[0:4095],exp_len[0:4095],tail=0,head=0,out_offset=0;
    reg allow_fault=0;
    reg held=0;
    reg [432:0] held_value;
    integer left;
    reg [47:0] expected_keep;
    function automatic [7:0] pattern(input integer id,input integer position);
        case(position%8)
            0:pattern=8'(id);
            1:pattern=8'(id>>8);
            2:pattern=8'(id>>16);
            3:pattern=8'(id>>24);
            4:pattern=8'(position>>3);
            5:pattern=~8'(position>>3);
            6:pattern=8'(id^(position>>3)^165);
            7:pattern=8'((id>>8)+(position>>3)*13+60);
        endcase
    endfunction
    always @(posedge rd_clk or posedge arst)begin
        if(arst)begin head=0;out_offset=0;held=0;end
        else begin
            if(held && {m_data,m_keep,m_last} !== held_value)$fatal(1,"output changed on stall RX=%0d slots=%0d",RX,SLOTS);
            held=m_valid && !m_ready;
            held_value={m_data,m_keep,m_last};
            if(m_valid && m_ready)begin
                if(head>=tail)$fatal(1,"unexpected frame RX=%0d slots=%0d",RX,SLOTS);
                left=exp_len[head]-out_offset;
                for(integer k=0;k<48;k=k+1)begin
                    expected_keep[k]=k<left;
                    if(k<left && m_data[k*8+:8] !== pattern(exp_id[head],out_offset+k))
                        $fatal(1,"data/order corruption RX=%0d slots=%0d frame=%0d offset=%0d",RX,SLOTS,head,out_offset+k);
                end
                if(m_keep!==expected_keep || m_last!==(left<=48))$fatal(1,"tail/keep mismatch");
                for(integer j=0;j<6;j=j+1)begin
                    if(raw_tx_user[j*11+:8] !== expected_keep[j*8+:8] || raw_tx_user[j*11+8+:3]!==0)
                        $fatal(1,"non-segmented keep/user mapping");
                end
                if(m_last)begin head=head+1;out_offset=0;end else out_offset=out_offset+48;
            end
            if(!allow_fault && (wfault || rfault))$fatal(1,"internal contract fault");
        end
    end
    task automatic expect_frame(input integer id,input integer length);
        exp_id[tail]=id;exp_len[tail]=length;tail=tail+1;
    endtask
    // kind: 1 bad last, 2 hole last, 3 hole nonlast, 4 error first,
    // 5 zero last, 6 missing last. No DUT-generated data are used as oracle.
    task automatic send_frame(input integer id,input integer length,input integer kind=0);
        integer position,n;
        for(position=0;position<length;position=position+48)begin
            @(negedge wr_clk);
            n=length-position;
            s_valid=1;s_last=(n<=48 && kind!=6);s_error=(kind==1 && n<=48)||(kind==4 && position==0);
            for(integer k=0;k<48;k=k+1)begin
                s_data[k*8+:8]=pattern(id,position+k);s_keep[k]=k<n;
            end
            if(kind==2 && n<=48)s_keep=48'h55;
            if(kind==3 && position==0)s_keep[1]=0;
            if(kind==5 && n<=48)s_keep=0;
            do @(posedge wr_clk);while(!s_ready);
        end
        s_valid<=0;s_last<=0;s_error<=0;
    endtask
    task automatic drain;
        wait(head==tail);
        repeat(50)@(posedge wr_clk);
        if(busy!==0)$fatal(1,"slot not returned RX=%0d slots=%0d busy=%h",RX,SLOTS,busy);
        if(published!==delivered || delivered!==head)$fatal(1,"count/lease mismatch");
    endtask
    task automatic reset_all;
        @(negedge wr_clk);arst=1;s_valid=0;tail=0;ready_enable=0;
        repeat(15)@(posedge wr_clk);
        repeat(15)@(posedge rd_clk);
        @(negedge wr_clk);arst=0;
        wait(wa && ra);repeat(5)@(posedge wr_clk);
        ready_enable=1;
    endtask
    task automatic warmup;
        if(RX)begin send_frame(999,100);repeat(12)@(posedge wr_clk);if(resync!=1)$fatal(1,"RX did not resynchronize");end
    endtask
    integer id=0,before_drop;
    reg track_rate=0;
    integer max_rate_slots=0;
    always @(posedge wr_clk)if(track_rate && $countones(busy)>max_rate_slots)max_rate_slots=$countones(busy);
    initial begin
        #2;reset_all();warmup();
        for(integer n=60;n<108;n=n+1)begin expect_frame(id,n);send_frame(id,n);id=id+1;drain();end
        expect_frame(id,1514);send_frame(id,1514);id=id+1;drain();
        expect_frame(32'h12345678,1514);send_frame(32'h12345678,1514);drain();
        expect_frame(32'hfedcba98,107);send_frame(32'hfedcba98,107);drain();
        // MAC100G wire pacing: 60 B + 4 FCS + 8 preamble + 12 IPG.
        // Eight min frames occupy exactly 21 clocks at 390.625 MHz.
        if(!RX || SLOTS==16)begin
        before_drop=dropped;track_rate=1;
        for(integer k=0;k<256;k=k+1)begin
            expect_frame(id,60);send_frame(id,60);id=id+1;
            if(RX && k%8<5)@(posedge wr_clk);
        end
        drain();
        for(integer k=0;k<64;k=k+1)begin
            expect_frame(id,1514);send_frame(id,1514);id=id+1;
            // 1538 B on wire: 48.0625 clocks per max-size frame.
            if(RX)repeat(16+(k%16==15))@(posedge wr_clk);
        end
        drain();track_rate=0;
        // Two slots intentionally cannot cover lease latency at this rate.
        // Rate proof applies only to the frozen 16-slot profile.
        if(SLOTS==16 && dropped!=before_drop)$fatal(1,"legal rate dropped frames");
        $display("RATE phase RX=%0d SLOTS=%0d peak_owned=%0d",RX,SLOTS,max_rate_slots);
        end
        random_ready=1;
        for(integer round=0;round<5;round=round+1)begin
            ready_enable=0;
            for(integer k=0;k<SLOTS;k=k+1)begin
                expect_frame(id,(k%3==0)?1514:60+k%48);send_frame(id,(k%3==0)?1514:60+k%48);id=id+1;
            end
            repeat(20)@(posedge wr_clk);
            if(RX)begin
                before_drop=noslot;send_frame(800,90);send_frame(801,90);
                repeat(12)@(posedge wr_clk);if(noslot!=before_drop+2)$fatal(1,"full frame drop accounting");
            end else begin
                repeat(10)begin @(posedge wr_clk);if(s_ready)$fatal(1,"TX did not backpressure at full");end
            end
            ready_enable=1;drain();
        end
        for(integer kind=0;kind<9;kind=kind+1)begin
            before_drop=bad;
            case(kind)
                0:send_frame(700,59);
                1:send_frame(701,100,1);
                2:send_frame(702,100,2);
                3:send_frame(703,100,3);
                4:send_frame(704,100,4);
                5:send_frame(705,96,5);
                6:send_frame(706,1515);
                7:send_frame(707,4000);
                8:begin send_frame(708,4000,6);send_frame(709,48);end
            endcase
            expect_frame(id,107);send_frame(id,107);id=id+1;drain();
            if(bad!=before_drop+1)$fatal(1,"bad frame not isolated kind=%0d",kind);
        end
        // Stop read clock; all leases stay occupied until it resumes.
        rd_run=0;ready_enable=1;
        for(integer k=0;k<SLOTS;k=k+1)begin expect_frame(id,96);send_frame(id,96);id=id+1;end
        repeat(30)@(posedge wr_clk);
        if(RX)begin send_frame(899,96);repeat(12)@(posedge wr_clk);end
        else if(s_ready)$fatal(1,"clock pause released a slot");
        rd_run=1;drain();
        // Stop write clock after publish; reader can drain into return FIFO.
        ready_enable=0;
        for(integer k=0;k<SLOTS;k=k+1)begin expect_frame(id,96);send_frame(id,96);id=id+1;end
        repeat(15)@(posedge wr_clk);wr_run=0;ready_enable=1;
        wait(head==tail);repeat(10)@(posedge rd_clk);
        wr_run=1;drain();
        // Reset while a published frame is stalled, then test fresh stream.
        ready_enable=0;expect_frame(id,1514);send_frame(id,1514);wait(m_valid);
        reset_all();warmup();expect_frame(32'h88776655,107);send_frame(32'h88776655,107);drain();
        // Reset an unterminated input; RX discards the remaining old tail.
        send_frame(500,96,6);reset_all();
        if(RX)begin send_frame(500,100);repeat(12)@(posedge wr_clk);if(resync!=1)$fatal(1,"old tail escaped reset");end
        expect_frame(32'h99aabbcc,1514);send_frame(32'h99aabbcc,1514);drain();
        // Inject a local contract fault: capacity-drop diagnostics must not
        // misclassify a fault quarantine as lack of frame storage.
        @(negedge wr_clk);allow_fault=1;before_drop=bad;
        force dut.wr_fault=1'b1;
        if(RX)begin
            send_frame(900,96);repeat(12)@(posedge wr_clk);
            if(bad!=before_drop+1)$fatal(1,"fault quarantine misclassified as capacity drop");
        end else begin
            repeat(10)begin @(posedge wr_clk);if(s_ready)$fatal(1,"TX admits on fault");end
        end
        release dut.wr_fault;
        reset_all();warmup();allow_fault=0;
        expect_frame(32'hf0e1d2c3,96);send_frame(32'hf0e1d2c3,96);drain();
        if(dropped!==bad+noslot+resync)$fatal(1,"drop categories disagree");
        $display("PASS frame CDC RX=%0d SLOTS=%0d",RX,SLOTS);done=1;
    end
endmodule
module ualink_frame_cdc_tb;
    wire [7:0] done;
    ualink_frame_cdc_case #(.SLOTS(2),.RX(0)) tx2(done[0]);
    ualink_frame_cdc_case #(.SLOTS(16),.RX(0)) tx16(done[1]);
    ualink_frame_cdc_case #(.SLOTS(2),.RX(1)) rx2(done[2]);
    ualink_frame_cdc_case #(.SLOTS(16),.RX(1)) rx16(done[3]);
    ualink_frame_cdc_case #(.SLOTS(4),.RX(0)) tx4(done[4]);
    ualink_frame_cdc_case #(.SLOTS(8),.RX(0)) tx8(done[5]);
    ualink_frame_cdc_case #(.SLOTS(4),.RX(1)) rx4(done[6]);
    ualink_frame_cdc_case #(.SLOTS(8),.RX(1)) rx8(done[7]);
    initial begin wait(&done);$display("PASS all frame CDC cases, real XPM");$finish;end
    initial begin #500000;$fatal(1,"frame CDC timeout");end
endmodule
