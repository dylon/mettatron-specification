"""
observation.py — Observation dataclass mirroring spec/20-bisimilarity.md §20.1.

The shape mirrors the Coq record in mechanization/Bisimilarity.v::observation
with additional channels (mork_trie, rholang_events, tier_used) that are
present only on MTT observations.

Reference:
  - spec/20-bisimilarity.md §20.1.1-20.1.10 (10 observable channels)
  - mechanization/Bisimilarity.v (record observation)
  - spec/J-three-way-alignment.md (consumer)
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any


@dataclass
class SideEffect:
    """One effect event from PT spec/16.1's 13-kind taxonomy."""
    kind: str  # stdout/stderr/halt/dynamic-db/nb-store/filesystem/process/prolog-ffi/janus/random/time/thread/swrite/assert/retract/mutex
    payload: Any = None


@dataclass
class Observation:
    """Common observation shape for HE/MTT/PT.

    All three implementations supply results, errors, stdout, stderr,
    exit_code, terminates, side_effects. Channels mork_trie,
    rholang_events, tier_used are MTT-only and remain None for HE/PT.
    """
    results: list[list[str]] = field(default_factory=list)
    """Per-directive result multi-set, alpha-canonicalized."""

    errors: list[str] = field(default_factory=list)
    """Error multi-set, alpha-canonicalized."""

    stdout: str = ""
    stderr: str = ""
    exit_code: int = 0
    terminates: bool = True

    side_effects: list[SideEffect] = field(default_factory=list)

    # MTT-only channels
    mork_trie: dict | None = None
    """MORK trie quotient observation per §20.1.6."""

    rholang_events: list[dict] = field(default_factory=list)
    """RSpace produce/consume events per §20.1.10."""

    tier_used: str | None = None  # T0/T1/T2/T3 — informative only

    # Diagnostics
    _error: str | None = None
    """Adapter-level error (binary not found, timeout, parse failure)."""

    def is_valid(self) -> bool:
        return self._error is None
