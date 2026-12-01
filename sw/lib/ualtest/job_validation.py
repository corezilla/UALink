"""Finite-job parameter checks only; no authority, visibility or submission proof."""
from collections.abc import Mapping
from . import _abi_generated as A
from .abi import AbiError, encode_descriptor, decode_descriptor
from .arithmetic import _uint, U64_MAX, address_plan, validate_range, watchdog_ticks


class UnsupportedJob(AbiError):
    """Well-formed input requests a capability outside the supplied build/envelope."""


_CONTEXT = {'capabilities', 'max_outstanding', 'max_transfer_bytes', 'timer_hz',
            'remote_span', 'drain_timeout_us', 'staged_offset', 'staged_bytes',
            'address_alignment', 'length_alignment'}


def validate_job(descriptor, context, *, atomic_initial=None):
    """Return a frozen parameter plan. Caller supplies actual build/resource facts.

    descriptor has the existing ABI codec's field names; context must contain
    exactly _CONTEXT. atomic_initial is a caller-provided staged value, not a
    substitute for coherently reading it or initializing the remote target.
    """
    d = decode_descriptor(encode_descriptor(descriptor))
    if not isinstance(context, Mapping) or set(context) != _CONTEXT:
        raise AbiError('context must contain exactly: ' + ', '.join(sorted(_CONTEXT)))
    c = dict(context)
    for name in _CONTEXT:
        _uint(name, c[name], 64)
    for name, width, upper in [('max_outstanding', 16, 128), ('max_transfer_bytes', 32, 256)]:
        _uint(name, c[name], width, positive=True)
        if c[name] > upper:
            raise UnsupportedJob(name + ' exceeds this engineering implementation')
    if c['capabilities'] & ~A.CAP_MASK:
        raise UnsupportedJob('unknown build capability bits')
    for name in ('address_alignment', 'length_alignment'):
        value = c[name]
        if not 1 <= value <= 256 or value & (value-1):
            raise AbiError(name + ' must be a power of two in 1..256')
    # Validate even unused resource metadata. Zero staged size is legal if unused.
    if c['staged_bytes'] and c['staged_bytes']-1 > U64_MAX-c['staged_offset']:
        raise AbiError('staged subregion overflows the address space')
    timeout_ticks = watchdog_ticks(d['timeout_us'], c['timer_hz'])
    drain_ticks = watchdog_ticks(c['drain_timeout_us'], c['timer_hz'])
    count, size, op = d['transaction_count'], d['transfer_bytes'], d['operation']
    _uint('transaction_count', count, positive=True)
    _uint('transfer_bytes', size, 32, positive=True)
    _uint('max_outstanding', d['max_outstanding'], 16, positive=True)
    if size > c['max_transfer_bytes'] or d['max_outstanding'] > c['max_outstanding']:
        raise UnsupportedJob('job exceeds supplied transfer/concurrency limit')
    if d['remote_address'] % c['address_alignment'] or size % c['length_alignment']:
        raise UnsupportedJob('job violates the supplied profile alignment')
    if op == A.OP_LOCAL_RAM_BIST:
        raise UnsupportedJob('LOCAL_RAM_BIST execution contract is not frozen')
    cap = A.CAP_ADD64_TEST if op == A.OP_ADD64 else A.CAP_READ_WRITE_TEST
    required = cap | A.CAP_TEST_MAILBOX
    if c['capabilities'] & required != required:
        raise UnsupportedJob('required mailbox or operation capability is absent')
    slots = address_plan(d['remote_address'], c['remote_span'], size, count)
    uses_staged = bool(d['flags'] & A.DESC_FLAG_USE_STAGED_PAYLOAD) or op == A.OP_ADD64
    if uses_staged:
        if not c['capabilities'] & A.CAP_HIFM_DDR_REGION:
            raise UnsupportedJob('staged data requires the assigned DDR-region capability')
        if d['local_offset'] < c['staged_offset']:
            raise AbiError('local_offset precedes the staged subregion')
        validate_range(d['local_offset']-c['staged_offset'], size, c['staged_bytes'])
    if op == A.OP_ADD64:
        if size != 8 or d['remote_address'] % 8 or d['atomic_operand'] != 1 or count > 4096:
            raise UnsupportedJob('ADD64 requires aligned 8B, operand=1 and count<=4096')
        _uint('atomic_initial', atomic_initial)
        if count > U64_MAX-atomic_initial:
            raise UnsupportedJob('ADD64 initial+count must not wrap')
        slots = 1  # ADD64 always targets the same address, independent of span.
    else:
        if count > 1 and slots > 1 and size % c['address_alignment']:
            raise UnsupportedJob('rotating address stride violates profile alignment')
        if d['atomic_operand'] != 0:
            raise AbiError('non-atomic operation must have atomic_operand=0')
        if atomic_initial is not None:
            raise AbiError('atomic_initial is only valid for ADD64')
    return {'descriptor': d, 'context': c, 'slot_count': slots,
            'payload_bytes': count*size, 'timeout_ticks': timeout_ticks,
            'drain_timeout_ticks': drain_ticks, 'staged_bytes_required': size if uses_staged else 0,
            'atomic_initial': atomic_initial}
