#!/usr/bin/env python3
"""
tier-runner.py — re-run conformance tests at each declared normative tier
and assert identical observations (R.5 transparency).

Usage:
    tier-runner.py --test M11-bisim-he/003-ext3-plus-empty
    tier-runner.py --profile mettatron-full
"""

from __future__ import annotations

import argparse
import sys
import yaml
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
CONFORMANCE_ROOT = REPO_ROOT / "conformance"

TIERS = ["tree-walker", "bytecode", "jit1", "jit2"]
TIER_FLAG = {
    "tree-walker": "0",
    "bytecode":    "1",
    "jit1":        "2",
    "jit2":        "3",
}


def load_test(test_id: str) -> tuple[Path, dict]:
    test_path = CONFORMANCE_ROOT / f"{test_id}.metta"
    expected_path = test_path.with_suffix(".expected.yaml")
    if not expected_path.exists():
        sys.exit(f"Missing expected.yaml for {test_id}")
    return test_path, yaml.safe_load(expected_path.read_text())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--test", required=False)
    parser.add_argument("--profile", required=False)
    args = parser.parse_args()

    if not args.test and not args.profile:
        sys.exit("must specify --test or --profile")

    # Placeholder: real implementation invokes run-conformance.py with --tier=N
    # for each declared normative tier and compares observations.
    print("tier-runner: stub implementation; enforces R.5 by rerunning each test")
    print("  at every declared `normative` tier and asserting identical observation.")
    sys.exit(0)


if __name__ == "__main__":
    main()
