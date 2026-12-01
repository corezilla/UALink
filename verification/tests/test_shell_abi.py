"""C01 independent wire-layout fixtures and negative host-codec tests."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'sw/lib'))
from ualtest import AbiError, decode_descriptor, decode_result, encode_descriptor, encode_result, validate_identity
from ualtest import _abi_generated as A

# Hand-transcribed LE fields from ABI table, not emitted by the serializer/generator.
DESC_HEX = (
    '0100400002000500' '0807060504030201' '8877665544332211' '2000000000000000'
    '0300000000000000' '41000000efcdab89' '02000200e8030000' '0000000000000000'
)
DESC = dict(operation=2, flags=5, run_id=0x0102030405060708,
            remote_address=0x1122334455667788, local_offset=32, transaction_count=3,
            transfer_bytes=65, seed=0x89abcdef, max_outstanding=2,
            pattern_id=2, timeout_us=1000, atomic_operand=0)
RESULT_HEX = (
    '0100800002000000' '0807060504030201' '0300000000000000' '0300000000000000'
    'c300000000000000' '0100000000000000' '0a00000000000000' '1400000000000000'
    '8877665544332211' '0200000001000000' '0102030405060708' '090a0b0c0d0e0f10'
    '0000000000000000' '0000000000000000' 'c300000000000000' '0f00000000000000'
)
RESULT = dict(status=2, run_id=0x0102030405060708, issued=3, completed=3,
              verified_bytes=195, mismatch_count=1, start_tick=10, end_tick=20,
              first_error_address=0x1122334455667788, first_error_local_tag=2,
              error_code=1, expected_low64=0x0807060504030201,
              actual_low64=0x100f0e0d0c0b0a09, unresolved_count=0,
              tx_payload_bytes=0, rx_payload_bytes=195, flags=15)


class AbiTests(unittest.TestCase):
    def test_literal_descriptor_encode(self):
        self.assertEqual(encode_descriptor(DESC), bytes.fromhex(DESC_HEX))

    def test_literal_descriptor_decode(self):
        actual = decode_descriptor(bytes.fromhex(DESC_HEX))
        self.assertEqual(actual, dict(DESC, format_version=1, descriptor_bytes=64))

    def test_literal_result_encode(self):
        self.assertEqual(encode_result(RESULT), bytes.fromhex(RESULT_HEX))

    def test_literal_result_decode(self):
        self.assertEqual(decode_result(bytes.fromhex(RESULT_HEX)),
                         dict(RESULT, format_version=1, result_bytes=128, reserved=0))

    def test_byte_buffers_and_exact_lengths(self):
        expected = dict(DESC, format_version=1, descriptor_bytes=64)
        for source in (bytearray.fromhex(DESC_HEX), memoryview(bytes.fromhex(DESC_HEX))):
            self.assertEqual(decode_descriptor(source), expected)
        for source in (b'', bytes(63), bytes(65), '0100', 64):
            with self.subTest(source_type=type(source)), self.assertRaises(AbiError):
                decode_descriptor(source)
        for n in (0, 127, 129):
            with self.assertRaises(AbiError):
                decode_result(bytes(n))

    def test_complete_fresh_descriptor_required(self):
        d = dict(DESC)
        del d['seed']
        for source in (d, dict(DESC, typo=1), dict(DESC, run_id=-1),
                       dict(DESC, run_id=1 << 64), dict(DESC, seed=True),
                       dict(DESC, seed=1.5), dict(DESC, seed='1')):
            with self.subTest(source=source), self.assertRaises(AbiError):
                encode_descriptor(source)
        self.assertEqual(DESC['seed'], 0x89abcdef)  # caller input was not changed

    def test_headers_flags_enums_and_reserved(self):
        for overrides in ({'format_version': 2}, {'descriptor_bytes': 128},
                          {'operation': 0}, {'pattern_id': 3}, {'flags': 8}):
            with self.subTest(overrides=overrides), self.assertRaises(AbiError):
                encode_descriptor(dict(DESC, **overrides))
        for offset, value in ((0, 2), (2, 63), (4, 0), (6, 8), (50, 3)):
            wire = bytearray.fromhex(DESC_HEX)
            wire[offset] = value
            with self.assertRaises(AbiError):
                decode_descriptor(wire)
        for overrides in ({'format_version': 2}, {'result_bytes': 64}, {'reserved': 1},
                          {'flags': 32}, {'status': 0}, {'error_code': 9}):
            with self.subTest(overrides=overrides), self.assertRaises(AbiError):
                encode_result(dict(RESULT, **overrides))
        for offset, value in ((0, 2), (2, 64), (4, 0), (76, 9), (120, 32), (124, 1)):
            wire = bytearray.fromhex(RESULT_HEX)
            wire[offset] = value
            with self.assertRaises(AbiError):
                decode_result(wire)

    def test_exact_identity(self):
        identity = dict(shell_id=0x55415331, abi_version=0x10004,
                        csr_bytes=8192, descriptor_bytes=64, result_bytes=128)
        validate_identity(**identity)
        for key, value in (('shell_id', 0), ('abi_version', 0x10003),
                           ('abi_version', 0x10005), ('csr_bytes', 4096),
                           ('descriptor_bytes', 128), ('result_bytes', 64),
                           ('csr_bytes', -1), ('abi_version', True)):
            with self.subTest(key=key, value=value), self.assertRaises(AbiError):
                validate_identity(**dict(identity, **{key: value}))

    def test_generated_products_match_source(self):
        subprocess.run([sys.executable, str(ROOT / 'scripts/generate_shell_abi.py'), '--check'],
                       check=True, cwd=ROOT)
        source = json.loads((ROOT / 'sw/abi/shell_abi_v0_4.json').read_text())
        for reg in source['registers']:
            self.assertEqual(getattr(A, 'REG_' + reg['name']), reg['offset'])
            if reg['bits'] == 64:
                self.assertEqual(getattr(A, 'REG_' + reg['name'] + '_HI'), reg['offset'] + 4)

    def test_c_header_compiles(self):
        import shutil
        compiler = shutil.which('cc')
        if not compiler:
            self.skipTest('C compiler unavailable')
        code = '''#include "ualink_shell_abi.h"
_Static_assert(UALINK_ABI_VERSION == 0x00010004, "ABI");
_Static_assert(UALINK_DESCRIPTOR_BYTES == 64, "descriptor");
_Static_assert(UALINK_RESULT_BYTES == 128, "result");
_Static_assert(UALINK_REG_TARGET_COMMAND == 0x128, "target");
_Static_assert(UALINK_REG_REMOTE_SPAN_HI == 0x114, "high word");
int main(void) { return 0; }
'''
        with tempfile.TemporaryDirectory() as temp:
            p = Path(temp) / 'header.c'
            p.write_text(code)
            subprocess.run([compiler, '-std=c11', '-Wall', '-Wextra', '-Werror',
                            '-I', str(ROOT / 'sw/include'), '-fsyntax-only', str(p)], check=True)


if __name__ == '__main__':
    unittest.main()
