import random
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]


@unittest.skipUnless(shutil.which('iverilog') and shutil.which('vvp'),'RTL simulator unavailable')
class PrepareWatchdogTests(unittest.TestCase):
    def compile(self,image,top,extra=()):
        command=['iverilog','-g2012','-s',top,*extra,'-o',str(image)]
        command += [str(ROOT/p) for p in ('rtl/interfaces/generated/ualink_shell_abi_pkg.sv','rtl/common/ualink_udiv64.sv','rtl/test/ualink_prepare_arithmetic.sv','rtl/test/ualink_watchdog.sv',f'verification/tb/{top}.sv')]
        run=subprocess.run(command,capture_output=True,text=True)
        self.assertEqual(run.returncode,0,run.stderr)

    def test_unsigned_division_and_prepare(self):
        rng=random.Random(0x6400)
        with tempfile.TemporaryDirectory() as temp:
            temp=Path(temp)
            pairs=[(0,0),(1,0),(2**64-1,0),(0,1),(1,1),(2**64-1,1),
                   (2**64-1,2**64-1),(2**64-1,2**63+1),(2**63,2**64-1)]
            pairs += [(rng.getrandbits(64),rng.getrandbits(64)) for _ in range(2000)]
            rows=[]
            for a,b in pairs:
                q,r=divmod(a,b) if b else (0,a)
                rows.append(f'{a:x} {b:x} {q:x} {r:x} {int(b==0)}')
            configs=[(1,1,1,1),(1,250000001,130,64),(3,333333333,2**64-1,1),
                     (2**32-1,2**32-1,2**64-1,256),(0,1,64,64),(1,0,64,64),
                     (1,1,64,0),(1,1,1024,257),(1,1,63,64)]
            configs += [(rng.randrange(1,2**32),rng.randrange(1,2**32),rng.getrandbits(64),rng.randrange(1,257)) for _ in range(200)]
            prep=[]
            for us,hz,span,size in configs:
                code=9 if not us or not hz else 4 if not 1<=size<=256 else 5 if span<size else 0
                ticks=(us*hz+999999)//1000000 if code==0 else 0
                slots=span//size if code==0 else 0
                prep.append(f'{us:x} {hz:x} {span:x} {size:x} {ticks:x} {slots:x} {code}')
            for mode,data in ((0,rows),(1,prep)):
                path=temp/f'input-{mode}';path.write_text('\n'.join(data)+'\n')
                image=temp/f'image-{mode}';self.compile(image,'ualink_arithmetic_tb',[f'-Pualink_arithmetic_tb.MODE={mode}'])
                run=subprocess.run(['vvp',str(image),'+vectors='+str(path)],capture_output=True,text=True,timeout=30)
                self.assertEqual(run.returncode,0,run.stdout+run.stderr)
                self.assertIn(f'PASS arithmetic MODE={mode} cases={len(data)}',run.stdout)

    def test_watchdog_boundaries(self):
        with tempfile.TemporaryDirectory() as temp:
            image=Path(temp)/'watchdog';self.compile(image,'ualink_watchdog_tb')
            run=subprocess.run(['vvp',str(image)],capture_output=True,text=True,timeout=10)
            self.assertEqual(run.returncode,0,run.stdout+run.stderr)
            self.assertIn('PASS watchdog',run.stdout)
