"""C02 pure engineering arithmetic. No MMIO, device memory or protocol encoding."""
from . import _abi_generated as A
from .abi import AbiError

U64_MAX = (1 << 64) - 1


def _uint(name, value, bits=64, *, positive=False):
    if type(value) is not int or not (1 if positive else 0) <= value < 1 << bits:
        raise AbiError(f'{name} is outside unsigned {bits}-bit range')
    return value


def watchdog_ticks(us, hz):
    """Ceiling conversion; caller binds the actual continuously running timer."""
    _uint('us', us, 32, positive=True)
    _uint('hz', hz, 32, positive=True)
    ticks = (us * hz + 999999) // 1000000
    if not 1 <= ticks < 1 << 63:
        raise AbiError('watchdog exceeds the unambiguous timer interval')
    return ticks


def elapsed_ticks(start, now):
    """Modulo delta; validity requires a wait shorter than half the timer period."""
    _uint('start', start)
    _uint('now', now)
    delta = (now - start) & U64_MAX
    if delta >= 1 << 63:
        raise AbiError('timer interval is ambiguous')
    return delta


def validate_range(offset, length, total):
    """Subtraction-based window check; positive length and exclusive end."""
    _uint('offset', offset)
    _uint('length', length, positive=True)
    _uint('total', total)
    if offset > total or length > total - offset:
        raise AbiError('range exceeds the assigned window')


def address_plan(base, span, transfer_bytes, transaction_count):
    """Validate the rotating READ/WRITE plan and return its complete-slot count."""
    _uint('base', base)
    _uint('span', span, positive=True)
    _uint('transfer_bytes', transfer_bytes, 32, positive=True)
    _uint('transaction_count', transaction_count, positive=True)
    if transfer_bytes > 256:
        raise AbiError('transfer exceeds the engineering envelope')
    validate_range(0, transfer_bytes, span)
    if span - 1 > U64_MAX - base:
        raise AbiError('remote aperture overflows the address space')
    if transaction_count > U64_MAX // transfer_bytes:
        raise AbiError('payload byte counter would overflow')
    return span // transfer_bytes


def transaction_address(base, span, transfer_bytes, transaction_count, index):
    slots = address_plan(base, span, transfer_bytes, transaction_count)
    _uint('index', index)
    if index >= transaction_count:
        raise AbiError('transaction index exceeds the finite job')
    return base + (index % slots) * transfer_bytes


def pattern_bytes(pattern_id, seed, remote_base, address, length):
    """Deterministic bytes at logical addresses, independent of response payload."""
    _uint('seed', seed, 32)
    _uint('remote_base', remote_base)
    _uint('address', address)
    _uint('length', length, 32, positive=True)
    if length > 256 or address < remote_base or length - 1 > U64_MAX - address:
        raise AbiError('pattern range is outside the engineering envelope')
    # bool must not be silently accepted as pattern 0/1.
    _uint('pattern_id', pattern_id, 16)
    if pattern_id not in (A.PATTERN_CONSTANT_LOW_SEED_BYTE,
                          A.PATTERN_INCREMENT_FROM_LOGICAL_BASE,
                          A.PATTERN_XOR_ADDRESS_BYTES_AND_SEED_BYTES):
        raise AbiError('unknown pattern')
    out = bytearray(length)
    seed_xor = 0
    for b in seed.to_bytes(4, 'little'):
        seed_xor ^= b
    for k in range(length):
        logical_address = address + k
        if pattern_id == A.PATTERN_CONSTANT_LOW_SEED_BYTE:
            value = seed & 255
        elif pattern_id == A.PATTERN_INCREMENT_FROM_LOGICAL_BASE:
            value = (seed + logical_address - remote_base) & 255
        else:
            value = seed_xor
            for b in logical_address.to_bytes(8, 'little'):
                value ^= b
        out[k] = value
    return bytes(out)
