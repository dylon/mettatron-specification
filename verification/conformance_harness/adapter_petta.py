"""
adapter_petta.py — subprocess driver for PeTTa.

For 3-way bisim comparison. Parses PeTTa stdout into Observation shape
with PT-specific normalization (rename Prolog $_<random> vars).

Reference:
  - spec/J-three-way-alignment.md §A.2.1 (PT-side normalization)
  - petta-specification/verification/run_petta_conformance.py:201-229 (parser source)
  - petta-specification/verification/compare_observations.py:13 (var-token regex)
"""

import os
import re
import subprocess
import sys
from pathlib import Path

# Allow sibling import of observation.py
sys.path.insert(0, str(Path(__file__).resolve().parent))

from observation import Observation                       # type: ignore

PETTA_BIN = os.environ.get(
    "PETTA_BIN",
    "/home/dylon/Workspace/f1r3fly.io/PeTTa/run.sh"
)

# PeTTa prints results per directive in `[atom1, atom2, ...]` form, similar
# to HE/MTT. The PT result format may include `;` separators or backtick
# delimiters in some versions; we accept both.
PT_RESULT_LINE = re.compile(r"^\s*\[(.*)\]\s*$")


def _split_top_level(s: str) -> list[str]:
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


def parse_output(stdout: str, stderr: str, exit_code: int) -> Observation:
    """Parse PeTTa stdout into structured observation.

    PeTTa prints `[atom1, atom2, ...]` per directive on stdout. The harness
    later runs the PT-specific var-renaming normalization (`$_<random>` →
    `$_<canonical>`).

    Errors arrive on stderr or as Prolog `error(...)` thrown values that
    PT translates to `(Error ...)` shape per PHE-009. We classify atoms
    starting with `(Error ` as errors.
    """
    results: list[list[str]] = []
    errors: list[str] = []
    for line in stdout.splitlines():
        m = PT_RESULT_LINE.match(line)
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
        exit_code=exit_code,
        terminates=exit_code == 0,
    )


def run(test_path: Path, profile: str = "core", timeout: int = 30, silent: bool = True) -> Observation:
    """Run PeTTa on test_path and return parsed observation.

    `silent` corresponds to PT's `silent` invocation arg per
    `petta-specification/verification/run_petta_conformance.py:236-238`.
    """
    _ = profile  # PT does not currently use profile arg
    # PeTTa's run.sh has no shebang; invoke through bash explicitly to
    # avoid OS-level "Exec format error".
    args = ["bash", PETTA_BIN]
    if silent:
        args.append("silent")
    args.append(str(test_path))

    try:
        proc = subprocess.run(args, capture_output=True, text=True,
                              timeout=timeout, check=False)
    except FileNotFoundError:
        obs = Observation()
        obs._error = f"binary not found: {PETTA_BIN}"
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
