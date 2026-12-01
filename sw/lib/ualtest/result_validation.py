"""Offline consistency checks, never a substitute for coherent device acquisition."""
from . import _abi_generated as A
from .abi import AbiError, encode_result, decode_result
from .arithmetic import elapsed_ticks
from .job_validation import validate_job

_STATUS = {A.RESULT_PASS:'PASS', A.RESULT_FAIL:'FAIL', A.RESULT_TIMEOUT_UNKNOWN:'TIMEOUT_UNKNOWN',
           A.RESULT_ABORTED:'ABORTED', A.RESULT_FAULT:'FAULT', A.RESULT_NOT_SUPPORTED:'NOT_SUPPORTED'}


def inspect_result(result, descriptor, context, *, atomic_initial=None):
    """Check a caller-supplied record against its archived job configuration.

    No sequence/quiescence/visibility verification or device reads occur here.
    Invalid records raise AbiError; consistent FAIL/UNKNOWN records stay such.
    """
    plan = validate_job(descriptor, context, atomic_initial=atomic_initial)
    d, c = plan['descriptor'], plan['context']
    r = decode_result(encode_result(result))
    if r['run_id'] != d['run_id']:
        raise AbiError('result run_id differs from the archived descriptor')
    issued, completed, unresolved = r['issued'], r['completed'], r['unresolved_count']
    if not completed <= issued <= d['transaction_count']:
        raise AbiError('completed/issued exceed their actual finite-job bounds')
    if not issued-completed <= unresolved <= issued:
        raise AbiError('unresolved count contradicts issued/completed')
    unknown = r['status'] == A.RESULT_TIMEOUT_UNKNOWN
    if bool(unresolved) != unknown:
        raise AbiError('unresolved requests require TIMEOUT_UNKNOWN, and vice versa')
    verify = bool(d['flags'] & A.DESC_FLAG_VERIFY)
    op, size = d['operation'], d['transfer_bytes']
    if r['verified_bytes'] > completed*size or r['mismatch_count'] > completed:
        raise AbiError('verification counters exceed completed transaction bounds')
    if (not verify or op == A.OP_WRITE) and (r['verified_bytes'] or r['mismatch_count']):
        raise AbiError('completion-only/WRITE cannot claim byte verification')
    if op == A.OP_ADD64 and r['mismatch_count']:
        raise AbiError('atomic set failures are not byte mismatch transactions')
    if r['status'] == A.RESULT_PASS:
        if issued != d['transaction_count'] or completed != issued or r['error_code'] or r['mismatch_count']:
            raise AbiError('PASS requires all requested operations and no recorded error')
        if verify and op != A.OP_WRITE and r['verified_bytes'] != completed*size:
            raise AbiError('verified PASS is missing compared return bytes')
    window = None
    if r['flags'] & A.RESULT_FLAG_COMPARE_VALUES_VALID:
        if op != A.OP_READ or not verify or not r['flags'] & A.RESULT_FLAG_ERROR_ADDRESS_VALID:
            raise AbiError('compare window requires verified READ and a known byte address')
        if r['error_code'] != A.ERROR_DATA_MISMATCH or not r['mismatch_count']:
            raise AbiError('compare window requires an actual first byte mismatch')
        delta = r['first_error_address']-d['remote_address']
        accessible = min(issued, plan['slot_count'])*size
        if not 0 <= delta < accessible:
            raise AbiError('first mismatch address is outside the issued address plan')
        window = min(8,size-delta%size)
        if r['expected_low64'] >> (8*window) or r['actual_low64'] >> (8*window):
            raise AbiError('short compare window has nonzero padding')
        if r['expected_low64'] & 255 == r['actual_low64'] & 255:
            raise AbiError('first mismatch byte is equal')
    ticks = None
    if r['flags'] & A.RESULT_FLAG_TIMING_VALID:
        if not issued or r['error_code'] == A.ERROR_COUNTER_OVERFLOW:
            raise AbiError('no-request/overflow result cannot claim valid performance timing')
        ticks = elapsed_ticks(r['start_tick'],r['end_tick'])
    return {'schema_version':1, 'scope':'offline_result_record_check', 'device_access':False,
            'record_consistency':'VALID', 'reported_job_status':_STATUS[r['status']],
            'verification_scope':('completion_only' if not verify or op==A.OP_WRITE else
                                  'read_return_bytes' if op==A.OP_READ else 'atomic_return_set'),
            'workflow_data_integrity':'NOT_ESTABLISHED', 'elapsed_ticks':ticks,
            'timer_hz':c['timer_hz'], 'compare_window_bytes':window, 'result':r, 'plan':plan}
