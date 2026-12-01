#!/usr/bin/env python3
"""Run P1 engineering-model tests and emit a machine-readable result."""
import argparse
import json
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))


class Result(unittest.TextTestResult):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.passed = []

    def addSuccess(self, test):
        super().addSuccess(test)
        self.passed.append(test.id())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()
    suite = unittest.defaultTestLoader.discover(str(ROOT / "verification/tests"), pattern="test_p1_*.py")
    result = unittest.TextTestRunner(verbosity=2, resultclass=Result).run(suite)
    report = {"scope": "P1 abstract engineering model; no wire codec, CRC/FEC, RTL or hardware",
              "tests_run": result.testsRun, "passed": result.passed,
              "failures": [{"test": test.id(), "trace": trace} for test, trace in result.failures],
              "errors": [{"test": test.id(), "trace": trace} for test, trace in result.errors],
              "skipped": [{"test": test.id(), "reason": reason} for test, reason in result.skipped],
              "successful": result.wasSuccessful() and result.testsRun > 0,
              "random_seeds": list(range(8)), "random_transactions_per_seed": 200}
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, indent=2) + "\n")
    return 0 if report["successful"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
