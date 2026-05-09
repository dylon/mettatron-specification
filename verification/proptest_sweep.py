#!/usr/bin/env python3
"""
proptest_sweep.py — Property-test sweep for 3-way bisimilarity.

Runs all spec-enumerated input shapes (via `bnf_generator.py`) against
HE/MTT/PT impls and classifies the resulting observation triples per the
§A.2.2 decision table from `spec/J-three-way-alignment.md`.

Usage:
  proptest_sweep.py --n 100 --d 4 --seed 42
  proptest_sweep.py --n 100 --d 4 --skip-impls he,pt   # MTT-only smoke

Output:
  conformance/three_way/observations/proptest_NNN.classified.json — per-program
  proptest_summary.json — histogram + spec-claim mismatch report

References:
  - spec/J-three-way-alignment.md §A.2.2 (decision-table classifier)
  - verification/observation_diff.py (decision-table impl)
  - verification/conformance_harness/adapter_*.py (3 working adapters)
  - V7 of the verification plan
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

# Local imports — both bnf_generator.py and observation_diff.py live in
# verification/, so add to path.
HARNESS_DIR = Path(__file__).resolve().parent / "conformance_harness"
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(HARNESS_DIR))

from bnf_generator import GeneratorConfig, gen_n  # type: ignore
from observation_diff import diff_three_way, CLASSES  # type: ignore
from observation import Observation                  # type: ignore
from adapter_he import run as run_he                  # type: ignore
from adapter_mettatron import run as run_mtt          # type: ignore
from adapter_petta import run as run_pt               # type: ignore


def write_program(prog: str) -> Path:
    """Write a program to a temp .metta file and return the path."""
    tmp = tempfile.NamedTemporaryFile(
        mode="w", suffix=".metta", delete=False, encoding="utf-8"
    )
    tmp.write(prog)
    tmp.close()
    return Path(tmp.name)


def run_one(prog: str, *, skip: set[str], timeout: int = 10) -> dict:
    """Run one program through all three impls and return the diff."""
    path = write_program(prog)
    try:
        he = run_he(path, timeout=timeout) if "he" not in skip else _placeholder(skip="he")
        mtt = run_mtt(path, timeout=timeout) if "mtt" not in skip else _placeholder(skip="mtt")
        pt = run_pt(path, timeout=timeout) if "pt" not in skip else _placeholder(skip="pt")
        return diff_three_way(he, mtt, pt)
    finally:
        path.unlink(missing_ok=True)


def _placeholder(skip: str) -> Observation:
    """Build a placeholder Observation for an impl we're not running."""
    obs = Observation()
    obs._error = f"skipped: {skip}"
    return obs


# --- W3.3 / HARNESS-AUDIT-009: spec-claim cross-check via MAPPING.yaml + J ---

def tag_program_with_concept_id(prog: str) -> str | None:
    """Map a generated program to a concept_id by analyzing its top-level shape.

    Heuristic: looks at the principal symbol of the first directive's atom.
    Returns None if no concept_id can be determined.

    Returns concept_id strings matching the App J §J.0 schema (e.g.,
    `ARITH-PLUS-EMPTY`, `MATCH-OCCURS-CHECK`, `KERNEL-EVAL`). Used by the
    sweep loop to look up App J's claimed pair_*_class.
    """
    # Strip leading whitespace and possible `! ` directive marker.
    line = prog.strip().splitlines()[0] if prog.strip() else ""
    if line.startswith("!"):
        line = line[1:].strip()
    if not line.startswith("("):
        return None
    # Extract first symbol after `(`.
    inner = line[1:].lstrip()
    # Find first whitespace-delimited token.
    sym_end = 0
    while sym_end < len(inner) and not inner[sym_end].isspace() and inner[sym_end] != ")":
        sym_end += 1
    sym = inner[:sym_end]
    # Look for known shape signatures.
    if "Empty" in line:
        if sym in {"+", "-", "*", "/", "%"}:
            return "ARITH-PLUS-EMPTY"
    if sym == "+" or sym == "-" or sym == "*" or sym == "/" or sym == "%":
        return "ARITH-CARTESIAN-NONDET" if "superpose" in line else "ARITH-PLUS-EMPTY"
    if sym in {"<", ">", "<=", ">="}:
        if '"' in line:
            return "ARITH-LT-STRING"
        return "ARITH-LT-STRING"  # fallback
    if sym in {"unify", "match"}:
        return "MATCH-JUDGMENT"
    if sym == "if":
        return "CTL-IF"
    if sym == "case":
        return "CTL-CASE-EMPTY-DEFAULT"
    if sym in {"chain", "let", "let*"}:
        return "KERNEL-CHAIN"
    if sym == "exec":
        return "MORK-EXEC"
    if sym == "coalg":
        return "MORK-COALG"
    if sym == "lookup":
        return "MORK-LOOKUP"
    if sym == "rulify":
        return "MORK-RULIFY"
    if sym == "catch" or sym == "throw":
        return "CTL-CATCH-THROW"
    if sym == "import!":
        return "MODULE-IMPORT-BASIC"
    if sym in {"add-atom", "remove-atom", "get-atoms"}:
        return "SPACE-ADD-REMOVE"
    return None


def lookup_J_claim(concept_id: str, j_appendix_path: Path) -> dict | None:
    """Look up a concept_id in App J and return its claimed (he_pt, he_mtt, pt_mtt) triple.

    Reads spec/J-three-way-alignment.md and finds the row with matching concept_id.
    Returns dict with keys `he_pt_class`, `he_mtt_class`, `pt_mtt_class`, or None.
    """
    if not j_appendix_path.exists():
        return None
    text = j_appendix_path.read_text()
    pattern = rf"\| `{re.escape(concept_id)}` \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| ([^|]+)"
    m = re.search(pattern, text)
    if not m:
        return None
    return {
        "he_pt_class": m.group(7).strip(),
        "he_mtt_class": m.group(8).strip(),
        "pt_mtt_class": m.group(9).strip(),
    }


import re  # noqa: E402  -- placed here so the helper functions above resolve


def cmd_sweep(args: argparse.Namespace) -> int:
    cfg = GeneratorConfig(
        max_depth=args.d,
        max_directives=args.max_directives,
        seed=args.seed,
    )
    skip: set[str] = set()
    if args.skip_impls:
        for tok in args.skip_impls.split(","):
            tok_str = tok.strip()
            if tok_str:
                skip.add(tok_str)

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    histogram = {c: {p: 0 for p in ("he_vs_mtt", "pt_vs_mtt", "he_vs_pt")}
                 for c in (*CLASSES, "pending")}
    error_counts = {"he": 0, "mtt": 0, "pt": 0, "harness": 0}
    total = 0

    # W3.3: spec-claim cross-check tracking
    j_path = Path(__file__).resolve().parent.parent / "spec" / "J-three-way-alignment.md"
    mismatches: list[dict] = []
    matched_count = 0
    unmappable_count = 0

    # W3.6: coverage tracking
    coverage = {
        "atom_kinds": {"Symbol": 0, "Variable": 0, "GroundedInt": 0, "GroundedFloat": 0,
                       "GroundedString": 0, "GroundedBool": 0, "Expression": 0, "Quoted": 0,
                       "Empty": 0, "Wildcard": 0, "BareDollar": 0},
        "directive_kinds": {"eval": 0, "add_atom": 0, "comment": 0, "empty_program": 0},
        "depth_distribution": {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
        "concept_ids_hit": {},
    }
    # W3.7: build-feature probe (run once at startup)
    build_features = _probe_build_features(skip)

    for i, prog in enumerate(gen_n(args.n, cfg)):
        total += 1

        # W3.6: per-program coverage tagging.
        _record_coverage(coverage, prog)

        try:
            result = run_one(prog, skip=skip, timeout=args.timeout)
        except Exception as e:
            error_counts["harness"] += 1
            print(f"  [#{i + 1}] HARNESS-ERROR: {e}", file=sys.stderr)
            continue

        # W3.3: try to tag with concept_id and check against App J claim.
        concept_id = tag_program_with_concept_id(prog)
        j_claim = lookup_J_claim(concept_id, j_path) if concept_id else None
        mismatch_entry: dict | None = None
        if j_claim is not None:
            obs = result["classification"]
            for pair_key in ("he_vs_mtt", "pt_vs_mtt", "he_vs_pt"):
                claimed = j_claim.get(pair_key, "").strip()
                observed = obs.get(pair_key, "").strip()
                # Treat "pending" / "evidence-pending" claimed-vs-anything as non-mismatch.
                if claimed in ("pending", "evidence-pending"):
                    continue
                if claimed and observed and claimed != observed:
                    mismatch_entry = {
                        "test_id": f"proptest/{i + 1:04d}",
                        "concept_id": concept_id,
                        "pair_key": pair_key,
                        "claimed": claimed,
                        "observed": observed,
                    }
                    mismatches.append(mismatch_entry)
            matched_count += 1
        elif concept_id:
            unmappable_count += 1

        # Save per-program classification.
        out_path = out_dir / f"proptest_{i + 1:04d}.classified.json"
        with out_path.open("w") as f:
            json.dump({
                "test_id": f"proptest/{i + 1:04d}",
                "program": prog,
                "classification": result["classification"],
                "pt_only_effects": result.get("pt_only_effects", []),
                "concept_id": concept_id,
                "j_claim": j_claim,
                "mismatch": mismatch_entry,
            }, f, indent=2)

        # Update histogram.
        for pair_key in ("he_vs_mtt", "pt_vs_mtt", "he_vs_pt"):
            cls = result["classification"].get(pair_key, "pending")
            histogram[cls][pair_key] = histogram[cls].get(pair_key, 0) + 1

        # Track adapter-level errors.
        for impl in ("he", "mtt", "pt"):
            channel_key = f"errors_{impl}"
            if channel_key in result.get("channels", {}):
                if result["channels"][channel_key]:
                    error_counts[impl] += 1

        if (i + 1) % 10 == 0:
            print(f"  [{i + 1}/{args.n}] sweeping...", file=sys.stderr)

    # Write summary.
    summary_path = out_dir / "proptest_summary.json"
    with summary_path.open("w") as f:
        json.dump({
            "total": total,
            "config": {
                "n": args.n,
                "max_depth": args.d,
                "seed": args.seed,
            },
            "skip_impls": list(skip),
            "histogram": histogram,
            "error_counts": error_counts,
            # W3.3: spec-claim cross-check summary.
            "concept_check": {
                "matched": matched_count,
                "unmappable": unmappable_count,
                "no_concept_id": total - matched_count - unmappable_count,
                "mismatch_count": len(mismatches),
                "mismatches": mismatches,
            },
            # W3.6: coverage scorecard.
            "coverage": coverage,
            # W3.7: per-adapter feature probe.
            "build_features": build_features,
        }, f, indent=2)
    print(f"\nSweep complete. Results in {out_dir}/")
    print(f"Summary: {summary_path}")
    print(f"Total: {total} programs")
    print(f"Errors: HE={error_counts['he']} MTT={error_counts['mtt']} PT={error_counts['pt']} harness={error_counts['harness']}")
    print(f"\nClassification histogram:")
    print(f"  {'Class':<32}{'he_vs_mtt':<14}{'pt_vs_mtt':<14}{'he_vs_pt':<14}")
    print("  " + "-" * 72)
    for c in (*CLASSES, "pending"):
        a = histogram[c]["he_vs_mtt"]
        b = histogram[c]["pt_vs_mtt"]
        d = histogram[c]["he_vs_pt"]
        print(f"  {c:<32}{a:<14}{b:<14}{d:<14}")
    return 0


# --- W3.6 / W3.7 helpers ---

def _probe_build_features(skip: set[str]) -> dict:
    """Probe each adapter's binary for version + features.

    Returns a dict of per-impl feature flags. Skipped impls are reported as
    `skipped`. Missing binaries are reported as `missing-binary`. Features
    that affect classification (MORK FFI for PT, JIT tier for MTT) are
    included so the harness summary can warn the user.
    """
    import subprocess
    features: dict[str, dict] = {}
    for impl, bin_path in [
        ("he", os.environ.get("HE_BIN", "")),
        ("mtt", os.environ.get("METTATRON_BIN", "")),
        ("pt", os.environ.get("PETTA_BIN", "")),
    ]:
        if impl in skip:
            features[impl] = {"status": "skipped"}
            continue
        if not bin_path:
            from importlib import import_module
            try:
                mod = import_module(f"adapter_{impl}")
                bin_path = getattr(mod, f"{impl.upper()}_BIN", "")
            except Exception:
                bin_path = ""
        if not bin_path or not Path(bin_path).exists():
            features[impl] = {"status": "missing-binary", "expected": bin_path}
            continue
        # Try `--version` (best-effort).
        try:
            result = subprocess.run(
                [bin_path, "--version"], capture_output=True, text=True, timeout=5
            )
            features[impl] = {
                "status": "available",
                "version": result.stdout.strip()[:200] or result.stderr.strip()[:200],
            }
        except Exception as e:
            features[impl] = {"status": "probe-failed", "error": str(e)}

    # Special probe: PT MORK FFI presence.
    if "pt" not in skip:
        mork_so = Path(os.environ.get("PETTA_BIN", "/home/dylon/Workspace/f1r3fly.io/PeTTa/run.sh"))
        mork_so = mork_so.parent / "mork_ffi" / "target" / "release" / "libmork_ffi.so"
        features.setdefault("pt", {})["mork_ffi"] = (
            "present" if mork_so.exists() else "missing"
        )
    return features


def _record_coverage(coverage: dict, prog: str) -> None:
    """Update coverage counters based on a single generated program."""
    # Count atom kinds (heuristic: scan for sigil/literal markers).
    if "$" in prog:
        coverage["atom_kinds"]["Variable"] += 1
        if " $\n" in prog or " $ " in prog or prog.endswith("$\n"):
            coverage["atom_kinds"]["BareDollar"] += 1
    if "_" in prog and " _" in prog or "(_" in prog:
        coverage["atom_kinds"]["Wildcard"] += 1
    if "(" in prog:
        coverage["atom_kinds"]["Expression"] += 1
    if "'" in prog:
        coverage["atom_kinds"]["Quoted"] += 1
    if '"' in prog:
        coverage["atom_kinds"]["GroundedString"] += 1
    if "True" in prog or "False" in prog:
        coverage["atom_kinds"]["GroundedBool"] += 1
    if "." in prog or "e" in prog:
        # Heuristic for float
        coverage["atom_kinds"]["GroundedFloat"] += 1
    if "Empty" in prog:
        coverage["atom_kinds"]["Empty"] += 1
    # Symbol always present (any identifier).
    coverage["atom_kinds"]["Symbol"] += 1

    # Directive kinds.
    lines = [l for l in prog.split("\n") if l.strip()]
    if not lines:
        coverage["directive_kinds"]["empty_program"] += 1
    for line in lines:
        if line.startswith(";"):
            coverage["directive_kinds"]["comment"] += 1
        elif line.startswith("!"):
            coverage["directive_kinds"]["eval"] += 1
        else:
            coverage["directive_kinds"]["add_atom"] += 1

    # Depth (paren nesting).
    depth = 0
    max_depth = 0
    for ch in prog:
        if ch == "(":
            depth += 1
            max_depth = max(max_depth, depth)
        elif ch == ")":
            depth -= 1
    bucket = min(max_depth, 5)
    coverage["depth_distribution"][bucket] = coverage["depth_distribution"].get(bucket, 0) + 1


def cmd_dry_run(args: argparse.Namespace) -> int:
    """Generate programs without running impls — useful for sanity checks."""
    cfg = GeneratorConfig(
        max_depth=args.d,
        max_directives=args.max_directives,
        seed=args.seed,
    )
    for i, prog in enumerate(gen_n(args.n, cfg)):
        print(f"=== Program {i + 1} ===")
        print(prog)
    return 0


def main() -> int:
    docstring = __doc__ if __doc__ else "proptest_sweep.py"
    parser = argparse.ArgumentParser(description=docstring.split("\n")[0])
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_sweep = sub.add_parser("sweep", help="Run sweep across all 3 impls")
    p_sweep.add_argument("-n", type=int, default=100, help="Number of programs")
    p_sweep.add_argument("-d", type=int, default=4, help="Max nesting depth")
    p_sweep.add_argument("--max-directives", type=int, default=5)
    p_sweep.add_argument("--seed", type=int, default=42)
    p_sweep.add_argument("--timeout", type=int, default=10)
    p_sweep.add_argument("--skip-impls", default="", help="comma-separated: he,mtt,pt")
    p_sweep.add_argument("--out-dir", default="conformance/three_way/observations/")

    p_dry = sub.add_parser("dry-run", help="Generate programs without running")
    p_dry.add_argument("-n", type=int, default=10)
    p_dry.add_argument("-d", type=int, default=4)
    p_dry.add_argument("--max-directives", type=int, default=5)
    p_dry.add_argument("--seed", type=int, default=42)

    args = parser.parse_args()
    cmds = {"sweep": cmd_sweep, "dry-run": cmd_dry_run}
    return cmds[args.cmd](args)


if __name__ == "__main__":
    sys.exit(main())
