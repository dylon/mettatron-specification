#!/usr/bin/env python3
"""
observation_diff.py — Three-way observation diff with classification.

Implements the decision-table classification from spec/J-three-way-alignment.md
§A.2.2. Given (P, obs_HE, obs_MTT, obs_PT), normalizes per-spec then assigns
a §20.12 11-class classification to each pair (he_vs_mtt, pt_vs_mtt, he_vs_pt).

Usage:
  observation_diff.py --mapping conformance/three_way/MAPPING.yaml \
                      --output conformance/three_way/observations/

  observation_diff.py --fixture <test_id> --he-out <path> --mtt-out <path> --pt-out <path>

Output: per-fixture .classified.json under observations/, plus a summary report.

References:
  - spec/J-three-way-alignment.md §A.2.2 (decision table)
  - spec/20-bisimilarity.md §20.12 (11-class taxonomy)
  - mechanization/HEDivergences.v (divergence_class enum)
  - mechanization/PeTTaDivergences.v (PT-axis classifications)
"""

from __future__ import annotations

import argparse
import json
import sys
from dataclasses import asdict
from pathlib import Path

# Add conformance_harness to path for sibling imports.
HARNESS_DIR = Path(__file__).resolve().parent / "conformance_harness"
sys.path.insert(0, str(HARNESS_DIR))

from observation import Observation, SideEffect          # type: ignore
from normalize import (                                   # type: ignore
    normalize_he,
    normalize_mtt,
    normalize_pt,
    project_pt_effects,
    multiset_eq,
)


# 11-class taxonomy from §20.12.
CLASSES = (
    "same",
    "mettatron-semantic-extension",
    "mettatron-semantic-restriction",
    "tier-divergent",
    "mork-form-only",
    "rholang-only",
    "feature-gated",
    "host-dependent",
    "host-scheduler-dependent",
    "text-cosmetic",
    "he-compat-library-gap",
)


def classify_pair(a: Observation, b: Observation, *, name_a: str, name_b: str) -> str:
    """Decision-table classification of (a, b) per §A.2.2.

    Returns one of the 11 classes. The decision table is conservative —
    when in doubt, returns "host-dependent" rather than "same".

    W3.2 / HARNESS-AUDIT-008: distinguish skipped impls and missing-binary
    cases from genuine runtime errors. Skipped/missing → "pending" (no
    observation made). Genuine runtime errors → "host-dependent".
    """
    def _is_skipped(err: str | None) -> bool:
        if err is None:
            return False
        return err.startswith("skipped:") or err.startswith("binary not found:")

    if _is_skipped(a._error) or _is_skipped(b._error):
        return "pending"
    if a._error or b._error:
        return "host-dependent"

    # Channel agreement.
    results_eq = (
        len(a.results) == len(b.results)
        and all(multiset_eq(rs_a, rs_b)
                for rs_a, rs_b in zip(a.results, b.results))
    )
    errors_eq = multiset_eq(a.errors, b.errors)
    stdout_eq = a.stdout.strip() == b.stdout.strip()
    stderr_eq = a.stderr.strip() == b.stderr.strip()
    exit_eq = a.exit_code == b.exit_code
    terminates_eq = a.terminates == b.terminates

    # MTT-only channels: when one side has rholang_events or mork_trie and
    # the other doesn't, that's a mork-form-only or rholang-only divergence.
    mtt_specific = bool(
        (a.rholang_events and not b.rholang_events)
        or (b.rholang_events and not a.rholang_events)
    )
    mork_specific = (a.mork_trie and not b.mork_trie) or (b.mork_trie and not a.mork_trie)

    # All channels match → `same`.
    if results_eq and errors_eq and stdout_eq and stderr_eq and exit_eq and terminates_eq:
        if mtt_specific:
            return "rholang-only"
        if mork_specific:
            return "mork-form-only"
        return "same"

    # Tier-divergent within MTT (when name_a/name_b indicate tier differences).
    if "T0" in (name_a, name_b) and ("T1" in (name_a, name_b)
                                     or "T2" in (name_a, name_b)
                                     or "T3" in (name_a, name_b)):
        if exit_eq and stdout_eq and stderr_eq:
            return "tier-divergent"

    # Differ only in stdout/stderr text — text-cosmetic.
    if results_eq and errors_eq and exit_eq and terminates_eq:
        if not stdout_eq or not stderr_eq:
            return "text-cosmetic"

    # MTT extends comparison (e.g., MTT produces result, comparison produces error).
    if name_a == "mtt" or name_b == "mtt":
        # If MTT has results where the other side has errors, that's an extension.
        mtt_obs = a if name_a == "mtt" else b
        other_obs = b if name_a == "mtt" else a
        mtt_has_results = sum(len(rs) for rs in mtt_obs.results) > 0
        other_has_errors = len(other_obs.errors) > 0
        if mtt_has_results and other_has_errors:
            return "mettatron-semantic-extension"

    # MORK or Rholang specific.
    if mtt_specific:
        return "rholang-only"
    if mork_specific:
        return "mork-form-only"

    # Default: feature-gated divergence.
    return "feature-gated"


def diff_three_way(
    obs_he: Observation,
    obs_mtt: Observation,
    obs_pt: Observation,
) -> dict:
    """Compute three pair classifications + per-channel diff."""
    obs_he_n = normalize_he(obs_he)
    obs_mtt_n = normalize_mtt(obs_mtt)
    obs_pt_n = normalize_pt(obs_pt)

    # PT effect projection: split into projectable + pt_only.
    pt_effects, pt_only = project_pt_effects(obs_pt_n.side_effects)
    obs_pt_n.side_effects = pt_effects

    return {
        "classification": {
            "he_vs_mtt": classify_pair(obs_he_n, obs_mtt_n, name_a="he", name_b="mtt"),
            "pt_vs_mtt": classify_pair(obs_pt_n, obs_mtt_n, name_a="pt", name_b="mtt"),
            "he_vs_pt":  classify_pair(obs_he_n, obs_pt_n,  name_a="he", name_b="pt"),
        },
        "pt_only_effects": pt_only,
        "channels": {
            "results_he":  obs_he_n.results,
            "results_mtt": obs_mtt_n.results,
            "results_pt":  obs_pt_n.results,
            "errors_he":  obs_he_n.errors,
            "errors_mtt": obs_mtt_n.errors,
            "errors_pt":  obs_pt_n.errors,
            "exit_he":  obs_he_n.exit_code,
            "exit_mtt": obs_mtt_n.exit_code,
            "exit_pt":  obs_pt_n.exit_code,
        },
    }


def cmd_pair(args: argparse.Namespace) -> int:
    """Diff a single fixture given three observation JSONs."""
    he = Observation(**json.load(open(args.he_out)))
    mtt = Observation(**json.load(open(args.mtt_out)))
    pt = Observation(**json.load(open(args.pt_out)))
    result = diff_three_way(he, mtt, pt)
    json.dump(result, sys.stdout, indent=2)
    print()
    return 0


def cmd_summary(args: argparse.Namespace) -> int:
    """Aggregate per-fixture .classified.json files into a histogram."""
    obs_dir = Path(args.obs_dir)
    histogram: dict[str, int] = {c: 0 for c in CLASSES}
    histogram["pending"] = 0
    pair_keys = ("he_vs_mtt", "pt_vs_mtt", "he_vs_pt")
    pair_histograms = {k: dict(histogram) for k in pair_keys}
    total = 0

    for jp in obs_dir.glob("*.classified.json"):
        total += 1
        data = json.loads(jp.read_text())
        cls = data.get("classification", {})
        for k in pair_keys:
            v = cls.get(k, "pending")
            pair_histograms[k][v] = pair_histograms[k].get(v, 0) + 1

    print(f"Total classified: {total}")
    print()
    print(f"{'Class':<32}{'he_vs_mtt':<14}{'pt_vs_mtt':<14}{'he_vs_pt':<14}")
    print("-" * 74)
    for c in (*CLASSES, "pending"):
        a = pair_histograms["he_vs_mtt"].get(c, 0)
        b = pair_histograms["pt_vs_mtt"].get(c, 0)
        d = pair_histograms["he_vs_pt"].get(c, 0)
        print(f"{c:<32}{a:<14}{b:<14}{d:<14}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_pair = sub.add_parser("pair", help="Diff one fixture given three observation JSONs")
    p_pair.add_argument("--he-out", required=True)
    p_pair.add_argument("--mtt-out", required=True)
    p_pair.add_argument("--pt-out", required=True)

    p_summary = sub.add_parser("summary", help="Aggregate classifications into histogram")
    p_summary.add_argument("--obs-dir", default="conformance/three_way/observations/")

    args = parser.parse_args()
    cmds = {"pair": cmd_pair, "summary": cmd_summary}
    return cmds[args.cmd](args)


if __name__ == "__main__":
    sys.exit(main())
