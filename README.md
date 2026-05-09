# MeTTaTron Specification

**Spec version:** mettatron-spec-1.0.0-draft (initial draft, 2026-05-07).

**Reference implementation:** [MeTTaTron](https://github.com/f1r3fly-io/MeTTa-Compiler)
(local checkout at `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/`).

## What this is

A formal semantic specification for the **MeTTaTron** compiler — a pure-Rust,
4-tier (tree-walker → bytecode → JIT-stage1 → JIT-stage2) MeTTa-language evaluator
with deep MORK/PathMap byte-trie integration and Rholang-host bridge support.

The specification is designed for **3-way bisimilarity comparison** with two
sister projects:

- [`metta-specification`](../metta-specification/) — the MeTTa HE (`hyperon-experimental`) reference spec.
- [`petta-specification`](../petta-specification/) — the PeTTa (SWI-Prolog backend) reference spec.

## Spec layout

| Path | Contents |
|------|----------|
| `spec/` | 26 numbered files (§00–§25) + 9 appendices (A–I) |
| `spec/generated/` | Auto-derived inventories (`registered-special-forms.md`, etc.) regenerated from MeTTaTron source |
| `conformance/` | Paired `.metta` + `.expected.yaml` tests across 19 categories `M00`–`M18` |
| `mechanization/` | Rocq formalization (27 `.v` files; zero `Admitted`, zero `Axiom`, zero `Parameter`; parametric proof shape over `respecting_*` predicates absorbs all host-side properties — see `mechanization/PROOF_LOG.md`) |
| `verification/` | Python+bash harness (`verify-all.sh`, `run-conformance.py`, `tier-runner.py`, `compare.py`, generators, gates) |
| `docs/` | Pedagogical companion: `specification/`, `verification/`, `conformance/` subtrees |

## Reading paths

- **MeTTa HE users**: §00 → §06 (kernel SOS) → §07 (interpreter) → §20 (bisimilarity); cross-ref `metta-specification/spec/19-bisimilarity.md`. Note: post-rebase, `≈_HE` is the **divergence-relative** axis (HE catalog/print/error behavior is retained behind `--feature he-compat`); see App I §I.10.
- **PeTTa users**: §00 → §10 (bisimilarity overview, mirrors petta-spec §10) → §20 (canonical bisim); cross-ref `petta-specification/spec/10-bisimilarity.md`. Note: post-rebase, `≈_PT` is the **canonical** bisim relation — MeTTaTron's default semantics observationally agree with PeTTa.
- **MeTTaTron implementers**: §00 → §06 (SECK) → §07 (trampoline) → §11–§19 (per-op stdlib) → §23 (MORK forms) → §24 (tiered execution) → §25 (Rholang integration).
- **Theorists**: §06 → §08 → §20 → App D (metamathematics) → `mechanization/`.
- **Conformance checkers**: §21 → `conformance/profiles/` → `verification/verify-all.sh`.

## Profiles

| Profile | Includes |
|---------|----------|
| `mettatron-kernel` | M00–M07, M09a, M11(Ext-only), M16(kernel subset) |
| `mettatron-core` | kernel + M08, M09a–h, M10, M11, M12, M16 |
| `mettatron-full` | core + M13, M14, M15, M17, M18 |
| `mettatron-he-compat` | core minus Ext-3..7 (XFAIL); excludes M14 MORK, M17 memo |
| `mettatron-petta-compat` | declares PeTTa-supported categories; enables Ext-7 |

## Verification

`verification/verify-all.sh` exits 0 iff all 12 coverage gates are green
(see §21.x and `verification/coverage-report.md`).

## Status

Draft. See `spec/I-divergences.md` for the MTT-HE-NNN / MTT-PT-NNN / MTT-TI-NNN / MTT-RH-NNN
divergence ledger; §I.10 records the post-rebase reclassification under which `≈_PT`
is canonical and HE-aligned behavior is retained behind `--feature he-compat`. The
3-way alignment cross-walk (MeTTaTron ↔ MeTTa-HE ↔ PeTTa) is in `spec/J-three-way-alignment.md`.
