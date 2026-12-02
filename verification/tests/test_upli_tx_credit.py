"""Common 2.0 credit event oracle vs a real RTL slice; no simulated peer model."""
from collections import Counter
from pathlib import Path
import random
import shutil
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[2]
RTL=ROOT/'rtl/endpoint/ualink_upli_tx_credit.sv'
TB=ROOT/'verification/tb/ualink_upli_tx_credit_tb.sv'


class CreditOracle:
    def __init__(self,maximum,stable):
        self.maximum,self.stable=maximum,stable
        self.counts=[0]*5;self.limits=[0]*5;self.streak=0;self.active=False;self.fault=False

    def event(self,rst=0,valid=0,pool=0,vc=0,num=0,done=0,issue=0,ipool=0,ivc=0):
        bank=4 if ipool else ivc
        before=int(not rst and not self.fault and self.active and self.counts[bank]>0)
        if rst:self.counts=[0]*5;self.limits=[0]*5;self.streak=0;self.active=False;self.fault=False
        elif not self.fault:
            delta=Counter()
            if valid:delta[4 if pool else vc]+=num+1
            if issue:delta[bank]-=1
            values=[self.counts[b]+delta[b] for b in range(5)]
            invalid_issue=issue and (not self.active or self.counts[bank]==0)
            if invalid_issue or any(n<0 or n>self.maximum or (self.active and n>self.limits[b]) for b,n in enumerate(values)):
                self.fault=True
            else:
                self.counts=values
                if not self.active:
                    self.streak=self.streak+1 if done else 0
                    if self.streak>=self.stable:self.active=True;self.limits=values.copy()
        inputs=[rst,valid,pool,vc,num,done,issue,ipool,ivc]
        return inputs+[before,int(self.active),int(self.fault)]+self.counts


def vectors(maximum,stable,port):
    model=CreditOracle(maximum,stable);rows=[]
    def step(**kwargs):rows.append(model.event(**kwargs))
    cap=min(maximum,7)
    def initialize(banks=None):
        step(rst=1)
        for bank in ([(n+port)%5 for n in range(5)] if banks is None else banks):
            remaining=cap
            while remaining:
                qty=min(remaining,4);step(valid=1,pool=int(bank==4),vc=bank%4,num=qty-1);remaining-=qty
        step(done=1);step(done=0)  # A single high cannot finish initialization.
        for _ in range(stable):step(done=1)
        step(done=0)  # Done is ignored after the initial qualification.
    step(rst=1);step(issue=1);step(valid=1,num=0)
    initialize([4]);step(ipool=1,ivc=3);step(ivc=0);step(valid=1,vc=0,num=0)  # Pool-only initialization.
    initialize([port%4]);step(ivc=port%4);step(ipool=1);step(valid=1,pool=1,num=0)  # VC-only initialization.
    initialize()
    b=port%5
    selection=dict(ipool=int(b==4),ivc=b%4)
    returned=dict(valid=1,pool=int(b==4),vc=b%4,num=0)
    for _ in range(cap):step(issue=1,**selection)
    step(**returned,**selection)  # Empty old bank: cannot issue using a same-cycle return.
    step(issue=1,**returned,**selection)
    step(issue=1,**selection)
    step(issue=1,**returned,**selection)  # Real underflow must quarantine the whole event.
    initialize();step(valid=1,pool=1,vc=3,num=0);step(issue=1,ipool=0,ivc=2)
    initialize()
    rng=random.Random(0xc200+maximum*19+stable*7+port)
    for n in range(350):
        if n%61==0:initialize()
        bank=rng.randrange(5);ibank=rng.randrange(5)
        debt=model.limits[bank]-model.counts[bank] if model.active else 0
        qty=rng.randint(1,min(4,debt)) if debt>0 else 1
        valid=int(debt>0 and rng.randrange(2)==1)
        issue=int(model.counts[ibank]>0 and rng.randrange(2)==1)
        step(valid=valid,pool=int(bank==4),vc=rng.randrange(4) if bank==4 else bank,num=qty-1,
             done=rng.randrange(2),issue=issue,ipool=int(ibank==4),ivc=rng.randrange(4) if ibank==4 else ibank)
    # Overflow before initialization exercises carry width even for MAX=1/2.
    step(rst=1)
    for _ in range(maximum//4):step(valid=1,pool=1,num=3)
    step(valid=1,pool=1,num=maximum%4)
    step(done=1);step(rst=1);initialize()
    return rows


def write_vectors(path,maximum,stable,ports):
    streams=[vectors(maximum,stable,p) for p in range(ports)]
    assert len({len(s) for s in streams})==1
    path.write_text(''.join(' '.join(map(str,s[i]))+'\n' for i in range(len(streams[0])) for s in streams))


class CreditOracleTests(unittest.TestCase):
    def test_hand_calculated_initialization_and_faults(self):
        m=CreditOracle(7,2);self.assertEqual(m.event(rst=1)[12:],[0]*5)
        self.assertEqual(m.event(valid=1,num=3)[12:],[4,0,0,0,0])
        self.assertFalse(m.event(done=1)[10]);self.assertFalse(m.event(done=0)[10])
        self.assertFalse(m.event(done=1)[10]);self.assertTrue(m.event(done=1)[10])
        self.assertEqual(m.event(issue=1,ivc=0,done=0)[12:],[3,0,0,0,0])
        self.assertEqual(m.event(valid=1,num=0,vc=0)[12:],[4,0,0,0,0])
        self.assertTrue(m.event(valid=1,num=0,vc=0)[11]);self.assertEqual(m.counts,[4,0,0,0,0])


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class CreditRTLTests(unittest.TestCase):
    def run_image(self,folder,maximum,stable,ports,source=RTL):
        image=folder/'credit.vvp';vec=folder/'vectors.txt';write_vectors(vec,maximum,stable,ports)
        compile_=subprocess.run(['iverilog','-g2012','-s','ualink_upli_tx_credit_tb',
             f'-Pualink_upli_tx_credit_tb.MAX_CREDITS={maximum}',f'-Pualink_upli_tx_credit_tb.INIT_STABLE_CYCLES={stable}',
             f'-Pualink_upli_tx_credit_tb.PORTS={ports}','-o',str(image),str(source),str(TB)],capture_output=True,text=True)
        self.assertEqual(compile_.returncode,0,compile_.stderr)
        return subprocess.run(['vvp',str(image),f'+vectors={vec}'],capture_output=True,text=True,timeout=20)

    def test_real_rtl_eight_envelopes_and_parallel_ports(self):
        with tempfile.TemporaryDirectory() as temp:
            folder=Path(temp)
            for maximum in (1,2,7,255):
                for stable in (2,3):
                    for ports in (1,4):
                        with self.subTest(maximum=maximum,stable=stable,ports=ports):
                            result=self.run_image(folder,maximum,stable,ports)
                            self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                            self.assertIn(f'PASS UPLI_TX_CREDIT MAX={maximum} INIT={stable} PORTS={ports}',result.stdout)

    def test_fault_injection_mutations_are_detected(self):
        changes={
            'num_plus_one':("{1'b0,credit_num}+3'd1","{1'b0,credit_num}+3'd0"),
            'early_init_done':('qualified_cycles==INIT_STABLE_CYCLES-1','qualified_cycles==0'),
            'new_return_bypass':('available[issue_bank]!=0','(available[issue_bank]!=0 || credit_valid)'),
            'capacity_not_checked':('init_complete && next_available[b]>','1\'b0 && next_available[b]>')}
        with tempfile.TemporaryDirectory() as temp:
            folder=Path(temp)
            for name,(old,new) in changes.items():
                source=RTL.read_text();self.assertEqual(source.count(old),1)
                mutated=folder/'mutated.sv';mutated.write_text(source.replace(old,new))
                result=self.run_image(folder,255,2,4,mutated)
                self.assertNotEqual(result.returncode,0,name)
                self.assertIn('FATAL',result.stdout,name)
                print('MUTATION DETECTED',name,':',result.stdout.splitlines()[0])

    def test_invalid_parameters_fail(self):
        with tempfile.TemporaryDirectory() as temp:
            image=Path(temp)/'bad.vvp'
            for key,value in [('MAX_CREDITS',0),('MAX_CREDITS',65536),('INIT_STABLE_CYCLES',1),('COUNT_W',9)]:
                r=subprocess.run(['iverilog','-g2012','-s','ualink_upli_tx_credit',f'-Pualink_upli_tx_credit.{key}={value}',
                                  '-o',str(image),str(RTL)],capture_output=True,text=True)
                self.assertEqual(r.returncode,0,r.stderr)
                result=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=10)
                self.assertNotEqual(result.returncode,0,(key,value));self.assertIn('FATAL',result.stdout)
