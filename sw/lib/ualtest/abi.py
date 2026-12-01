"""Explicit little-endian codecs for private shell ABI v0.4.

These functions only validate serialized envelopes. They do not submit work,
check device capabilities/permissions, or establish quiescence.
"""
from collections.abc import Mapping
from . import _abi_generated as A


class AbiError(ValueError):
    """Invalid or incompatible serialized shell data."""


def _unsigned(name, value, width):
    if type(value) is not int or not 0 <= value < 1 << (8 * width):
        raise AbiError(f'{name} must be an unsigned {width * 8}-bit integer')
    return value


def validate_identity(*, shell_id, abi_version, csr_bytes, descriptor_bytes, result_bytes):
    """Reject incompatibility before a caller is permitted to perform writes."""
    values = dict(shell_id=shell_id, abi_version=abi_version, csr_bytes=csr_bytes,
                  descriptor_bytes=descriptor_bytes, result_bytes=result_bytes)
    for key, value in values.items():
        _unsigned(key, value, 4)
    expected = (A.SHELL_ID, A.ABI_VERSION, A.DESCRIPTOR_BYTES, A.RESULT_BYTES)
    if (shell_id, abi_version, descriptor_bytes, result_bytes) != expected:
        raise AbiError('incompatible shell identity, ABI version or layout')
    if csr_bytes < A.CSR_BYTES:
        raise AbiError('CSR window is smaller than the ABI requires')


def _validate(kind, values):
    is_desc = kind == 'DESCRIPTOR'
    expected_bytes = A.DESCRIPTOR_BYTES if is_desc else A.RESULT_BYTES
    expected_format = A.DESCRIPTOR_FORMAT_VERSION if is_desc else A.RESULT_FORMAT_VERSION
    if values['format_version'] != expected_format or values[kind.lower() + '_bytes'] != expected_bytes:
        raise AbiError('incompatible format version or byte count')
    mask = A.DESC_FLAG_MASK if is_desc else A.RESULT_FLAG_MASK
    if values['flags'] & ~mask:
        raise AbiError('reserved flag bits must be zero')
    if is_desc:
        if values['operation'] not in (A.OP_READ, A.OP_WRITE, A.OP_ADD64, A.OP_LOCAL_RAM_BIST):
            raise AbiError('unknown engineering operation')
        if values['pattern_id'] not in (A.PATTERN_CONSTANT_LOW_SEED_BYTE,
                                       A.PATTERN_INCREMENT_FROM_LOGICAL_BASE,
                                       A.PATTERN_XOR_ADDRESS_BYTES_AND_SEED_BYTES):
            raise AbiError('unknown pattern')
    else:
        if values['reserved']:
            raise AbiError('reserved result word must be zero')
        if values['status'] not in (A.RESULT_PASS, A.RESULT_FAIL, A.RESULT_TIMEOUT_UNKNOWN,
                                    A.RESULT_ABORTED, A.RESULT_FAULT, A.RESULT_NOT_SUPPORTED):
            raise AbiError('unknown result status')
        if not A.ERROR_NONE <= values['error_code'] <= A.ERROR_COUNTER_OVERFLOW:
            raise AbiError('unknown engineering result error')


def _encode(kind, values):
    if not isinstance(values, Mapping):
        raise AbiError('fields must be a mapping')
    fields = A.DESCRIPTOR_FIELDS if kind == 'DESCRIPTOR' else A.RESULT_FIELDS
    size = A.DESCRIPTOR_BYTES if kind == 'DESCRIPTOR' else A.RESULT_BYTES
    allowed = {name for name, _, _ in fields}
    supplied = dict(values)
    if set(supplied) - allowed:
        raise AbiError('unknown field(s): ' + ', '.join(sorted(map(str, set(supplied) - allowed))))
    supplied.setdefault('format_version', A.DESCRIPTOR_FORMAT_VERSION if kind == 'DESCRIPTOR' else A.RESULT_FORMAT_VERSION)
    supplied.setdefault(kind.lower() + '_bytes', size)
    if kind == 'RESULT':
        supplied.setdefault('reserved', 0)
    missing = allowed - supplied.keys()
    if missing:
        raise AbiError('missing field(s): ' + ', '.join(sorted(missing)))
    output = bytearray(size)
    for name, offset, width in fields:
        value = _unsigned(name, supplied[name], width)
        output[offset:offset + width] = value.to_bytes(width, 'little')
    _validate(kind, supplied)
    return bytes(output)


def _decode(kind, payload):
    if not isinstance(payload, (bytes, bytearray, memoryview)):
        raise AbiError('payload must be a byte buffer')
    payload = bytes(payload)
    size = A.DESCRIPTOR_BYTES if kind == 'DESCRIPTOR' else A.RESULT_BYTES
    if len(payload) != size:
        raise AbiError(f'expected exactly {size} bytes')
    fields = A.DESCRIPTOR_FIELDS if kind == 'DESCRIPTOR' else A.RESULT_FIELDS
    values = {name: int.from_bytes(payload[offset:offset + width], 'little')
              for name, offset, width in fields}
    _validate(kind, values)
    return values


def encode_descriptor(values):
    """Encode all job fields; only format/length headers are filled automatically."""
    return _encode('DESCRIPTOR', values)


def decode_descriptor(payload):
    return _decode('DESCRIPTOR', payload)


def encode_result(values):
    """Encode a result fixture/producer record, without implying a device result."""
    return _encode('RESULT', values)


def decode_result(payload):
    """Decode an already coherently acquired result; caller must check sequence/run_id."""
    return _decode('RESULT', payload)
