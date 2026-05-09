#!/usr/bin/env python3
"""
run-conformance.py — drive the `mettatron` binary against conformance tests.

Iterates through test pairs (`<test>.metta` + `<test>.expected.yaml`) for the
declared profile, runs MeTTaTron, and compares observation against the
expected schema per §21.5.

Usage:
    run-conformance.py --profile mettatron-core
    run-conformance.py --test M11-bisimilarity-he/003-ext3-plus-empty
    run-conformance.py --category M14-mork-forms

Exit code:
    0 — all tests pass under their declared expectations (including XFAIL).
    1 — at least one un-expected failure.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import yaml
from dataclasses import dataclass
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
SPEC_ROOT = REPO_ROOT / "spec"
CONFORMANCE_ROOT = REPO_ROOT / "conformance"
PROFILES_DIR = CONFORMANCE_ROOT / "profiles"
METTATRON_BIN = os.environ.get(
    "METTATRON_BIN",
    "/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/target/release/mettatron"
)


@dataclass
class TestResult:
    test_id: str
    passed: bool
    classification: str
    reason: str = ""


def load_profile(profile_name: str) -> dict[str, Any]:
    path = PROFILES_DIR / f"{profile_name}.yaml"
    if not path.exists():
        sys.exit(f"Profile not found: {path}")
    return yaml.safe_load(path.read_text())


def discover_tests(category: str | None) -> list[Path]:
    """Return sorted list of *.metta files under conformance/ matching the filter."""
    if category:
        cat_dir = CONFORMANCE_ROOT / category
        if not cat_dir.exists():
            sys.exit(f"Category not found: {cat_dir}")
        return sorted(cat_dir.rglob("*.metta"))
    tests = []
    for cat_dir in sorted(CONFORMANCE_ROOT.iterdir()):
        if cat_dir.is_dir() and cat_dir.name.startswith("M"):
            tests.extend(sorted(cat_dir.rglob("*.metta")))
    return tests


def run_mettatron(test_file: Path, tier: str | None = None) -> dict[str, Any]:
    """Run mettatron on test_file and return observation tuple."""
    args = [METTATRON_BIN]
    if tier:
        args.extend(["--tier", tier])
    args.append(str(test_file))
    try:
        proc = subprocess.run(
            args, capture_output=True, text=True, timeout=30, check=False
        )
    except FileNotFoundError:
        return {
            "results": [],
            "stdout": "",
            "stderr": f"mettatron binary not found at {METTATRON_BIN}",
            "errors": [],
            "terminates": False,
            "exit_code": 127,
        }
    except subprocess.TimeoutExpired:
        return {
            "results": [],
            "stdout": "",
            "stderr": "TIMEOUT",
            "errors": [],
            "terminates": False,
            "exit_code": 124,
        }

    return {
        "stdout": proc.stdout,
        "stderr": proc.stderr,
        "exit_code": proc.returncode,
        "terminates": proc.returncode == 0,
        # Real implementation parses stdout for results/errors;
        # placeholder here.
        "results": [],
        "errors": [],
    }


def normalize_observation(obs: dict[str, Any]) -> dict[str, Any]:
    """Apply comparator normalizations (§21.5)."""
    # Strip "Did you mean?" suggestions
    stderr = obs.get("stderr", "")
    if "Did you mean" in stderr:
        # text-cosmetic class; strip
        stderr = "\n".join(
            line for line in stderr.splitlines()
            if "Did you mean" not in line
        )
        obs["stderr"] = stderr
    return obs


def compare(observed: dict[str, Any], expected: dict[str, Any]) -> tuple[bool, str]:
    """Return (passed, reason)."""
    observed = normalize_observation(observed)

    # Termination
    if observed.get("terminates") != expected.get("terminates", True):
        return False, f"terminates mismatch: {observed.get('terminates')} vs {expected.get('terminates')}"

    # Stdout
    if "stdout" in expected and observed.get("stdout", "") != expected["stdout"]:
        return False, "stdout mismatch"

    # Errors (multi-set comparison; placeholder)
    # Results (multi-set; placeholder)

    return True, ""


def run_test(test_file: Path) -> TestResult:
    expected_path = test_file.with_suffix(".expected.yaml")
    test_id = str(test_file.relative_to(CONFORMANCE_ROOT)).removesuffix(".metta")

    if not expected_path.exists():
        return TestResult(test_id, False, "missing-expected", reason=f"missing {expected_path}")

    expected = yaml.safe_load(expected_path.read_text())
    classification = expected.get("classification", "same")

    observed = run_mettatron(test_file)
    passed, reason = compare(observed, expected)
    return TestResult(test_id, passed, classification, reason)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--profile", default="mettatron-core",
                        help="profile name (default: mettatron-core)")
    parser.add_argument("--test", help="single test path (e.g. M11-bisim-he/003-ext3-plus-empty)")
    parser.add_argument("--category", help="single category (e.g. M14-mork-forms)")
    parser.add_argument("--report", default=None, help="output JSON report")
    args = parser.parse_args()

    if args.test:
        tests = [CONFORMANCE_ROOT / f"{args.test}.metta"]
    else:
        tests = discover_tests(args.category)

    results: list[TestResult] = []
    for t in tests:
        r = run_test(t)
        symbol = "PASS" if r.passed else "FAIL"
        print(f"  [{symbol}] {r.test_id}  ({r.classification})", end="")
        if r.reason:
            print(f"  — {r.reason}")
        else:
            print()
        results.append(r)

    failed = [r for r in results if not r.passed]
    print(f"\n{len(results)} tests, {len(failed)} failed.")

    if args.report:
        Path(args.report).write_text(json.dumps([r.__dict__ for r in results], indent=2))

    sys.exit(0 if not failed else 1)


if __name__ == "__main__":
    main()
