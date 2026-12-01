import json
from pathlib import Path
import random
import unittest

from models.endpoint_model import (
    Completion, CreditPool, EndpointModel, LinkFault, MemoryTarget, ReplayChannel, Request,
)

ROOT = Path(__file__).resolve().parents[2]


def drain(model, limit=10000):
    responses = []
    for _ in range(limit):
        model.step()
        while (response := model.consume()) is not None:
            responses.append(response)
        if model.idle:
            return responses
    raise AssertionError("Model did not drain")


class P1ModelTests(unittest.TestCase):
    def test_hand_written_vectors(self):
        vectors = json.loads((ROOT / "verification/vectors/p1_transaction_vectors.json").read_text())
        target = MemoryTarget(vectors["memory_bytes"])
        model = EndpointModel(target)
        for tag, operation in enumerate(vectors["operations"]):
            r = Request(tag, operation["op"], operation["address"], operation["length"],
                        bytes.fromhex(operation["data"]), operation.get("byte_enable"))
            self.assertTrue(model.submit(r))
            self.assertEqual(drain(model), [Completion(tag, operation["status"], bytes.fromhex(operation["response"]))])
        self.assertEqual(target.data.hex(), vectors["final_memory"])

    def test_request_and_data_admission_is_atomic(self):
        model = EndpointModel(req_cmd=1, req_data=1, rsp_cmd=1)
        self.assertFalse(model.submit(Request(0, "write", 0, 128, b"a" * 128)))
        self.assertEqual(model.request_budget.free, {"cmd": 1, "data": 1})
        self.assertEqual(model.response_budget.free, model.response_budget.capacity)
        self.assertTrue(model.submit(Request(0, "write", 0, 64, b"b" * 64)))
        self.assertFalse(model.submit(Request(1, "write", 64, 1, b"c")))
        drain(model)
        self.assertEqual(model.request_budget.free, model.request_budget.capacity)

    def test_response_budget_rollback(self):
        model = EndpointModel(req_cmd=2, rsp_data=0)
        self.assertFalse(model.submit(Request(0, "read", 0, 64)))
        self.assertEqual(model.request_budget.free, model.request_budget.capacity)
        self.assertFalse(model.inflight)

    def test_completion_backpressure_holds_tag_and_response_storage(self):
        model = EndpointModel(outstanding=2, rsp_cmd=1)
        request = Request(9, "write", 0, 1, b"x")
        self.assertTrue(model.submit(request))
        for _ in range(25):
            model.step()
        self.assertEqual(len(model.completions), 1)
        self.assertEqual(model.request_budget.free, model.request_budget.capacity)
        self.assertEqual(model.response_budget.free["cmd"], 0)
        with self.assertRaises(ValueError):
            model.submit(request)
        self.assertFalse(model.submit(Request(10, "write", 1, 1, b"y")))
        self.assertEqual(model.consume(), Completion(9, "OK"))
        self.assertTrue(model.submit(request))
        drain(model)

    def test_credit_units_64_byte_boundaries(self):
        for length, credits in [(1, 1), (64, 1), (65, 2), (128, 2), (256, 4)]:
            with self.subTest(length=length):
                req, rsp = EndpointModel.costs(Request(0, "write", 0, length, b"x" * length))
                self.assertEqual(req["data"], credits)
                self.assertEqual(rsp["data"], 0)
                req, rsp = EndpointModel.costs(Request(0, "read", 0, length))
                self.assertEqual(req["data"], 0)
                self.assertEqual(rsp["data"], credits)

    def test_outstanding_and_replay_window_are_independent_limits(self):
        model = EndpointModel(outstanding=3, request_link=ReplayChannel(window=1))
        self.assertTrue(model.submit(Request(0, "read", 0, 1)))
        self.assertFalse(model.submit(Request(1, "read", 0, 1)))
        drain(model)
        model = EndpointModel(outstanding=1, request_link=ReplayChannel(window=8))
        self.assertTrue(model.submit(Request(0, "read", 0, 1)))
        self.assertFalse(model.submit(Request(1, "read", 0, 1)))

    def test_corruption_drop_duplicate_and_lost_ack_do_not_repeat_atomic(self):
        for actions in [("drop",), ("corrupt",), ("duplicate",), ("drop_ack",), ("duplicate", "drop_ack")]:
            with self.subTest(actions=actions):
                target = MemoryTarget()
                model = EndpointModel(target, request_link=ReplayChannel(faults={(0, 1): actions}))
                self.assertTrue(model.submit(Request(0, "add64", 0, 8, (7).to_bytes(8, "little"))))
                self.assertEqual(drain(model), [Completion(0, "OK", b"\0" * 8)])
                self.assertEqual(target.executions["add64"], 1)
                self.assertEqual(bytes(target.data[:8]), b"\x07" + b"\0" * 7)

    def test_response_replay_delivers_one_completion(self):
        model = EndpointModel(response_link=ReplayChannel(faults={(0, 1): ("duplicate", "drop_ack")}))
        self.assertTrue(model.submit(Request(4, "read", 0, 8)))
        self.assertEqual(drain(model), [Completion(4, "OK", b"\0" * 8)])
        self.assertGreater(model.response_link.stats["duplicate_suppressed"], 0)

    def test_tag_reuse_after_completion_while_old_link_ack_is_pending(self):
        model = EndpointModel(request_link=ReplayChannel(faults={(0, 1): ("drop_ack",)}))
        self.assertTrue(model.submit(Request(7, "add64", 0, 8, (1).to_bytes(8, "little"))))
        for _ in range(10):
            model.step()
            if model.completions:
                break
        self.assertEqual(model.consume(), Completion(7, "OK", b"\0" * 8))
        self.assertIn(0, model.request_link.pending)
        self.assertTrue(model.submit(Request(7, "add64", 0, 8, (2).to_bytes(8, "little"))))
        self.assertEqual(drain(model), [Completion(7, "OK", (1).to_bytes(8, "little"))])
        self.assertEqual(model.target.executions["add64"], 2)
        self.assertEqual(model.target.data[0], 3)

    def test_gap_preserves_same_address_order(self):
        target = MemoryTarget()
        model = EndpointModel(target, request_link=ReplayChannel(faults={(0, 1): ("drop",)}))
        for r in [Request(0, "write", 0, 1, b"a"), Request(1, "write", 0, 1, b"b"), Request(2, "read", 0, 1)]:
            self.assertTrue(model.submit(r))
        responses = drain(model)
        self.assertEqual(responses[-1], Completion(2, "OK", b"b"))
        self.assertGreater(model.request_link.stats["out_of_order_discard"], 0)
        self.assertEqual(target.executions["write"], 2)

    def test_reset_before_remote_commit(self):
        model = EndpointModel()
        self.assertTrue(model.submit(Request(0, "write", 0, 1, b"z")))
        model.step(request_receive=False)
        self.assertEqual(model.reset(), [Completion(0, "UNKNOWN")])
        self.assertEqual(model.target.data[0], 0)
        self.assertTrue(model.idle)
        self.assertTrue(model.submit(Request(0, "read", 0, 1)))
        self.assertEqual(drain(model), [Completion(0, "OK", b"\0")])

    def test_reset_after_commit_does_not_claim_rollback(self):
        model = EndpointModel()
        self.assertTrue(model.submit(Request(0, "add64", 0, 8, (1).to_bytes(8, "little"))))
        for _ in range(5):
            model.step(response_receive=False)
        self.assertEqual(model.target.executions["add64"], 1)
        self.assertEqual(model.reset(), [Completion(0, "UNKNOWN")])
        self.assertEqual(model.target.data[0], 1)
        for _ in range(30):
            model.step()
        self.assertIsNone(model.consume())
        self.assertTrue(model.idle)

    def test_retry_exhaustion_requires_explicit_reset(self):
        channel = ReplayChannel(max_attempts=2, faults={(0, 1): ("drop_ack",), (0, 2): ("drop_ack",)})
        model = EndpointModel(request_link=channel)
        self.assertTrue(model.submit(Request(0, "add64", 0, 8, (1).to_bytes(8, "little"))))
        with self.assertRaises(LinkFault):
            for _ in range(100):
                model.step(response_receive=False)
        self.assertEqual(model.state, "FAULT")
        self.assertFalse(model.submit(Request(1, "read", 0, 1)))
        self.assertEqual(model.reset(), [Completion(0, "UNKNOWN")])
        self.assertEqual(model.target.executions["add64"], 1)
        model.check_invariants()

    def test_errors_do_not_modify_memory_or_leak_credit(self):
        model = EndpointModel(MemoryTarget(32))
        cases = [Request(0, "read", 31, 2), Request(1, "write", 0, 2, b"a"),
                 Request(2, "write", 0, 1, b"a", 2), Request(3, "add64", 1, 8, b"\0" * 8),
                 Request(4, "unsupported", 0, 1)]
        statuses = ["ADDRESS_ERROR", "LENGTH_ERROR", "MASK_ERROR", "ALIGNMENT_ERROR", "UNSUPPORTED"]
        for r, status in zip(cases, statuses):
            self.assertTrue(model.submit(r))
            self.assertEqual(drain(model), [Completion(r.tag, status)])
        self.assertEqual(model.target.data, bytearray(32))
        model.check_invariants()

    def test_double_credit_return_is_detected(self):
        pool = CreditPool(cmd=1)
        self.assertTrue(pool.reserve({"cmd": 1}))
        pool.release({"cmd": 1})
        with self.assertRaises(AssertionError):
            pool.release({"cmd": 1})

    def test_invalid_config_and_mutable_payload_rejected(self):
        with self.assertRaises(ValueError):
            ReplayChannel(latency=4, timeout=8)
        with self.assertRaises(ValueError):
            ReplayChannel(faults={(0, 1): ("unknown",)})
        with self.assertRaises(TypeError):
            Request(0, "write", 0, 1, bytearray(b"a"))
        with self.assertRaises(ValueError):
            EndpointModel().submit(Request(0, "read", 0, 257))
        with self.assertRaises(ValueError):
            EndpointModel().submit(Request(256, "read", 0, 1))
        with self.assertRaises(ValueError):
            EndpointModel(outstanding=257)

    def test_randomized_transactions_with_independent_byte_scoreboard(self):
        for seed in range(8):
            with self.subTest(seed=seed):
                rng = random.Random(seed)
                model = EndpointModel(MemoryTarget(512), request_link=ReplayChannel(
                    faults={(0, 1): ("drop_ack",), (3, 1): ("corrupt",), (5, 1): ("duplicate",), (8, 1): ("drop",)}),
                    response_link=ReplayChannel(faults={(2, 1): ("drop_ack",)}))
                oracle = bytearray(512)
                expected = {}
                submitted = received = 0
                queued = None
                for tick in range(20000):
                    if submitted < 200:
                        if queued is None:
                            address = rng.randrange(0, 56) * 8
                            op = rng.choice(["read", "write", "add64"])
                            length = rng.choice([1, 8, 64]) if op != "add64" else 8
                            data = rng.randbytes(length) if op != "read" else b""
                            mask = rng.getrandbits(length) if op == "write" else None
                            queued = Request(submitted, op, address, length, data, mask)
                        if model.submit(queued):
                            r = queued
                            old = bytes(oracle[r.address:r.address + r.length])
                            response = b""
                            if r.op == "read":
                                response = old
                            elif r.op == "write":
                                for i in range(r.length):
                                    if (r.byte_enable >> i) & 1:
                                        oracle[r.address + i] = r.data[i]
                            else:
                                response = old
                                value = (int.from_bytes(old, "little") + int.from_bytes(r.data, "little")) & 0xffffffffffffffff
                                oracle[r.address:r.address + 8] = value.to_bytes(8, "little")
                            expected[r.tag] = Completion(r.tag, "OK", response)
                            submitted += 1
                            queued = None
                    model.step(request_receive=rng.random() > .2, response_receive=rng.random() > .25)
                    if rng.random() > .3:
                        while (actual := model.consume()) is not None:
                            self.assertIn(actual.tag, expected)
                            self.assertEqual(actual, expected.pop(actual.tag))
                            received += 1
                    if submitted == 200 and model.idle:
                        break
                self.assertTrue(model.idle, (seed, tick))
                self.assertEqual(received, 200)
                self.assertFalse(expected)
                self.assertEqual(model.target.data, oracle)

    def test_two_directions_progress_with_independent_stalls(self):
        a_memory, b_memory = MemoryTarget(), MemoryTarget()
        a_to_b = EndpointModel(b_memory)
        b_to_a = EndpointModel(a_memory)
        self.assertTrue(a_to_b.submit(Request(0, "write", 0, 1, b"A")))
        self.assertTrue(b_to_a.submit(Request(0, "write", 0, 1, b"B")))
        for tick in range(50):
            a_to_b.step(request_receive=tick > 10)
            b_to_a.step(response_receive=tick > 5)
        self.assertEqual(a_to_b.consume(), Completion(0, "OK"))
        self.assertEqual(b_to_a.consume(), Completion(0, "OK"))
        self.assertEqual(a_memory.data[0], ord("B"))
        self.assertEqual(b_memory.data[0], ord("A"))


if __name__ == "__main__":
    unittest.main()
