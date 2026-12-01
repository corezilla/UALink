"""P1 engineering model, NOT a UALink wire codec or normative DL state machine.

Single pooled-credit lane of transaction objects; ordered in-memory target;
abstract integrity/ACK fault injection. Logical clocks are arbitrary model ticks.
"""
from collections import Counter, OrderedDict, deque
from dataclasses import dataclass
import heapq
from typing import Callable


@dataclass(frozen=True)
class Request:
    tag: int
    op: str
    address: int
    length: int
    data: bytes = b""
    byte_enable: int | None = None

    def __post_init__(self):
        if not isinstance(self.data, bytes):
            raise TypeError("Replay payload must be immutable bytes")


@dataclass(frozen=True)
class Completion:
    tag: int
    status: str
    data: bytes = b""


class CreditPool:
    """Local resource budget; no UPLI credit wires, VC rules or encoded FC."""
    def __init__(self, **capacity: int):
        if any(not isinstance(n, int) or n < 0 for n in capacity.values()):
            raise ValueError("Invalid credit capacity")
        self.capacity = dict(capacity)
        self.free = dict(capacity)

    def reserve(self, amount: dict[str, int]) -> bool:
        self._validate(amount)
        if any(self.free[k] < n for k, n in amount.items()):
            return False
        for k, n in amount.items():
            self.free[k] -= n
        return True

    def release(self, amount: dict[str, int]) -> None:
        self._validate(amount)
        if any(self.free[k] + n > self.capacity[k] for k, n in amount.items()):
            raise AssertionError("Credit double return")
        for k, n in amount.items():
            self.free[k] += n

    def _validate(self, amount: dict[str, int]) -> None:
        if any(k not in self.capacity or not isinstance(n, int) or n < 0
               for k, n in amount.items()):
            raise ValueError("Invalid credit class/count")

    def reset(self) -> None:
        self.free = dict(self.capacity)


class MemoryTarget:
    """Project test window: byte writes, reads, little-endian aligned ADD64.

    Commit is immediate and visible before completion generation. No DDR/AXI
    timing, caches, coherence, address translation or UALink opcode encoding.
    """
    def __init__(self, size: int = 4096):
        if size <= 0:
            raise ValueError("Invalid memory size")
        self.data = bytearray(size)
        self.executions = Counter()

    def execute(self, request: Request) -> Completion:
        r = request
        if r.address < 0 or r.length <= 0 or r.address + r.length > len(self.data):
            return Completion(r.tag, "ADDRESS_ERROR")
        if r.op not in {"read", "write", "add64"}:
            return Completion(r.tag, "UNSUPPORTED")
        if r.op in {"write", "add64"} and len(r.data) != r.length:
            return Completion(r.tag, "LENGTH_ERROR")
        if r.op == "add64" and (r.length != 8 or r.address % 8 or r.byte_enable is not None):
            return Completion(r.tag, "ALIGNMENT_ERROR")
        if r.op == "read" and (r.data or r.byte_enable is not None):
            return Completion(r.tag, "LENGTH_ERROR")
        if r.op == "write" and r.byte_enable is not None and not 0 <= r.byte_enable < (1 << r.length):
            return Completion(r.tag, "MASK_ERROR")
        self.executions[r.op] += 1
        start, end = r.address, r.address + r.length
        if r.op == "read":
            return Completion(r.tag, "OK", bytes(self.data[start:end]))
        if r.op == "write":
            for i, value in enumerate(r.data):
                if r.byte_enable is None or (r.byte_enable >> i) & 1:
                    self.data[start + i] = value
            return Completion(r.tag, "OK")
        old = bytes(self.data[start:end])
        value = (int.from_bytes(old, "little") + int.from_bytes(r.data, "little")) % (1 << 64)
        self.data[start:end] = value.to_bytes(8, "little")
        return Completion(r.tag, "OK", old)


@dataclass
class Pending:
    payload: object
    attempts: int = 0
    last_sent: int | None = None


class LinkFault(RuntimeError):
    pass


class ReplayChannel:
    """Ordered objects with abstract ACK/retry; no wire sequence wrap or CRC.

    Actions at (sequence, attempt starting at 1): drop, corrupt, duplicate,
    drop_ack. Receiver advances sequence only after sink acceptance. Faults
    are model annotations, never serialized protocol flags.
    """
    ACTIONS = {"drop", "corrupt", "duplicate", "drop_ack"}

    def __init__(self, window=8, latency=2, timeout=12, max_attempts=16, faults=None):
        if window <= 0 or latency < 1 or timeout <= 2 * latency or max_attempts < 1:
            raise ValueError("Invalid model channel configuration")
        self.window, self.latency, self.timeout = window, latency, timeout
        self.max_attempts = max_attempts
        self.faults = {key: frozenset(actions) for key, actions in (faults or {}).items()}
        if any(not actions <= self.ACTIONS for actions in self.faults.values()):
            raise ValueError("Unknown fault action")
        self.stats = Counter()
        self.reset()

    def reset(self):
        self.pending: OrderedDict[int, Pending] = OrderedDict()
        self.events = []
        self.next_tx = self.next_rx = self.serial = 0
        self.failed = False

    def submit(self, payload) -> int | None:
        if self.failed:
            raise LinkFault("Channel requires coordinated reset")
        if len(self.pending) >= self.window:
            return None
        sequence = self.next_tx
        self.next_tx += 1
        self.pending[sequence] = Pending(payload)
        return sequence

    def _schedule(self, due, kind, sequence, payload=None, actions=frozenset()):
        self.serial += 1
        heapq.heappush(self.events, (due, self.serial, kind, sequence, payload, actions))

    def tick(self, now: int, deliver: Callable[[object], bool], allow_receive=True):
        if self.failed:
            raise LinkFault("Channel is faulted")
        while self.events and self.events[0][0] <= now:
            _, _, kind, seq, payload, actions = heapq.heappop(self.events)
            if kind == "ack":
                self.pending.pop(seq, None)
                continue
            if not allow_receive:
                self.stats["receiver_blocked"] += 1
                self._schedule(now + 1, kind, seq, payload, actions)
                continue
            if "corrupt" in actions:
                self.stats["integrity_error"] += 1
                continue
            if seq < self.next_rx:
                self.stats["duplicate_suppressed"] += 1
            elif seq > self.next_rx:
                self.stats["out_of_order_discard"] += 1
                continue
            else:
                if not deliver(payload):
                    self._schedule(now + 1, kind, seq, payload, actions)
                    continue
                self.next_rx += 1
                self.stats["delivered"] += 1
            if "drop_ack" not in actions:
                self._schedule(now + self.latency, "ack", seq)
            else:
                self.stats["ack_lost"] += 1
        # At most one emission per tick; replay starts with earliest due sequence.
        for seq, pending in self.pending.items():
            if pending.last_sent is not None and now - pending.last_sent < self.timeout:
                continue
            if pending.attempts == self.max_attempts:
                self.failed = True
                raise LinkFault("Retry budget exceeded; commit may be uncertain")
            pending.attempts += 1
            pending.last_sent = now
            self.stats["emitted"] += 1
            if pending.attempts > 1:
                self.stats["replayed"] += 1
            actions = self.faults.get((seq, pending.attempts), frozenset())
            if "drop" not in actions:
                self._schedule(now + self.latency, "data", seq, pending.payload, actions)
                if "duplicate" in actions:
                    self._schedule(now + self.latency + 1, "data", seq, pending.payload, actions)
            else:
                self.stats["dropped"] += 1
            break

    @property
    def idle(self):
        return not self.pending and not self.events


class EndpointModel:
    """One originator -> one remote target and response path.

    Response storage is reserved locally at admission to avoid unbounded
    completed responses. This is a project admission policy, not a wire FC
    algorithm. Request budget returns on target acceptance; response budget
    and tag return only after application consumption. Units for data are 64B.
    """
    def __init__(self, target=None, outstanding=16, req_cmd=16, req_data=64,
                 rsp_cmd=16, rsp_data=64, request_link=None, response_link=None):
        if not 1 <= outstanding <= 256:
            raise ValueError("Invalid outstanding bound")
        self.target = target if target is not None else MemoryTarget()
        self.limit = outstanding
        self.request_link = request_link if request_link is not None else ReplayChannel()
        self.response_link = response_link if response_link is not None else ReplayChannel()
        self.request_budget = CreditPool(cmd=req_cmd, data=req_data)
        self.response_budget = CreditPool(cmd=rsp_cmd, data=rsp_data)
        self.inflight: dict[int, Request] = {}
        self.accepted: set[int] = set()
        self.response_queue = deque()
        self.completions = deque()
        self.now = 0
        self.state = "ACTIVE"

    @staticmethod
    def costs(r: Request):
        request_data = (len(r.data) + 63) // 64
        response_data = (r.length + 63) // 64 if r.op in {"read", "add64"} else 0
        return {"cmd": 1, "data": request_data}, {"cmd": 1, "data": response_data}

    def submit(self, r: Request) -> bool:
        if self.state != "ACTIVE":
            return False
        if not 0 <= r.tag <= 255 or r.length <= 0 or r.length > 256:
            raise ValueError("Outside project model envelope")
        if r.tag in self.inflight:
            raise ValueError("Tag reused before completion consumption")
        if len(self.inflight) >= self.limit or len(self.request_link.pending) >= self.request_link.window:
            return False
        req, rsp = self.costs(r)
        if not self.request_budget.reserve(req):
            return False
        if not self.response_budget.reserve(rsp):
            self.request_budget.release(req)
            return False
        self.inflight[r.tag] = r
        sequence = self.request_link.submit(r)
        if sequence is None:
            raise AssertionError("Replay slot disappeared after admission")
        return True

    def _accept_request(self, request: Request) -> bool:
        if request.tag in self.accepted:
            raise AssertionError("Transaction reached target twice")
        response = self.target.execute(request)
        self.accepted.add(request.tag)
        self.request_budget.release(self.costs(request)[0])
        self.response_queue.append(response)
        return True

    def _accept_response(self, response: Completion) -> bool:
        if response.tag not in self.inflight or any(c.tag == response.tag for c in self.completions):
            raise AssertionError("Unknown or duplicate completion")
        self.completions.append(response)
        return True

    def step(self, request_receive=True, response_receive=True):
        if self.state != "ACTIVE":
            raise LinkFault("Endpoint requires reset")
        self.now += 1
        try:
            if self.response_queue:
                if self.response_link.submit(self.response_queue[0]) is not None:
                    self.response_queue.popleft()
            self.request_link.tick(self.now, self._accept_request, request_receive)
            self.response_link.tick(self.now, self._accept_response, response_receive)
        except LinkFault:
            self.state = "FAULT"
            raise
        self.check_invariants()

    def consume(self) -> Completion | None:
        if not self.completions:
            return None
        response = self.completions.popleft()
        request = self.inflight.pop(response.tag)
        self.response_budget.release(self.costs(request)[1])
        self.accepted.remove(response.tag)
        self.check_invariants()
        return response

    def reset(self) -> list[Completion]:
        """Coordinated model reset; no automatic transaction resubmission.

        Every unresolved transaction is conservatively UNKNOWN, including ones
        whose remote write may have committed. Target memory is retained.
        Event queues on BOTH paths are cleared; not a modeled standard reset.
        """
        abandoned = [Completion(tag, "UNKNOWN") for tag in self.inflight]
        self.request_link.reset()
        self.response_link.reset()
        self.inflight.clear()
        self.accepted.clear()
        self.response_queue.clear()
        self.completions.clear()
        self.request_budget.reset()
        self.response_budget.reset()
        self.state = "ACTIVE"
        return abandoned

    def check_invariants(self):
        for pool in (self.request_budget, self.response_budget):
            assert all(0 <= pool.free[k] <= pool.capacity[k] for k in pool.free)
        req_held = {"cmd": 0, "data": 0}
        rsp_held = {"cmd": 0, "data": 0}
        for tag, request in self.inflight.items():
            req, rsp = self.costs(request)
            for key in req_held:
                if tag not in self.accepted:
                    req_held[key] += req[key]
                rsp_held[key] += rsp[key]
        for pool, held in ((self.request_budget, req_held), (self.response_budget, rsp_held)):
            assert all(pool.free[k] + held[k] == pool.capacity[k] for k in held)
        assert self.accepted <= self.inflight.keys()
        assert len(self.inflight) <= self.limit

    @property
    def idle(self):
        return (not self.inflight and not self.response_queue and not self.completions
                and self.request_link.idle and self.response_link.idle)
