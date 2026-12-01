`timescale 1ns/1ps
module ualink_tag_table_tb;
    parameter integer TAG_COUNT=128;
    localparam integer W=$clog2(TAG_COUNT+1);
    reg clk=0;always #5 clk=!clk;
    reg rst=1,cmd_valid=0,rsp_ready=0,isolation_proven=0;
    reg [7:0] cmd_tag=0;
    reg [2:0] cmd_action=0;
    wire initialized,cmd_ready,rsp_valid,fault;
    wire [7:0] rsp_tag;
    wire [2:0] rsp_action,rsp_before,rsp_after;
    wire [1:0] rsp_code;
    wire [W-1:0] in_use,issued_pending,held,unknown_pending;
    integer model[0:TAG_COUNT-1];
    reg model_fault=0;
    integer i,j,t,a,old_i,iso_i,seed=44221,steps=0;
    ualink_tag_table #(.TAG_COUNT(TAG_COUNT)) dut(.*);
    task reset_table;
        integer k;
        begin
            @(negedge clk);rst=1;cmd_valid=0;rsp_ready=0;model_fault=0;
            @(posedge clk);#1;@(negedge clk);rst=0;
            for(k=0;k<TAG_COUNT;k=k+1)begin
                if(cmd_ready || rsp_valid)$fatal(1,"used table before initialization");
                @(posedge clk);#1;model[k]=0;
            end
            if(!initialized || !cmd_ready)$fatal(1,"initialization did not finish");
        end
    endtask
    task command(input integer tag,action,isolate);
        integer old,new_state,code,k,n_used,n_issued,n_held,n_unknown;
        begin
            old=tag<TAG_COUNT?model[tag]:0;new_state=old;code=0;
            if(tag>=TAG_COUNT)code=1;
            else begin
                // Fixed normative matrix; -1 means a forbidden transition.
                case(old)
                    0:case(action)0:new_state=0;1:new_state=1;default:new_state=-1;endcase
                    1:case(action)0:new_state=1;2:new_state=2;5:new_state=4;default:new_state=-1;endcase
                    2:case(action)0:new_state=2;3:new_state=3;5:new_state=4;default:new_state=-1;endcase
                    3:case(action)0:new_state=3;4:new_state=0;5:new_state=4;default:new_state=-1;endcase
                    4:case(action)0,5:new_state=4;6:new_state=0;default:new_state=-1;endcase
                endcase
                if(new_state<0 || (action==1 && model_fault))begin code=2;new_state=old;end
                else if(old==4 && action==6 && isolate==0)begin code=3;new_state=old;end
            end
            if(code!=0)model_fault=1;else model[tag]=new_state;
            @(negedge clk);cmd_tag=8'(tag);cmd_action=3'(action);isolation_proven=isolate!=0;cmd_valid=1;#1;
            if(!cmd_ready)$fatal(1,"cmd not ready");
            @(posedge clk);#1;@(negedge clk);cmd_valid=0;
            cmd_tag=~cmd_tag;cmd_action=~cmd_action;isolation_proven=!isolation_proven;
            while(!rsp_valid)begin @(posedge clk);#1;end
            n_used=0;n_issued=0;n_held=0;n_unknown=0;
            for(k=0;k<TAG_COUNT;k=k+1)begin
                n_used=n_used+(model[k]!=0);n_issued=n_issued+(model[k]==2);
                n_held=n_held+(model[k]==3);n_unknown=n_unknown+(model[k]==4);
            end
            repeat(2)begin
                @(posedge clk);#1;
                if(!rsp_valid || rsp_tag!=tag || rsp_action!=action || rsp_before!=old || rsp_after!=new_state ||
                   rsp_code!=code || fault!=model_fault || in_use!=n_used || issued_pending!=n_issued ||
                   held!=n_held || unknown_pending!=n_unknown || cmd_ready)
                    $fatal(1,"tag table mismatch tag=%0d action=%0d old=%0d new=%0d code=%0d",tag,action,old,new_state,code);
            end
            @(negedge clk);rsp_ready=1;@(posedge clk);#1;@(negedge clk);rsp_ready=0;
            if(rsp_valid)$fatal(1,"response repeated");steps=steps+1;
        end
    endtask
    initial begin
        reset_table();
        for(i=0;i<TAG_COUNT;i=i+1)command(i,1,0);
        if(in_use!=TAG_COUNT)$fatal(1,"full tag capacity not usable");
        for(i=0;i<TAG_COUNT;i=i+1)command(i,2,0);
        for(i=TAG_COUNT-1;i>=0;i=i-1)command(i,3,0);
        for(i=0;i<TAG_COUNT;i=i+1)command(i,4,0);
        command(0,1,0);command(0,2,0);command(0,5,0);
        command(0,3,0); // late completion may not release quarantine
        command(0,6,0);command(0,6,1);command(0,1,0); // fault blocks new reservations
        reset_table();command(0,1,0);command(TAG_COUNT,0,0);
        command(0,2,0);command(0,3,0);command(0,4,0); // real in-flight facts still progress after fault
        for(old_i=0;old_i<5;old_i=old_i+1)
            for(j=0;j<8;j=j+1)for(iso_i=0;iso_i<2;iso_i=iso_i+1)begin
                reset_table();
                if(old_i!=0)command(0,1,0);
                if(old_i==2 || old_i==3)command(0,2,0);
                if(old_i==3)command(0,3,0);
                if(old_i==4)command(0,5,0);
                command(0,j,iso_i);
            end
        for(i=0;i<1000;i=i+1)begin
            if(i%50==0)reset_table();
            t=integer'($unsigned($random(seed))%(TAG_COUNT+1));
            a=integer'($unsigned($random(seed))%8);
            command(t,a,i%2);
        end
        $display("PASS tag table TAG_COUNT=%0d steps=%0d",TAG_COUNT,steps);$finish;
    end
    initial begin #5000000;$fatal(1,"timeout");end
endmodule
