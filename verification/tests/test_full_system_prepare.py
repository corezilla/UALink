"""Committed input freeze must not leak a dirty HIFM workspace into a board run."""
from pathlib import Path
import importlib.util
import json
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('freeze',ROOT/'scripts/prepare_ma_x3_full_system.py')
freeze=importlib.util.module_from_spec(spec);spec.loader.exec_module(freeze)
class FreezeTests(unittest.TestCase):
    def make_repo(self,path,hifm):
        path.mkdir();subprocess.run(['git','init','-q',str(path)],check=True)
        files={'VERSION':'0.1.4\n','firmware/acu-fpga/rtl.v':'committed HIFM\n'} if hifm else {'rtl/leaf.sv':'committed UALink\n','scripts/entry.tcl':'puts ok\n','sw/abi/layout.json':'{}\n'}
        for name,data in files.items():p=path/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_text(data)
        subprocess.run(['git','-C',str(path),'add','.'],check=True)
        subprocess.run(['git','-C',str(path),'-c','user.name=Fixture','-c','user.email=fixture@example.invalid','commit','-qm','fixture'],check=True)
    def test_dirty_worktrees_are_excluded_and_hashes_are_exact(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp);h=p/'h';u=p/'u';self.make_repo(h,True);self.make_repo(u,False)
            (h/'firmware/acu-fpga/rtl.v').write_text('uncommitted change')
            (u/'rtl/untracked.sv').write_text('untracked')
            manifest=freeze.prepare(h,u,p/'bundle','HEAD','HEAD')
            self.assertEqual((p/'bundle/HIFM/firmware/acu-fpga/rtl.v').read_text(),'committed HIFM\n')
            self.assertFalse((p/'bundle/UALink/rtl/untracked.sv').exists())
            for repo in ('HIFM','UALink'):
                for item in manifest[repo]['files']:
                    import hashlib
                    self.assertEqual(hashlib.sha256((p/'bundle'/repo/item['path']).read_bytes()).hexdigest(),item['sha256'])
            self.assertEqual(json.loads((p/'bundle/inputs.json').read_text())['signoff'],'NOT_RUN')
            with self.assertRaises(ValueError):freeze.prepare(h,u,p/'bundle','HEAD','HEAD')
    def test_invalid_revision_creates_no_bundle(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp);h=p/'h';u=p/'u';self.make_repo(h,True);self.make_repo(u,False)
            with self.assertRaises(subprocess.CalledProcessError):freeze.prepare(h,u,p/'bundle','absent','HEAD')
            self.assertFalse((p/'bundle').exists())

    def test_committed_version_and_modified_source_are_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp);h=p/'h';u=p/'u';self.make_repo(h,True);self.make_repo(u,False)
            freeze.prepare(h,u,p/'bundle','HEAD','HEAD');freeze.verify(p/'bundle')
            (p/'bundle/UALink/rtl/leaf.sv').write_text('changed after upload')
            with self.assertRaisesRegex(ValueError,'source drift'):freeze.verify(p/'bundle')
            (h/'VERSION').write_text('0.1.3\n')
            subprocess.run(['git','-C',str(h),'add','VERSION'],check=True)
            subprocess.run(['git','-C',str(h),'-c','user.name=Fixture','-c','user.email=fixture@example.invalid','commit','-qm','old version'],check=True)
            with self.assertRaisesRegex(ValueError,'0.1.4'):freeze.prepare(h,u,p/'bad','HEAD','HEAD')
            self.assertFalse((p/'bad').exists())
