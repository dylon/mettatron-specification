"""
normalize.py — Per-spec observation normalization.

Implements the normalization protocol from spec/J-three-way-alignment.md §A.2.1:

1. HE-side: strip "Did you mean?" Levenshtein hints; rename HE #N var IDs.
2. MTT-side: strip 'sym cosmetic surface; strip Spanned wrappers.
3. PT-side: rename Prolog $_2724-style vars to $_0..n.
4. Unified: pair-wise comparison via observation_equiv per Coq Observations.v.

Reference:
  - spec/J-three-way-alignment.md §A.2.1 (protocol)
  - spec/20-bisimilarity.md §20.1.1 (alpha canonicalization)
  - petta-specification/verification/compare_observations.py:13 (PT regex source)
  - metta-specification/verification/conformance_harness/alpha.py (HE alpha)
"""

from __future__ import annotations

import re
from typing import Iterable

from observation import Observation, SideEffect


# PeTTa SWI-Prolog generated var pattern: $_<digits>.
PT_VAR_TOKEN = re.compile(r"\$_\d+")

# HE numeric var-ID suffix: $name#N where N is the AtomicUsize ID.
HE_VAR_ID = re.compile(r"(\$[a-zA-Z_][a-zA-Z_0-9]*)#\d+")

# MTT cosmetic quote: 'sym becomes sym for canonical comparison.
MTT_COSMETIC_QUOTE = re.compile(r"'([a-zA-Z_][a-zA-Z_0-9]*)")

# HE Levenshtein hint suffix in error messages.
HE_LEVENSHTEIN_HINT = re.compile(r"\s*Did you mean\??\s*[`'\"][^`'\"]*[`'\"]\.?\s*$", re.MULTILINE)


def normalize_he(obs: Observation) -> Observation:
    """Strip HE-specific cosmetic shape: Levenshtein hints, var-ID suffixes."""
    return Observation(
        results=[[normalize_he_atom(r) for r in rs] for rs in obs.results],
        errors=[normalize_he_atom(e) for e in obs.errors],
        stdout=HE_LEVENSHTEIN_HINT.sub("", obs.stdout),
        stderr=HE_LEVENSHTEIN_HINT.sub("", obs.stderr),
        exit_code=obs.exit_code,
        terminates=obs.terminates,
        side_effects=obs.side_effects,
        mork_trie=None,
        rholang_events=[],
        tier_used=None,
        _error=obs._error,
    )


def normalize_he_atom(s: str) -> str:
    """Apply HE-side rewrites to a single atom string."""
    s = HE_LEVENSHTEIN_HINT.sub("", s)
    s = HE_VAR_ID.sub(r"\1", s)
    return s.strip()


def normalize_mtt(obs: Observation) -> Observation:
    """Strip MTT-specific cosmetic shape: 'sym quotes, Spanned wrappers."""
    return Observation(
        results=[[normalize_mtt_atom(r) for r in rs] for rs in obs.results],
        errors=[normalize_mtt_atom(e) for e in obs.errors],
        stdout=obs.stdout,
        stderr=obs.stderr,
        exit_code=obs.exit_code,
        terminates=obs.terminates,
        side_effects=obs.side_effects,
        mork_trie=obs.mork_trie,  # preserve for App J §J.20
        rholang_events=obs.rholang_events,  # preserve for App J §J.21
        tier_used=obs.tier_used,
        _error=obs._error,
    )


def normalize_mtt_atom(s: str) -> str:
    """Apply MTT-side rewrites to a single atom string."""
    s = MTT_COSMETIC_QUOTE.sub(r"\1", s)
    return s.strip()


def normalize_pt(obs: Observation) -> Observation:
    """Strip PT-specific cosmetic shape: rename Prolog vars to canonical IDs."""
    return Observation(
        results=[[canonicalize_pt_vars(r) for r in rs] for rs in obs.results],
        errors=[canonicalize_pt_vars(e) for e in obs.errors],
        stdout=canonicalize_pt_vars(obs.stdout),
        stderr=canonicalize_pt_vars(obs.stderr),
        exit_code=obs.exit_code,
        terminates=obs.terminates,
        side_effects=obs.side_effects,
        mork_trie=None,
        rholang_events=[],
        tier_used=None,
        _error=obs._error,
    )


def canonicalize_pt_vars(s: str) -> str:
    """Rename $_<random>-style PT vars to $_0, $_1, ... in left-to-right order."""
    seen: dict[str, int] = {}
    next_id = [0]

    def rewrite(match: re.Match) -> str:
        token = match.group(0)
        if token not in seen:
            seen[token] = next_id[0]
            next_id[0] += 1
        return f"$_{seen[token]}"

    return PT_VAR_TOKEN.sub(rewrite, s)


# Side-effect mapping table (J §A.2.3): PT effect kind → HE/MTT projection.
PT_TO_MTT_EFFECT_MAP = {
    "stdout": "stdout",
    "stderr": "stderr",
    "halt": "exit_code",
    "dynamic-db": "feature-gated",  # MORK transaction in MTT post-rebase
    "nb-store": "feature-gated",
    "filesystem": "fileio",
    "process": "feature-gated",
    "prolog-ffi": "feature-gated",
    "janus": "feature-gated",
    "random": "host-dependent",
    "time": "host-dependent",
    "thread": "host-scheduler-dependent",
    "swrite": "stdout",
    "assert": "feature-gated",
    "retract": "feature-gated",
    "mutex": "host-scheduler-dependent",
}


def project_pt_effects(effects: list[SideEffect]) -> tuple[list[SideEffect], list[str]]:
    """Split PT effects into (projectable, pt_only) per §A.2.3 mapping.

    Returns (projectable, pt_only_kinds). The projectable list is what
    can be compared against MTT's observation; pt_only_kinds is recorded
    for audit but suppressed from pair-wise diff.
    """
    projectable: list[SideEffect] = []
    pt_only: list[str] = []
    for e in effects:
        target = PT_TO_MTT_EFFECT_MAP.get(e.kind, "feature-gated")
        if target in ("stdout", "stderr", "exit_code", "fileio"):
            projectable.append(e)
        else:
            pt_only.append(e.kind)
    return projectable, pt_only


def multiset_eq(xs: Iterable[str], ys: Iterable[str]) -> bool:
    """Multi-set equality on strings (alpha-canonicalized upstream)."""
    xs_l = sorted(xs)
    ys_l = sorted(ys)
    return xs_l == ys_l
