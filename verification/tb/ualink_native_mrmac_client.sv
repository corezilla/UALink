`timescale 1ps/1fs
// C16 real-IP test client. No native MAC/GT data or status are synthesized here.
module ualink_native_mrmac_client(
    input wire app_clk,mac_tx_clk,mac_rx_clk,stats_clk,arst,trigger,
    output wire [383:0] mac_tx_data,
    output wire [65:0] mac_tx_user,
    output wire mac_tx_valid,mac_tx_last,
    input wire mac_tx_ready,
    input wire [383:0] mac_rx_data,
    input wire [65:0] mac_rx_user,
    input wire mac_rx_valid,mac_rx_last,stat_rx_bad_fcs_0,
    output reg done=0
);
    wire [65:0] tx_user;
    reg inject_bad=0;
    assign mac_tx_user=tx_user ^ ((inject_bad && mac_tx_last)?66'h100:66'd0);
    reg app_tx_valid=0,app_tx_last=0;
    wire app_tx_ready,app_rx_valid,app_rx_last;
    reg app_rx_ready=0;
    reg [383:0] app_tx_data=0;
    reg [47:0] app_tx_keep=0;
    wire [383:0] app_rx_data;
    wire [47:0] app_rx_keep;
    wire ta,tm,rm,ra,tf,tmf,rf,raf;
    wire [31:0] tx_pub,tx_drop,tx_bad,tx_done,rx_pub,rx_drop,rx_bad,rx_no_slot,rx_resync,rx_done;
    ualink_mrmac_debug_datapath dut(.arst(arst),.app_clk(app_clk),.mac_tx_clk(mac_tx_clk),.mac_rx_clk(mac_rx_clk),
        .app_tx_valid(app_tx_valid),.app_tx_last(app_tx_last),.app_tx_ready(app_tx_ready),
        .app_tx_data(app_tx_data),.app_tx_keep(app_tx_keep),
        .app_rx_valid(app_rx_valid),.app_rx_last(app_rx_last),.app_rx_ready(app_rx_ready),
        .app_rx_data(app_rx_data),.app_rx_keep(app_rx_keep),
        .mac_tx_valid(mac_tx_valid),.mac_tx_last(mac_tx_last),.mac_tx_ready(mac_tx_ready),
        .mac_tx_data(mac_tx_data),.mac_tx_keep_user(tx_user),
        .mac_rx_valid(mac_rx_valid),.mac_rx_last(mac_rx_last),.mac_rx_data(mac_rx_data),.mac_rx_keep_user(mac_rx_user),
        .tx_app_active(ta),.tx_mac_active(tm),.rx_mac_active(rm),.rx_app_active(ra),
        .tx_app_fault(tf),.tx_mac_fault(tmf),.rx_mac_fault(rf),.rx_app_fault(raf),
        .tx_published(tx_pub),.tx_dropped(tx_drop),.tx_bad(tx_bad),.tx_delivered(tx_done),
        .rx_published(rx_pub),.rx_dropped(rx_drop),.rx_bad(rx_bad),.rx_no_slot(rx_no_slot),
        .rx_resync(rx_resync),.rx_delivered(rx_done));
    integer ids[0:127],lens[0:127],head=0,tail=0,offset=0,bytes_checked=0;
    integer ready_cycle=0,crc_errors=0;
    reg running=0;
    always @(negedge app_clk)begin
        ready_cycle=ready_cycle+1;app_rx_ready=!arst && ready_cycle%7>1;
    end
    always @(posedge stats_clk)if(!arst && stat_rx_bad_fcs_0)crc_errors=crc_errors+1;
    function automatic [7:0] pattern(input integer id,input integer pos);
        if(pos<14)begin
            case(pos)
                0:pattern=2;1:pattern=17;2:pattern=34;3:pattern=51;4:pattern=68;5:pattern=85;
                6:pattern=2;7:pattern=102;8:pattern=119;9:pattern=136;10:pattern=153;11:pattern=170;
                12:pattern=8'h88;13:pattern=8'hb5;
            endcase
        end else case(pos%8)
            0:pattern=8'(id);1:pattern=8'(id>>8);2:pattern=8'(id>>16);3:pattern=8'(id>>24);
            4:pattern=8'(pos>>3);5:pattern=~8'(pos>>3);6:pattern=8'(id^pos);7:pattern=8'(id+pos*13);
        endcase
    endfunction
    always @(posedge app_clk)if(!arst)begin
        if(tf || tmf || rf || raf)$fatal(1,"C12 internal fault");
        if(app_rx_valid && app_rx_ready)begin
            if(head>=tail)$fatal(1,"unexpected native RX frame");
            for(integer k=0;k<48;k=k+1)begin
                if(app_rx_keep[k] !== (offset+k<lens[head]))$fatal(1,"native RX length/FCS/keep mismatch");
                if(offset+k<lens[head])begin
                    if(app_rx_data[k*8+:8]!==pattern(ids[head],offset+k))$fatal(1,"native RX byte mismatch frame=%0d offset=%0d",head,offset+k);
                    bytes_checked=bytes_checked+1;
                end
            end
            if(app_rx_last!==(offset+48>=lens[head]))$fatal(1,"native RX last mismatch");
            if(app_rx_last)begin head=head+1;offset=0;end else offset=offset+48;
        end
    end
    task automatic send_frame(input integer id,input integer length,input bit expect_good=1);
        if(expect_good)begin ids[tail]=id;lens[tail]=length;tail=tail+1;end
        for(integer p=0;p<length;p=p+48)begin
            @(negedge app_clk);app_tx_valid=1;app_tx_last=(p+48>=length);
            for(integer k=0;k<48;k=k+1)begin app_tx_data[k*8+:8]=pattern(id,p+k);app_tx_keep[k]=(p+k<length);end
            do @(posedge app_clk);while(!app_tx_ready);
        end
        @(negedge app_clk);app_tx_valid=0;app_tx_last=0;
    endtask
    initial begin
        wait(trigger===1'b1);wait(!arst && ta && tm && rm && ra);
        send_frame(0,60,0);wait(rx_resync==1);
        for(integer n=0;n<48;n=n+1)send_frame('h12345600+n,60+n);
        send_frame('hfedcba98,1514);wait(head==tail);
        @(negedge mac_tx_clk);inject_bad=1;send_frame(999,128,0);wait(tx_done==51);
        @(negedge mac_tx_clk);inject_bad=0;wait(rx_bad==1);
        send_frame('haabbccdd,107);wait(head==tail);
        repeat(200)@(negedge app_clk);
        if(tx_drop!==0 || rx_no_slot!==0 || rx_resync!==1 || rx_bad!==1 || rx_drop!==2 ||
           tx_done!==52 || rx_done!==50 || bytes_checked!==5629 || crc_errors==0)
            $fatal(1,"native accounting tx=%0d rx=%0d bytes=%0d drop=%0d bad=%0d crc=%0d",tx_done,rx_done,bytes_checked,rx_drop,rx_bad,crc_errors);
        $display("NATIVE_CLIENT_ORACLE_DONE tx=52 rx=50 checked_bytes=5629 crc_errors=%0d",crc_errors);
        done=1;
    end
endmodule
