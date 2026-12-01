"""C06 independent host byte scatter/gather oracle. Never performs device I/O."""
from collections.abc import Mapping
from dataclasses import dataclass
from .abi import AbiError
from .arithmetic import address_plan


@dataclass(frozen=True)
class Fragment:
    word_address: int
    logical_offset: int
    word_offset: int
    chunk_bytes: int
    byte_mask: int


@dataclass(frozen=True)
class WordWrite:
    word_address: int
    data: bytes
    byte_enable: int


def plan_fragments(address, length, word_bytes=64):
    """Plan complete aligned words; callers must authorize the full footprint."""
    if type(word_bytes) is not int or word_bytes not in (1, 2, 4, 8, 16, 32, 64):
        raise AbiError('unsupported native word granularity')
    address_plan(address, length, length, 1)
    fragments = []
    offset = 0
    while offset < length:
        absolute = address + offset
        base = absolute - absolute % word_bytes
        within = absolute % word_bytes
        count = min(length-offset, word_bytes-within)
        mask = sum(1 << lane for lane in range(within, within+count))
        fragments.append(Fragment(base, offset, within, count, mask))
        offset += count
    return tuple(fragments)


def physical_footprint(address, length, word_bytes=64):
    fragments = plan_fragments(address, length, word_bytes)
    base = fragments[0].word_address
    return base, fragments[-1].word_address - base + word_bytes


def _bytes(name, value):
    if not isinstance(value, (bytes, bytearray, memoryview)):
        raise AbiError(f'{name} must be a byte buffer')
    return bytes(value)


def scatter_write(address, payload, enabled=None, word_bytes=64):
    """Return word data/BE; disabled lanes have no permission to modify memory."""
    payload = _bytes('payload', payload)
    fragments = plan_fragments(address, len(payload), word_bytes)
    enabled = bytes([1]) * len(payload) if enabled is None else _bytes('enabled', enabled)
    if len(enabled) != len(payload) or any(x not in (0, 1) for x in enabled):
        raise AbiError('enabled must contain one 0/1 byte per logical payload byte')
    result = []
    for fragment in fragments:
        data = bytearray(word_bytes)
        be = 0
        for index in range(fragment.chunk_bytes):
            logical = fragment.logical_offset + index
            lane = fragment.word_offset + index
            data[lane] = payload[logical]
            if enabled[logical]:
                be |= 1 << lane
        result.append(WordWrite(fragment.word_address, bytes(data), be))
    return tuple(result)


def gather_read(address, length, word_data, word_bytes=64):
    """Return compact bytes only after every required native word is available."""
    fragments = plan_fragments(address, length, word_bytes)
    if not isinstance(word_data, Mapping):
        raise AbiError('word_data must map aligned addresses to complete word buffers')
    expected = {f.word_address for f in fragments}
    if any(type(key) is not int for key in word_data) or set(word_data) != expected:
        raise AbiError('native read words are missing, extra or misidentified')
    output = bytearray(length)
    for fragment in fragments:
        data = _bytes('word data', word_data[fragment.word_address])
        if len(data) != word_bytes:
            raise AbiError('native word width mismatch')
        output[fragment.logical_offset:fragment.logical_offset+fragment.chunk_bytes] = \
            data[fragment.word_offset:fragment.word_offset+fragment.chunk_bytes]
    return bytes(output)
