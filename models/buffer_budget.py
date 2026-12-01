"""Conservative engineering sizing, not negotiated UALink resource limits."""
from decimal import Decimal, ROUND_CEILING


def ceil_division(value, divisor):
    return int((value / divisor).to_integral_value(rounding=ROUND_CEILING))


def calculate(rate_gbit_s=100, ack_rtt_us=2, margin=2, dl_bytes=640,
              transaction_payload_bytes=256, app_bits=512, app_mhz=250):
    rate, rtt, factor = map(lambda x: Decimal(str(x)), (rate_gbit_s, ack_rtt_us, margin))
    if rate <= 0 or rtt <= 0 or factor < 1 or min(dl_bytes, transaction_payload_bytes, app_bits, app_mhz) <= 0:
        raise ValueError("Invalid budget inputs")
    # Conservative: nominal link budget is charged wholly to replay-protected bytes.
    flight = rate * Decimal(1000) * rtt / 8
    needed_flits = ceil_division(flight * factor, Decimal(dl_bytes))
    selected_flits = 1 << (needed_flits - 1).bit_length()
    storage = {
        "request_command_rx": 128 * 32,
        "request_data_rx": 512 * 64,
        "response_command_rx": 128 * 32,
        "response_data_rx": 512 * 64,
        "byte_enable_side_storage": 128 * 32,
        "originator_metadata": 128 * 32,
        "tx_replay": selected_flits * dl_bytes,
        "rx_dl_staging": 2 * dl_bytes,
        "tx_tl_staging": 2 * 64,
    }
    return {
        "scope": "Engineering scenario, one endpoint; no metadata/ECC/VC/padding implementation guarantee",
        "nominal_gbit_s": float(rate), "ack_rtt_us": float(rtt), "margin": float(factor),
        "raw_flight_bytes": float(flight), "required_replay_flits_with_margin": needed_flits,
        "selected_replay_flits": selected_flits, "replay_bytes": selected_flits * dl_bytes,
        "transaction_slots_lower_bound": ceil_division(flight, Decimal(transaction_payload_bytes)),
        "transaction_slots_note": "Uses same RTT only for scenario comparison; actual transaction RTT is separate",
        "nominal_gib_s_before_protocol_overhead": float(rate * 10**9 / 8 / 2**30),
        "app_capacity_gbit_s": app_bits * app_mhz / 1000,
        "storage_bytes": storage, "total_storage_bytes": sum(storage.values()),
        "total_storage_kib": sum(storage.values()) / 1024,
    }
