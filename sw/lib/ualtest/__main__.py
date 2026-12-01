"""Offline file checks only. No HIFM device I/O is implemented here."""
import argparse
import json
import sys
from pathlib import Path
from .abi import AbiError
from .job_validation import UnsupportedJob, validate_job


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
    args = parser.parse_args(argv)
    try:
        plan = validate_job(read_json(args.descriptor), read_json(args.context), atomic_initial=args.atomic_initial)
    except UnsupportedJob as exc:
        print(str(exc), file=sys.stderr)
        return 6
    except (AbiError, ValueError, UnicodeError) as exc:
        print(str(exc), file=sys.stderr)
        return 2
    except OSError as exc:
        print(str(exc), file=sys.stderr)
        return 3
    print(json.dumps({'schema_version': 1, 'scope': 'offline_parameter_validation',
                      'device_access': False, 'status': 'VALID', 'plan': plan}, sort_keys=True))
    return 0


if __name__ == '__main__':
    sys.exit(main())
