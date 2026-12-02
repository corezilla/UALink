`timescale 1ns/1ps
module ualink_upli_tx_credit_tb #(
    parameter integer MAX_CREDITS=255,INIT_STABLE_CYCLES=2,PORTS=1,
    localparam integer CW=(MAX_CREDITS<=1)?1:$clog2(MAX_CREDITS+1)
);
    reg clk=0;
    always #5 clk=~clk;
    reg [PORTS-1:0] rst=0,cv=0,cp=0,idone=0,iv=0,ip=0;
    reg [1:0] cvc[0:PORTS-1],num[0:PORTS-1],ivc[0:PORTS-1];
    wire [PORTS-1:0] can_issue,initialized,fault;
    wire [CW-1:0] pool[0:PORTS-1];
    wire [4*CW-1:0] vcs[0:PORTS-1];
    for(genvar p=0;p<PORTS;p=p+1)begin:ports
        ualink_upli_tx_credit #(.MAX_CREDITS(MAX_CREDITS),.INIT_STABLE_CYCLES(INIT_STABLE_CYCLES)) dut(
            .clk(clk),.rst(rst[p]),.credit_valid(cv[p]),.credit_pool(cp[p]),.credit_vc(cvc[p]),.credit_num(num[p]),
            .credit_init_done(idone[p]),.issue_valid(iv[p]),.issue_pool(ip[p]),.issue_vc(ivc[p]),
            .can_issue(can_issue[p]),.pool_credits(pool[p]),.vc_credits(vcs[p]),.init_complete(initialized[p]),.fault(fault[p]));
    end
    integer expected_can[0:PORTS-1],expected_init[0:PORTS-1],expected_fault[0:PORTS-1];
    integer expected[0:PORTS-1][0:4];
    integer file_id,n,cycle=0,port,rs,vc,po,vcid,nu,dn,is,ipo,ivid;
    integer ec,ei,ef,e0,e1,e2,e3,e4;
    reg [4095:0] filename;
    initial begin
        if(!$value$plusargs("vectors=%s",filename))$fatal(1,"missing vector file");
        file_id=$fopen(filename,"r");if(!file_id)$fatal(1,"cannot open vector file");
        forever begin
            @(negedge clk);
            for(port=0;port<PORTS;port=port+1)begin
                n=$fscanf(file_id,"%d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d\n",
                    rs,vc,po,vcid,nu,dn,is,ipo,ivid,ec,ei,ef,e0,e1,e2,e3,e4);
                if(n==-1 && port==0)begin
                    if(cycle<100)$fatal(1,"insufficient vectors");
                    $display("PASS UPLI_TX_CREDIT MAX=%0d INIT=%0d PORTS=%0d cycles=%0d",MAX_CREDITS,INIT_STABLE_CYCLES,PORTS,cycle);$finish;
                end
                if(n!=17)$fatal(1,"malformed/incomplete vector record n=%0d cycle=%0d port=%0d",n,cycle,port);
                expected_can[port]=ec;expected_init[port]=ei;expected_fault[port]=ef;
                expected[port][0]=e0;expected[port][1]=e1;expected[port][2]=e2;expected[port][3]=e3;expected[port][4]=e4;
                rst[port]=rs;cv[port]=vc;cp[port]=po;cvc[port]=vcid;num[port]=nu;idone[port]=dn;iv[port]=is;ip[port]=ipo;ivc[port]=ivid;
            end
            #1;
            for(integer p=0;p<PORTS;p=p+1)
                if(can_issue[p]!==1'(expected_can[p]))$fatal(1,"old-credit admission cycle=%0d port=%0d",cycle,p);
            @(posedge clk);#1;
            for(integer p=0;p<PORTS;p=p+1)begin
                if(initialized[p]!==1'(expected_init[p]) || fault[p]!==1'(expected_fault[p]))
                    $fatal(1,"init/fault mismatch cycle=%0d port=%0d",cycle,p);
                if(pool[p]!==CW'(expected[p][4]))$fatal(1,"pool mismatch cycle=%0d port=%0d",cycle,p);
                for(integer v=0;v<4;v=v+1)
                    if(vcs[p][v*CW+:CW]!==CW'(expected[p][v]))$fatal(1,"VC mismatch cycle=%0d port=%0d vc=%0d",cycle,p,v);
            end
            cycle=cycle+1;
        end
    end
    initial begin #2000000;$fatal(1,"credit regression timeout");end
endmodule
