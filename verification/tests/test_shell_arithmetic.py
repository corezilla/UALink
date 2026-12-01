"""C02 independent vectors, address boundaries and numeric rejection tests."""
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'sw/lib'))
from ualtest import AbiError
from ualtest.arithmetic import (address_plan, elapsed_ticks, pattern_bytes,
                               transaction_address, validate_range, watchdog_ticks)

V = json.loads((ROOT / 'verification/vectors/coding_contract_vectors.json').read_text())


class ArithmeticTests(unittest.TestCase):
    def test_hand_specified_patterns(self):
        for v in V['patterns']:
            with self.subTest(id=v['id']):
                self.assertEqual(pattern_bytes(v['id'], v['seed'], v['base'], v['address'], v['bytes']).hex(), v['expected_hex'])

    def test_patterns_across_beat_and_byte_carry(self):
        # Independent byte-level oracle based on hex digits, not generated constants.
        for pattern_id in range(3):
            for address in (0xff, 0xfff, 0xffff, (1 << 64) - 256):
                seed = 0xa5b6c7d8
                data = pattern_bytes(pattern_id, seed, address - 1, address, 256)
                expected = []
                for a in range(address, address + 256):
                    if pattern_id == 0:
                        value = 0xd8
                    elif pattern_id == 1:
                        value = (seed + a - (address - 1)) % 256
                    else:
                        value = 0
                        digits = f'{a:016x}' + f'{seed:08x}'
                        for k in range(0, len(digits), 2):
                            value ^= int(digits[k:k+2], 16)
                    expected.append(value)
                self.assertEqual(data, bytes(expected))

    def test_round_up_and_timer_wrap(self):
        for v in V['timer_conversion']:
            self.assertEqual(watchdog_ticks(v['us'], v['hz']), v['ticks'])
        for v in V['timer_wrap']:
            self.assertEqual(elapsed_ticks(v['start'], v['now']), v['elapsed'])
        with self.assertRaises(AbiError):
            elapsed_ticks(0, 1 << 63)
        for us, hz in ((0, 100), (1, 0), (-1, 1), (1 << 32, 1), (1, 1 << 32), (True, 1)):
            with self.assertRaises(AbiError):
                watchdog_ticks(us, hz)

    def test_range_subtraction_and_limits(self):
        validate_range(63, 1, 64)
        validate_range(0, (1 << 64) - 1, (1 << 64) - 1)
        for offset, length, total in ((64, 1, 64), (65, 1, 64), (0, 0, 64),
                                      (-1, 1, 64), (63, 2, 64), (0, 1, True)):
            with self.assertRaises(AbiError):
                validate_range(offset, length, total)

    def test_rotating_address_discards_partial_last_slot(self):
        self.assertEqual(address_plan(0x1000, 130, 64, 5), 2)
        self.assertEqual([transaction_address(0x1000, 130, 64, 5, i) for i in range(5)],
                         [0x1000, 0x1040, 0x1000, 0x1040, 0x1000])
        self.assertEqual(transaction_address((1 << 64) - 1, 1, 1, 1, 0), (1 << 64) - 1)
        self.assertEqual(address_plan(0, 256, 256, 72057594037927935), 1)

    def test_invalid_addresses_counts_and_indices(self):
        for args in ((0, 63, 64, 1), ((1 << 64) - 1, 2, 1, 1), (0, 256, 0, 1),
                     (0, 1024, 257, 1), (0, 256, 256, 72057594037927936),
                     (0, 64, 64, 0), (0, 64, 64, -1)):
            with self.subTest(args=args), self.assertRaises(AbiError):
                address_plan(*args)
        for i in (5, -1, True):
            with self.assertRaises(AbiError):
                transaction_address(0x1000, 130, 64, 5, i)

    def test_invalid_pattern_envelopes(self):
        for args in ((3, 0, 0, 0, 1), (True, 0, 0, 0, 1), (0, -1, 0, 0, 1),
                     (0, 1 << 32, 0, 0, 1), (0, 0, 1, 0, 1),
                     (0, 0, 0, (1 << 64) - 1, 2), (0, 0, 0, 0, 257)):
            with self.subTest(args=args), self.assertRaises(AbiError):
                pattern_bytes(*args)


if __name__ == '__main__':
    unittest.main()
