#!/usr/bin/env python3
"""Snapshot vendor inputs and audit DDR pin declarations without executing XDC."""
import argparse
import collections
import csv
import hashlib
import json
from pathlib import Path
import re
import shutil
import zipfile


def digest(data):
    return hashlib.sha256(data).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True,
                        help="Fresh directory; originals are never overwritten")
    args = parser.parse_args()
    source = args.source.resolve(strict=True)
    output = args.output.resolve()
    if not source.is_dir() or output == source or source in output.parents:
        parser.error("Source must be a directory; output must be outside source")
    output.mkdir(parents=True, exist_ok=False)
    records = []
    rows = []
    for p in sorted(source.iterdir()):
        if not p.is_file() or p.name.startswith("."):
            continue
        data = p.read_bytes()
        destination = output / p.name
        shutil.copyfile(p, destination)
        if digest(destination.read_bytes()) != digest(data):
            raise RuntimeError(f"Snapshot mismatch: {p.name}")
        record = {"name": p.name, "source": str(p), "bytes": len(data),
                  "sha256": digest(data)}
        if p.suffix.lower() == ".zip":
            with zipfile.ZipFile(p) as archive:
                record["members"] = [
                    {"name": info.filename, "bytes": info.file_size,
                     "sha256": digest(archive.read(info))}
                    for info in archive.infolist() if not info.is_dir()
                ]
        if p.suffix.lower() == ".xdc":
            for number, line in enumerate(data.decode("utf-8-sig").splitlines(), 1):
                # Read only active PACKAGE_PIN/get_ports declarations.
                match = re.match(
                    r"\s*set_property\s+PACKAGE_PIN\s+(\S+)\s+\[get_ports\s+\{([^}]+)\}\]",
                    line)
                if match:
                    pin, port = match.groups()
                    rows.append({"file": p.name, "line": number,
                                 "port": port, "pin": pin})
        records.append(record)
    counts = collections.Counter(row["port"].split("_", 1)[0] for row in rows)
    by_port = collections.defaultdict(list)
    by_pin = collections.defaultdict(list)
    for row in rows:
        by_port[row["port"]].append(row["pin"])
        by_pin[row["pin"]].append(row["port"])
    result = {
        "schema": 1, "record_date": "2026-12-01", "source": str(source),
        "scope": "Vendor-file snapshot and static DDR pin audit; no board test",
        "files": records, "active_package_pin_counts": dict(sorted(counts.items())),
        "duplicate_port_declarations": {k: v for k, v in by_port.items() if len(v) > 1},
        "shared_package_pins": {k: v for k, v in by_pin.items() if len(v) > 1},
    }
    (output / "inventory.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n")
    with (output / "ddr_pin_inventory.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=["file", "line", "port", "pin"])
        writer.writeheader()
        writer.writerows(rows)
    print(json.dumps({"files": len(records), "pin_counts": result["active_package_pin_counts"],
                      "duplicate_ports": len(result["duplicate_port_declarations"]),
                      "shared_pins": len(result["shared_package_pins"])}, ensure_ascii=False))


if __name__ == "__main__":
    main()
