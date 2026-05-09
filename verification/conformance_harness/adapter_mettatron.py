"""
adapter_mettatron.py — subprocess driver for the mettatron binary.

For 3-way bisim comparison. Parses MTT stdout into the Observation shape.

Reference:
  - spec/J-three-way-alignment.md §A.2.1 (MTT-side normalization: 'sym, Spanned)
  - spec/20-bisimilarity.md §20.1.1-20.1.10 (10 observable channels)
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

# Allow sibling import of observation.py
sys.path.insert(0, str(Path(__file__).resolve().parent))

from observation import Observation                       # type: ignore

METTATRON_BIN = os.environ.get(
    "METTATRON_BIN",
    "/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler-JIT/target/release/mettatron"
)

# MTT prints results per directive in `[atom1, atom2, ...]` form.
MTT_RESULT_LINE = re.compile(r"^\s*\[(.*)\]\s*$")

# When `--observe-json` is enabled, MTT prints a single JSON object on the
# last stdout line containing the full observation tuple including the
# MTT-only channels (mork_trie, rholang_events, tier_used). The harness
# preferentially uses this JSON when present.
MTT_OBSERVE_JSON_TAG = "MTTRON-OBSERVE:"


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
    """Parse mettatron's textual output into structured observation.

    Two modes:
    1. JSON mode (preferred): if stdout contains MTTRON-OBSERVE: line,
       parse the JSON for full observation including MTT-only channels.
    2. Text mode (fallback): parse `[atom, ...]` per-directive blocks
       like HE adapter. MTT-only channels (mork_trie, rholang_events,
       tier_used) remain None.
    """
    # Try JSON mode first.
    for line in stdout.splitlines():
        if line.startswith(MTT_OBSERVE_JSON_TAG):
            payload = line[len(MTT_OBSERVE_JSON_TAG):].strip()
            try:
                obs_dict = json.loads(payload)
                return Observation(
                    results=obs_dict.get("results", []),
                    errors=obs_dict.get("errors", []),
                    stdout=stdout,
                    stderr=stderr,
                    exit_code=exit_code,
                    terminates=exit_code == 0,
                    side_effects=obs_dict.get("side_effects", []),
                    mork_trie=obs_dict.get("mork_trie"),
                    rholang_events=obs_dict.get("rholang_events", []),
                    tier_used=obs_dict.get("tier_used"),
                )
            except json.JSONDecodeError:
                pass  # fall through to text mode

    # Text mode fallback.
    results: list[list[str]] = []
    errors: list[str] = []
    for line in stdout.splitlines():
        if line.startswith(MTT_OBSERVE_JSON_TAG):
            continue
        m = MTT_RESULT_LINE.match(line)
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


def run(test_path: Path, tier: str | None = None, profile: str = "core",
        features: list[str] | None = None, timeout: int = 30) -> Observation:
    """Run mettatron on test_path and return parsed observation."""
    args = [METTATRON_BIN, "--profile", profile]
    if tier:
        args.extend(["--tier", tier])
    for f in features or []:
        args.extend(["--feature", f])
    args.append(str(test_path))

    try:
        proc = subprocess.run(args, capture_output=True, text=True,
                              timeout=timeout, check=False)
    except FileNotFoundError:
        obs = Observation()
        obs._error = f"binary not found: {METTATRON_BIN}"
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
