import unittest
from models.buffer_budget import calculate


class BudgetTests(unittest.TestCase):
    def test_100g_two_microsecond_scenario(self):
        result = calculate()
        self.assertEqual(result["raw_flight_bytes"], 25000)
        self.assertEqual(result["required_replay_flits_with_margin"], 79)
        self.assertEqual(result["selected_replay_flits"], 128)
        self.assertEqual(result["replay_bytes"], 81920)
        self.assertEqual(result["transaction_slots_lower_bound"], 98)
        self.assertEqual(result["app_capacity_gbit_s"], 128)
        self.assertEqual(result["total_storage_bytes"], 165248)

    def test_latency_and_rate_increase_storage_demand(self):
        a = calculate(rate_gbit_s=100, ack_rtt_us=1)
        b = calculate(rate_gbit_s=100, ack_rtt_us=2)
        c = calculate(rate_gbit_s=200, ack_rtt_us=2)
        self.assertEqual(b["raw_flight_bytes"], 2 * a["raw_flight_bytes"])
        self.assertEqual(c["replay_bytes"], 2 * b["replay_bytes"])

    def test_invalid_inputs_rejected(self):
        for inputs in [{"rate_gbit_s": 0}, {"margin": .5}, {"ack_rtt_us": -1}]:
            with self.assertRaises(ValueError):
                calculate(**inputs)
