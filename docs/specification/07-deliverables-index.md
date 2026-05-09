# Deliverables Index — 3-Way Bisimilarity & Tier-Alignment Work

This document is a navigation guide to the artifacts produced by the
3-way bisimilarity derivation, MeTTaTron-on-PeTTa re-base specification,
and tier-alignment audit. Use it to locate the right artifact for a
given question.

## "How can I derive bisimilarity comparisons among MTT, MeTTa-HE, and PeTTa?"

Read in this order:

1. **`spec/J-three-way-alignment.md`** — the central 3-way alignment matrix.
   156 concept rows × 14 columns including three pair-class columns
   (`he_pt_class`, `he_mtt_class`, `pt_mtt_class`).
2. **`spec/I-divergences.md §I.10`** — post-rebase reclassifications of
   App I rows. `§I.10.4` cross-walks PHE-001..013 to MTT-PT rows.
3. **`spec/20-bisimilarity.md §20.5`** — three formal bisim relations
   (`≈_PT` canonical post-rebase, `≈_HE` divergence-relative, `≈_tier`
   intra-MTT).
4. **`mechanization/Bisimilarity.v`** — Rocq formalization of the three
   relations parametric on a `run` function. Zero `Admitted`/`Axiom`/`Parameter`.

## "What changes in MeTTaTron to shift from MeTTa-HE to PeTTa?"

Read in this order:

1. **`docs/specification/05-rebase-rationale.md`** — why the rebase, why the
   architecture (PathMap+MORK vs WAM), why MM2-on-MORK as substrate.
2. **`docs/specification/06-pt-semantic-mapping.md`** — per-PT-primitive
   developer reference for the MM2-on-MORK realization.
3. **`docs/migration/01-he-to-pt-migration-guide.md`** — per-feature
   migration guide for users currently relying on HE-aligned MTT.
4. **`spec/I-divergences.md §I.10`** — full ledger of which classifications
   change and how.
5. **`spec/06-kernel-semantics.md §6.12`** — post-rebase SECK kontinuation
   variants (`K-Drop`, `K-Cut-Barrier`, `K-NegAsFailure`, `K-Catch-PT`,
   `K-MM2-Query-Branch`).
6. **`spec/04-matching.md §4.11`** — Prolog unification rules.
7. **`spec/05-spaces.md §5.9a`** — MM2 query language as PT substrate;
   coverage proof contract.
8. **`spec/08-type-system.md §8.13`** — Prolog-predicate type system.
9. **`spec/C-errors.md §C.11`** — `(Error Type Ctx)` shape per PHE-009.
10. **`/home/dylon/.claude/plans/how-can-i-derive-humble-cray.md`** — the
    full implementation plan with required-changes specification (no
    time-frame estimates per user request).

## "Are the four MeTTaTron tiers (T0/T1/T2/T3) semantically aligned?"

Per the audit on 2026-05-08: **No, materially not aligned**. Read:

1. **`spec/K-tier-bugs-and-fixes.md`** — the consolidated bug ledger.
   43 divergences (15 T0 bugs, 13 T0↔T1, 15 T0↔T2/T3) with bug-fix
   specifications and tier-alignment requirements.
2. **`spec/I-divergences.md §I.3.1`** — the 22 new tier-internal
   ledger entries (`MTT-TI-007..028`) plus correction notes for the
   pre-existing `MTT-TI-001..006` rows.
3. **`mechanization/TierEquiv.v`** — the constructive proof framework
   for `tier_observe_eq`. Parametric on a `tier_obs_preserved`
   hypothesis discharged when each `run_TX_fixed` matches the
   gold-standard T0.

**Severity rollup**: 9 critical, 18 major, 16 minor.

**Fix sequencing** (per K.6): T0 bugs first → T1 fixes → T2/T3 fixes.

## Conformance harness

| Artifact | Purpose |
|---|---|
| `verification/three_way_align.py` | Ledger reconciliation; `check`, `inventory`, `regenerate` subcommands |
| `verification/observation_diff.py` | 3-way observation diff with §A.2.2 decision-table classification |
| `verification/conformance_harness/observation.py` | `Observation` dataclass mirroring spec §20.1 |
| `verification/conformance_harness/normalize.py` | Per-spec normalization (HE/MTT/PT) + PT effect projection |
| `verification/conformance_harness/adapter_he.py` | HE subprocess driver with `parse_output` |
| `verification/conformance_harness/adapter_mettatron.py` | MTT subprocess driver |
| `verification/conformance_harness/adapter_petta.py` | PT subprocess driver |
| `conformance/three_way/MAPPING.yaml` | Concept → fixture mapping |
| `spec/generated/unified_observation.schema.yaml` | JSON-Schema for unified envelope |

End-to-end run:

```sh
verification/three_way_align.py check
verification/observation_diff.py pair --he-out ... --mtt-out ... --pt-out ...
verification/three_way_align.py regenerate
```

## Mechanization

```sh
make -C mechanization post-rebase   # compile 7 post-rebase files
make -C mechanization check-no-admit  # verify zero Admitted/Axiom/Parameter
make -C mechanization limited        # resource-bounded full build
```

7 files; all `Qed`. See `PROOF_LOG.md` for per-theorem status and
the host-axiom negotiation request.

## Conformance profiles

| Profile | Status |
|---|---|
| `mettatron-petta-compat.yaml` | **Canonical post-rebase** |
| `mettatron-he-compat.yaml` | Feature-gated under `--feature he-compat` |
| `mettatron-kernel.yaml`, `-core.yaml`, `-full.yaml` | Updated for PT semantic core |

Migration: `docs/conformance/02-petta-compat-as-canonical.md`.

## Plan

`/home/dylon/.claude/plans/how-can-i-derive-humble-cray.md` — the
master plan covering all four workstreams (A: harness, B: mechanization,
C: re-base, D: documentation) plus the post-audit tier-alignment work.
