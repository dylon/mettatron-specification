"""
adapter_he.py — subprocess driver for MeTTa HE (hyperon-experimental).

For 3-way bisim comparison. Parses HE stdout into the Observation shape
defined in observation.py.

Reference:
  - spec/J-three-way-alignment.md §A.2.1 (HE-side normalization)
  - metta-specification/verification/conformance_harness/runner.py:parse_per_directive_stdout
"""

import os
import re
import subprocess
import sys
from pathlib import Path

# Allow sibling import of observation.py
sys.path.insert(0, str(Path(__file__).resolve().parent))

from observation import Observation                       # type: ignore

HE_BIN = os.environ.get(
    "HE_BIN",
    # W3.1/HARNESS-AUDIT-007: actual binary in hyperon-experimental is `metta-repl`,
    # not `metta-runner`. Verify with `find ... -name 'metta*' -executable`.
    "/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/target/release/metta-repl"
)

# HE prints results per directive; each directive's results are a single
# line of `[atom1, atom2, ...]` form, or empty `[]`.
HE_RESULT_LINE = re.compile(r"^\s*\[(.*)\]\s*$")


def _split_top_level(s: str) -> list[str]:
    """Split a comma-separated list at top level (respects nesting)."""
    out: list[str] = []
    depth = 0
    cur = ""
    for ch in s:
        if ch in "([":
            depth += 1
            cur += ch
        elif ch in ")]":
            depth -= 1
            cur += ch
        elif ch == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return [s for s in out if s]


def parse_output(stdout: str, stderr: str, returncode: int) -> Observation:
    """Parse HE stdout into per-directive results.

    HE prints one line per directive with `[atom, ...]` or empty `[]`.
    Errors interleave but typically appear on stderr or as `(Error ...)`
    atoms on stdout. We classify atoms starting with `(Error ` as errors.
    """
    results: list[list[str]] = []
    errors: list[str] = []
    for line in stdout.splitlines():
        m = HE_RESULT_LINE.match(line)
        if not m:
            continue
        body = m.group(1).strip()
        atoms = _split_top_level(body) if body else []
        directive_results: list[str] = []
        for a in atoms:
            if a.startswith("(Error "):
                errors.append(a)
            else:
                directive_results.append(a)
        results.append(directive_results)
    return Observation(
        results=results,
        errors=errors,
        stdout=stdout,
        stderr=stderr,
        exit_code=returncode,
        terminates=returncode == 0,
    )


def run(test_path: Path, profile: str = "core", timeout: int = 30) -> Observation:
    """Run HE on test_path and return parsed observation."""
    args = [HE_BIN, str(test_path)]
    try:
        proc = subprocess.run(args, capture_output=True, text=True,
                              timeout=timeout, check=False)
    except FileNotFoundError:
        obs = Observation()
        obs._error = f"binary not found: {HE_BIN}"
        obs.exit_code = 127
        obs.terminates = False
        return obs
    except subprocess.TimeoutExpired:
        obs = Observation()
        obs._error = "timeout"
        obs.stderr = "TIMEOUT"
        obs.exit_code = 124
        obs.terminates = False
        return obs

    return parse_output(proc.stdout, proc.stderr, proc.returncode)
