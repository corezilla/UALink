"""Offline checks and explicit read-only C28 status through existing HIFM tools."""
import argparse
import json
import re
import sys
from pathlib import Path
from .abi import AbiError, decode_result
from .job_validation import UnsupportedJob, validate_job
from .result_validation import inspect_result
from .hifm_binding import load_hifm_tools, control_status, CONTROL_BAR_OFFSET
from .arithmetic import _uint, validate_range


def _unique_object(pairs):
    obj = {}
    for key, value in pairs:
        if key in obj:
            raise AbiError('duplicate JSON field: ' + key)
        obj[key] = value
    return obj


def _reject_constant(value):
    raise AbiError('non-finite JSON value: ' + value)


def read_json(path):
    return json.loads(Path(path).read_text(encoding='utf-8'),
                      object_pairs_hook=_unique_object, parse_constant=_reject_constant)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    check = sub.add_parser('validate-job', help='validate supplied parameters without accessing a device')
    check.add_argument('--descriptor', required=True)
    check.add_argument('--context', required=True)
    check.add_argument('--atomic-initial', type=int)
    inspect = sub.add_parser('inspect-result', help='check an archived 128B record, without device access')
    inspect.add_argument('--descriptor', required=True)
    inspect.add_argument('--context', required=True)
    inspect.add_argument('--result', required=True)
    inspect.add_argument('--atomic-initial', type=int)
    status = sub.add_parser('control-status', help='read C28 status using existing HIFM Mmio, without writes/DMA')
    status.add_argument('--binding', required=True)
    status.add_argument('--hifm-tools', required=True)
    status.add_argument('--hifm-sha256', required=True)
    status.add_argument('--mmio-helper', required=True)
    args = parser.parse_args(argv)
    try:
        if args.command=='control-status':
            binding=read_json(args.binding)
            if not isinstance(binding,dict) or binding.get('address_map_confirmed') is not True:
                raise AbiError('confirmed diagnostic image/address-map binding required')
            mmio=binding.get('mmio')
            if not isinstance(mmio,dict):raise AbiError('existing HIFM mmio binding required')
            _uint('MMIO bytes',mmio.get('bytes'),32);_uint('MMIO offset',mmio.get('offset'),63)
            if mmio['bytes']>1048576 or mmio['offset']%4096:raise AbiError('MMIO size/page offset invalid')
            validate_range(CONTROL_BAR_OFFSET,4096,mmio['bytes'])
            if not isinstance(mmio.get('device'),str) or not mmio['device']:raise AbiError('explicit MMIO device required')
            build=binding.get('control_build_id')
            if not isinstance(build,str) or not re.fullmatch('[0-9a-fA-F]{16}',build):raise AbiError('explicit 16-digit control_build_id required')
            build=int(build,16);_uint('control_build_id',build,64,positive=True)
            if not Path(args.mmio_helper).is_file():raise AbiError('existing compiled HIFM MMIO helper required')
            tools=load_hifm_tools(args.hifm_tools,args.hifm_sha256)
            m=tools.Mmio(Path(args.mmio_helper).resolve(),mmio)
            try:output=control_status(m,bar_offset=CONTROL_BAR_OFFSET,mapped_bytes=mmio['bytes'],expected_build_id=build)
            finally:m.close()
            output['device_access']=True
        else:
            descriptor,context=read_json(args.descriptor),read_json(args.context)
        if args.command=='validate-job':
            output={'schema_version':1, 'scope':'offline_parameter_validation',
                    'device_access':False, 'status':'VALID',
                    'plan':validate_job(descriptor,context,atomic_initial=args.atomic_initial)}
        elif args.command=='inspect-result':
            result=decode_result(Path(args.result).read_bytes())
            output=inspect_result(result,descriptor,context,atomic_initial=args.atomic_initial)
    except UnsupportedJob as exc:
        print(str(exc), file=sys.stderr)
        return 6
    except (AbiError, ValueError, UnicodeError) as exc:
        print(str(exc), file=sys.stderr)
        return 2
    except OSError as exc:
        print(str(exc), file=sys.stderr)
        return 3
    print(json.dumps(output, sort_keys=True))
    return 0


if __name__ == '__main__':
    sys.exit(main())
