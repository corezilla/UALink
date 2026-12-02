"""Real RTL against independently tabulated control-connection transitions."""
from pathlib import Path
import random
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
RTL=ROOT/'rtl/endpoint/ualink_upli_connect.sv'


def rows(role,wait):
    # A software transition table: state is the set of established control facts.
    active=set();history=set();bad=False;armed=False;result=[]
    def cycle(reset=0,start=0,ready=1,req=0,ack=0):
        nonlocal active,history,bad,armed
        old=active.copy();oldbad=bad
        tx='local_req' in old and ack;rx='local_ack' in old and req
        beat=tx and rx
        if reset:active=set();history=set();bad=False;armed=False;tx=rx=beat=False
        else:
            bad=bad or ('peer_req' in history and not req) or ('peer_ack' in history and not ack) or ('local_ack' in old and not ready)
            if armed and not oldbad:
                if start and (role or not wait or req):active.add('local_req')
                if req and ready:active.add('local_ack')
            if req:history.add('peer_req')
            if ack:history.add('peer_ack')
            armed=True
        result.append([reset,start,ready,req,ack,int('local_req' in active),int('local_ack' in active),int(tx and not bad),int('local_ack' in active and not bad),int(beat and not bad),int(bad)])
    cycle(reset=1);cycle(start=1,req=1,ack=1);cycle(start=1,req=1,ack=1);cycle(req=1,ack=1);cycle(req=1,ack=1)
    # Local outbound direction first; credit tx does not wait for peer request.
    cycle(reset=1);cycle(start=1);cycle(start=1);cycle(ack=1);cycle(ack=1);cycle(req=1,ack=1);cycle(req=1,ack=1)
    # Peer outbound first; acknowledge even if local start is deferred.
    cycle(reset=1);cycle(req=1);cycle(req=1);cycle(req=1);cycle(start=1,req=1,ack=1);cycle(req=1,ack=1);cycle(req=1,ack=1)
    cycle(req=0,ack=1);cycle(start=1,req=1,ack=1);cycle(reset=1)
    rng=random.Random(0xc210+role*2+wait)
    for _ in range(100):
        cycle(reset=1)
        local_delay,peer_delay,ack_delay,ready_delay=[rng.randrange(8) for _ in range(4)]
        for t in range(14):cycle(start=t>=local_delay,ready=t>=ready_delay,req=t>=peer_delay,ack=t>=ack_delay)
        cycle(req=1,ack=1) # start withdrawn must preserve established controls
        which=rng.randrange(3)
        cycle(req=int(which!=0),ack=int(which!=1),ready=int(which!=2))
        cycle(req=1,ack=1);cycle(reset=1)
    return result

TB=r'''module tb;
 reg clk=0;always #5 clk=~clk;
 reg rst,start,ready,req,ack;
 wire lr,la,tx,rx,beat,fault;
 ualink_upli_connect #(.ORIGINATOR(__ROLE__),.WAIT_FOR_ORIGINATOR(__WAIT__)) dut(clk,rst,start,ready,req,ack,lr,la,tx,rx,beat,fault);
 integer f,n,i=0,a,b,c,d,e,x,y,z,u,v,w;reg[4095:0] path;
 initial begin
  if(!$value$plusargs("vectors=%s",path))$fatal;
  f=$fopen(path,"r");if(!f)$fatal;
  forever begin
   @(negedge clk);n=$fscanf(f,"%d %d %d %d %d %d %d %d %d %d %d\n",a,b,c,d,e,x,y,z,u,v,w);
   if(n==-1)begin if(i<100)$fatal; $display("PASS CONNECT %0d",i);$finish;end
   if(n!=11)$fatal;
   rst=a;start=b;ready=c;req=d;ack=e;
   @(posedge clk);#1;
   if({lr,la,tx,rx,beat,fault}!=={1'(x),1'(y),1'(z),1'(u),1'(v),1'(w)})$fatal(1,"connection mismatch cycle=%0d actual=%b expected=%b",i,{lr,la,tx,rx,beat,fault},{1'(x),1'(y),1'(z),1'(u),1'(v),1'(w)});
   i=i+1;
  end
 end
 initial begin #200000;$fatal(1,"timeout");end
endmodule'''

@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class ConnectTests(unittest.TestCase):
    def simulate(self,folder,role,wait,source):
        vec=folder/'vectors';vec.write_text(''.join(' '.join(str(int(x)) for x in r)+'\n' for r in rows(role,wait)))
        tb=folder/'tb.sv';tb.write_text(TB.replace('__ROLE__',str(role)).replace('__WAIT__',str(wait)))
        image=folder/'run';c=subprocess.run(['iverilog','-g2012','-s','tb','-o',str(image),str(source),str(tb)],capture_output=True,text=True)
        self.assertEqual(c.returncode,0,c.stderr)
        return subprocess.run(['vvp',str(image),f'+vectors={vec}'],capture_output=True,text=True,timeout=10)
    def test_both_roles_independent_and_completer_wait(self):
        with tempfile.TemporaryDirectory() as temp:
            for role,wait in [(1,0),(1,1),(0,0),(0,1)]:
                r=self.simulate(Path(temp),role,wait,RTL);self.assertEqual(r.returncode,0,r.stdout+r.stderr);self.assertIn('PASS CONNECT',r.stdout)
    def test_detect_mutations(self):
        changes={'early_reset_release':('if(armed && !fault)','if(!fault)'),
                 'originator_waits':('ORIGINATOR || !WAIT_FOR_ORIGINATOR || peer_clk_req','peer_clk_req'),
                 'all_four_for_credit':('credit_tx_q<=local_clk_req && peer_clk_ack;','credit_tx_q<=local_clk_req && peer_clk_ack && local_clk_ack && peer_clk_req;'),
                 'withdraw_request':('if(start && (ORIGINATOR','local_clk_req<=0; if(start && (ORIGINATOR')}
        with tempfile.TemporaryDirectory() as temp:
            p=Path(temp)
            for name,(old,new) in changes.items():
                s=RTL.read_text();self.assertEqual(s.count(old),1);f=p/'mutated.sv';f.write_text(s.replace(old,new));r=self.simulate(p,1,0,f)
                self.assertNotEqual(r.returncode,0,name);self.assertIn('FATAL',r.stdout);print('MUTATION DETECTED',name)
    def test_two_real_roles_connect_without_deadlock(self):
        source=r'''module pair_tb;
 reg clk=0;always #5 clk=~clk;
 reg rst=1,os=0,cs=0,op=0,cp=0;
 wire orq,oak,crq,cak,otx,orx,ob,of,ctx,crx,cb,cf;
 ualink_upli_connect #(.ORIGINATOR(1)) o(clk,rst,os,op,crq,cak,orq,oak,otx,orx,ob,of);
 ualink_upli_connect #(.ORIGINATOR(0),.WAIT_FOR_ORIGINATOR(__WAIT__)) c(clk,rst,cs,cp,orq,oak,crq,cak,ctx,crx,cb,cf);
 task tick;begin @(posedge clk);#1;end endtask
 initial begin
  for(integer mode=0;mode<3;mode=mode+1)begin
   @(negedge clk);rst=1;os=0;cs=0;op=0;cp=0;tick;
   for(integer i=0;i<25;i=i+1)begin
    @(negedge clk);rst=0;os=(i>=(mode==1?7:0));cs=(i>=(mode==0?7:0));op=(i>=2);cp=(i>=4);tick;
    if(of||cf)$fatal(1,"paired roles fault");
    if((ob||cb)&&!(orq&&oak&&crq&&cak))$fatal(1,"beat before bidirectional connect");
   end
   if(!(ob&&cb&&otx&&orx&&ctx&&crx))$fatal(1,"paired connection deadlock");
   @(negedge clk);os=0;cs=0;repeat(3)tick;
   if(!(orq&&oak&&crq&&cak))$fatal(1,"start drop disconnects");
  end
  $display("PASS PAIRED_CONNECT");$finish;
 end
endmodule'''
        with tempfile.TemporaryDirectory() as temp:
            p=Path(temp)
            for wait in (0,1):
                tb=p/'pair.sv';tb.write_text(source.replace('__WAIT__',str(wait)));image=p/'pair'
                r=subprocess.run(['iverilog','-g2012','-s','pair_tb','-o',str(image),str(RTL),str(tb)],capture_output=True,text=True)
                self.assertEqual(r.returncode,0,r.stderr)
                r=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=10)
                self.assertEqual(r.returncode,0,r.stdout+r.stderr);self.assertIn('PASS PAIRED_CONNECT',r.stdout)
    def test_first_peer_credit_immediately_after_ack_is_not_lost(self):
        source=r'''module first_credit_tb;
 reg clk=0;always #5 clk=~clk;
 reg rst=1,preq=0,sent=0;
 wire lr,la,tx,rx,beat,fault,ci,ini,cf;
 wire [7:0] pool;wire[31:0] vcs;
 wire cv=la&&!sent;
 ualink_upli_connect dut(clk,rst,1'b0,1'b1,preq,1'b0,lr,la,tx,rx,beat,fault);
 ualink_upli_tx_credit bank(clk,rst,cv&&rx,1'b0,2'b00,2'b00,1'b0,1'b0,1'b0,2'b00,ci,pool,vcs,ini,cf);
 always @(posedge clk)if(rst)sent<=0;else if(cv)sent<=1;
 initial begin
  repeat(2)@(negedge clk);rst=0;preq=1;
  repeat(6)@(negedge clk);
  if(!sent||vcs[7:0]!=1||fault||cf)$fatal(1,"first peer credit lost after local Ack count=%0d",vcs[7:0]);
  if(beat)$fatal(1,"half connection must not allow beats");
  $display("PASS FIRST_CREDIT");$finish;
 end
endmodule'''
        with tempfile.TemporaryDirectory() as temp:
            p=Path(temp);tb=p/'first.sv';tb.write_text(source);image=p/'first'
            r=subprocess.run(['iverilog','-g2012','-s','first_credit_tb','-o',str(image),str(RTL),str(ROOT/'rtl/endpoint/ualink_upli_tx_credit.sv'),str(tb)],capture_output=True,text=True)
            self.assertEqual(r.returncode,0,r.stderr)
            r=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=10)
            self.assertEqual(r.returncode,0,r.stdout+r.stderr);self.assertIn('PASS FIRST_CREDIT',r.stdout)
