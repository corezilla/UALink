"""Build receipt negative vectors and actual Git tag/clean-tree gating, no Vivado."""
import hashlib
import importlib.util
from pathlib import Path
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('build_inputs',ROOT/'scripts/check_optical_build_inputs.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)

class BuildInputTests(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.root=Path(self.temp.name)
    def receipt(self,text):
        p=self.root/'receipt';p.write_text(text);return p
    def test_known_namespace_and_exact_bytes(self):
        source=self.root/'source';source.write_bytes(b'actual source')
        digest=hashlib.sha256(source.read_bytes()).hexdigest()
        p=self.receipt(f'{digest} UALink/source\n')
        self.assertEqual(m.verify_receipt(p,dict(UALink=self.root)),1)
        source.write_bytes(b'changed source')
        with self.assertRaises(ValueError):m.verify_receipt(p,dict(UALink=self.root))
    def test_unknown_absolute_escape_symlink_and_conflicting_hash_rejected(self):
        sha='0'*64
        for key in ('UNRECOGNIZED/file','/absolute','UALink/../outside','UALink//absolute'):
            with self.subTest(key=key),self.assertRaises(ValueError):m.verify_receipt(self.receipt(f'{sha} {key}\n'),dict(UALink=self.root))
        outside=self.root.parent/'escape';(self.root/'escape').symlink_to(outside)
        with self.assertRaises(ValueError):m.checked_path(self.root,'escape')
        with self.assertRaises(ValueError):m.rows(self.receipt(f'{sha} UALink/file\n'+f'{"1"*64} UALink/file\n'))
        for text in ('','malformed\n',f'{sha} a file\n'):
            with self.assertRaises(ValueError):m.rows(self.receipt(text))
    def test_historical_one_script_row_is_explicit_not_wildcard(self):
        script=self.root/'scripts/ma_x3_optical_dma_bd.tcl';script.parent.mkdir();script.write_text('frozen')
        sha=hashlib.sha256(script.read_bytes()).hexdigest()
        self.assertEqual(m.verify_receipt(self.receipt(f'{sha} scripts/ma_x3_optical_dma_bd.tcl\n'),dict(UALink=self.root)),1)
        with self.assertRaises(ValueError):m.verify_receipt(self.receipt(f'{sha} scripts/other.tcl\n'),dict(UALink=self.root))
    def test_actual_annotated_tag_clean_checkout_and_HEAD_identity(self):
        repo=self.root/'repo';repo.mkdir()
        def git(*args):return subprocess.check_output(['git','-C',str(repo),*args],stderr=subprocess.DEVNULL,text=True).strip()
        git('init','-q');git('config','user.name','fixture');git('config','user.email','fixture@example.invalid')
        p=repo/'source';p.write_text('v1');git('add','source');git('commit','-qm','first')
        git('tag','-a','ualink-fixture','-m','candidate');expected=git('rev-parse','HEAD')
        self.assertEqual(m.verify_release(repo,'ualink-fixture'),expected)
        git('tag','ualink-lightweight')
        with self.assertRaises(ValueError):m.verify_release(repo,'ualink-lightweight')
        p.write_text('dirty')
        with self.assertRaises(ValueError):m.verify_release(repo,'ualink-fixture')
        git('add','source');git('commit','-qm','second')
        with self.assertRaises(ValueError):m.verify_release(repo,'ualink-fixture')
    def test_Tcl_complete_and_no_legacy_idle_implementation_called(self):
        script=ROOT/'scripts/ma_x3_optical_dma_full_build.tcl'
        command='set f [open {'+str(script)+'}]; set text [read $f]; close $f; puts [info complete $text]\n'
        result=subprocess.run(['tclsh'],input=command,text=True,capture_output=True,check=True)
        self.assertEqual(result.stdout.strip(),'1')
        text=script.read_text()
        self.assertIn('ma_x3_optical_dma_bd.tcl',text);self.assertNotIn('ma_x3_optical_platform_impl.tcl',text)
        self.assertLess(text.index('check_optical_build_inputs.py'),text.index('source $c37_root/scripts/ma_x3_optical_dma_bd.tcl'))
