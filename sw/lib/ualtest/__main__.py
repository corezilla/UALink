"""UALink offline checks and optical debug adaptation over existing HIFM services."""
import argparse
import json
import re
import sys
import threading
from pathlib import Path
from .abi import AbiError, decode_result
from .job_validation import UnsupportedJob, validate_job
from .result_validation import inspect_result
from .hifm_binding import load_hifm_tools, control_status, CONTROL_BAR_OFFSET
from .arithmetic import _uint, validate_range
from .hifm_binding import DdrRegion, BindingBusy, BindingUncertain, CONTROL_TX_HOST, CONTROL_REGION_BYTES
from .optical import optical_status, OpticalLoopback, ethernet_test_frame, RX_HOST, HIFM_TOOLS_SHA256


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
    optical = sub.add_parser('optical-status', help='read local UDBG/UOPT/UDMA only, without native bridge reads or DMA')
    loop = sub.add_parser('optical-loopback', help='externally owned quiet bench self-loop; UNKNOWN retains actual HIFM owner')
    for command in (optical,loop):
        command.add_argument('--binding',required=True)
        command.add_argument('--hifm-tools',required=True)
        command.add_argument('--hifm-sha256',required=True)
        command.add_argument('--mmio-helper',required=True)
    loop.add_argument('--frame',help='complete 60..1514B pre-FCS byte frame, otherwise generate test bytes')
    loop.add_argument('--bytes',type=int,default=60,dest='frame_bytes')
    loop.add_argument('--seed',type=int,default=0)
    loop.add_argument('--tx-offset',type=lambda x:int(x,0),default=4096)
    loop.add_argument('--rx-offset',type=lambda x:int(x,0),default=0)
    loop.add_argument('--tag',type=int,default=1)
    loop.add_argument('--timeout',type=float,default=2)
    args = parser.parse_args(argv)
    try:
        if args.command in ('optical-status','optical-loopback'):
            binding=read_json(args.binding)
            if not isinstance(binding,dict) or binding.get('address_map_confirmed') is not True:
                raise AbiError('confirmed actual optical image/driver map required')
            mmio=binding.get('mmio')
            if not isinstance(mmio,dict):raise AbiError('existing HIFM mmio binding required')
            _uint('MMIO bytes',mmio.get('bytes'),32);_uint('MMIO offset',mmio.get('offset'),63)
            if mmio['bytes']!=1<<20 or mmio['offset']%4096:raise AbiError('actual optical BAR2 1 MiB/page offset required')
            if not isinstance(mmio.get('device'),str) or not mmio['device']:raise AbiError('explicit HIFM MMIO device required')
            build=binding.get('control_build_id')
            if not isinstance(build,str) or not re.fullmatch('[0-9a-fA-F]{16}',build):raise AbiError('explicit optical 64bit control_build_id required')
            build=int(build,16);_uint('control_build_id',build,64,positive=True)
            if args.hifm_sha256.lower()!=HIFM_TOOLS_SHA256:raise AbiError('optical binding requires the reviewed HIFM 0.1.4 service digest')
            if not Path(args.mmio_helper).is_file():raise AbiError('existing compiled HIFM MMIO helper required')
            tools=load_hifm_tools(args.hifm_tools,args.hifm_sha256)
            # This is transport serialization only. The external HIFM/operator
            # lease remains required, including after UNKNOWN or process exit.
            guard=threading.Lock()
            if args.command=='optical-loopback':
                payload=Path(args.frame).read_bytes() if args.frame else ethernet_test_frame(args.frame_bytes,args.seed)
                dma=binding.get('dma')
                tx=DdrRegion(tools.bounded_dma,dma,base=CONTROL_TX_HOST,bytes_=CONTROL_REGION_BYTES,guard=guard,timeout=args.timeout)
                rx=DdrRegion(tools.bounded_dma,dma,base=RX_HOST,bytes_=CONTROL_REGION_BYTES,guard=guard,timeout=args.timeout)
                # Parameter validation occurs before any device read/write in run.
                _uint('tx_offset',args.tx_offset,64);_uint('rx_offset',args.rx_offset,64);_uint('tag',args.tag,8)
                if not 60<=len(payload)<=1514 or args.tx_offset<64 or args.rx_offset%64:raise AbiError('invalid complete frame/offset geometry')
                validate_range(args.tx_offset,len(payload),CONTROL_REGION_BYTES)
                validate_range(args.rx_offset,(len(payload)+63)//64*64,CONTROL_REGION_BYTES)
            m=tools.Mmio(Path(args.mmio_helper).resolve(),mmio)
            try:
                if args.command=='optical-status':
                    with guard:output=optical_status(m,mapped_bytes=mmio['bytes'],expected_build_id=build)
                else:
                    owner=OpticalLoopback(m,tx,rx,mapped_bytes=mmio['bytes'],expected_build_id=build,timeout=args.timeout)
                    output=owner.run(payload,tx_offset=args.tx_offset,rx_offset=args.rx_offset,tag=args.tag)
            except BaseException:
                # Preserve the primary operation failure, especially UNKNOWN.
                try:m.close()
                except (Exception,KeyboardInterrupt):pass
                raise
            else:
                try:m.close()
                except (Exception,KeyboardInterrupt) as exc:
                    if args.command=='optical-loopback':
                        raise BindingUncertain('transport cleanup failed after bench operation; preserve actual HIFM owner') from exc
                    raise
            output['device_access']=True
        elif args.command=='control-status':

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
    except BindingBusy as exc:
        print(json.dumps(dict(status='BUSY',error=str(exc),automatic_retry=False)),file=sys.stderr)
        return 5
    except BindingUncertain as exc:
        print(json.dumps(dict(status='UNKNOWN',error=str(exc),retain_actual_HIFM_owner=True,automatic_retry=False)),file=sys.stderr)
        return 4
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
