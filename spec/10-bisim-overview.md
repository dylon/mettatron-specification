# §10 — Bisimilarity Overview ★

This is a **short navigation chapter** (~2-3 pages) — the canonical formal
treatment of bisimilarity is at **§20**.

## 10.1 What this chapter is [N]

§10 exists to mirror `petta-specification/spec/10-bisimilarity.md`'s
chapter placement. PeTTa users reading sister specs land at §10 expecting
bisimilarity content; this chapter directs them to MeTTaTron's canonical
chapter and explains the dual-lineage layout.

This chapter contains **NO formal content**. All inference rules,
classification taxonomies, and proof obligations are at §20.

## 10.2 Cross-reference to canonical §20 [N]

The canonical formal bisimilarity framework is **§20 — Bisimilarity &
Observational Equivalence**. §20 contains:

- The observation tuple definition `O = ⟨results, errors, side_effects, terminates?, mork_trie_quotient, rholang_events⟩`.
- The R.1–R.5 simulation framework (R.1–R.4 from metta-spec §19, R.5 NEW
  for tier transparency).
- The 3-axis bisimilarity relations `≈_HE`, `≈_PT`, `≈_tier`.
- The classification taxonomy of 11 classes.
- The MeTTaTron-Mini worked example with full proof.
- IEEE 754 caveats and non-determinism caveats.
- Strong vs. weak bisimulation.

**Read §20 next.**

## 10.3 Cross-reference to `petta-specification/spec/10-bisimilarity.md` [N]

PeTTa's bisimilarity chapter is at:

- `/home/dylon/Workspace/f1r3fly.io/petta-specification/spec/10-bisimilarity.md`

PeTTa-spec §10 establishes the **classification taxonomy** that MeTTaTron-spec
§20.12 adopts and extends:

- `same`
- `petta-semantic-difference` → renamed `mettatron-semantic-extension` /
  `mettatron-semantic-restriction` for MeTTaTron context
- `he-compat-library-gap`
- `feature-gated`
- `host-dependent`
- `host-scheduler-dependent`

MeTTaTron extends with:

- `tier-divergent` (intra-MeTTaTron, never cross-spec)
- `mork-form-only`
- `rholang-only`
- `text-cosmetic`

## 10.4 Cross-reference to `metta-specification/spec/19-bisimilarity.md` [N]

MeTTa HE's bisimilarity chapter is at:

- `/home/dylon/Workspace/f1r3fly.io/metta-specification/spec/19-bisimilarity.md`

metta-spec §19 establishes the **R.1–R.4 simulation framework** that
MeTTaTron-spec §20.6 adopts and extends with R.5:

- R.1 Initial configuration agreement
- R.2 Step matching (forward + backward, multi-step)
- R.3 Observation compatibility
- R.4 Termination preservation
- **R.5 Tier-transparency** (MeTTaTron-only)

The metta-spec MeTTa-Mini worked example is the basis for MeTTaTron-spec's
**MeTTaTron-Mini** worked example (§20.7); the MeTTaTron version adds
arithmetic-extension cases (Ext-3, Ext-4, Ext-5, Ext-6) and a single MORK
form.

## 10.5 Three-axis comparison rationale [I]

MeTTaTron is positioned between MeTTa HE and PeTTa as a third
implementation:

- **HE** — Rust kernel + plan-stack interpreter, AtomTrie storage.
- **PeTTa** — SWI-Prolog backend with translate-to-Prolog model.
- **MeTTaTron** — pure Rust 4-tier (tree-walker / bytecode / JIT) with MORK
  byte-trie integration and Rholang-host bridge.

The three-axis bisimilarity framework lets implementers and theorists
study:

1. **MeTTaTron ≈_HE HE** — does MeTTaTron honour HE's MeTTa semantics?
   Where do its 7 documented extensions (Ext-1..Ext-7) deviate?
2. **MeTTaTron ≈_PT PeTTa** — what does the surface-level overlap
   between MeTTaTron and PeTTa look like? PeTTa-compat shims (`reduce`,
   `progn`, byte-identity dedup `struct-unique-atom`) reduce the
   classification to `same` for many ops.
3. **MeTTaTron ≈_tier MeTTaTron@T_i** — does the JIT preserve user-visible
   semantics across all 4 tiers (T0/T1/T2/T3)?

## 10.6 Reading guide [I]

If you are familiar with…

- **MeTTa HE / metta-specification.** Read §06 (SECK), §08 (narrower types),
  §11–§19 (stdlib with Ext callouts), then §20 directly. The HE-axis bisim
  proof (R.1–R.4) is the canonical reading.
- **PeTTa / petta-specification.** You're already at §10. Continue to §20
  for canonical content. The PeTTa-axis bisim entries (`MTT-PT-NNN` in App I)
  identify divergences from PeTTa's translate-to-Prolog model.
- **Neither parent spec.** Read the preamble §00 carefully (it summarizes
  conventions), then §03 (atoms) → §06 (SECK) → §20 (bisim). The MeTTaTron
  Cheat Sheet at `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/METTATRON_CHEAT_SHEET.md`
  is the recommended high-level intro before entering the formal spec.
- **MeTTaTron implementation engineer.** Read §06 (SECK) → §07 (interpreter)
  → §11–§19 (stdlib per-op) → §23 (MORK forms) → §24 (tiered execution) →
  §25 (Rholang). §20 establishes the conformance criterion against HE/PeTTa.

## 10.7 Cross-references

- §00 Preamble (conventions, MeTTaTron-spec metavariables).
- §06 Kernel SECK semantics (the foundation of bisim simulations).
- §20 Bisimilarity & Observational Equivalence — **canonical chapter**.
- §21 Conformance (test suite).
- §24 Tiered Execution (R.5 transparency).
- App I HE/PeTTa/Tier divergence ledger.
- `/home/dylon/Workspace/f1r3fly.io/metta-specification/spec/19-bisimilarity.md` (HE-side).
- `/home/dylon/Workspace/f1r3fly.io/petta-specification/spec/10-bisimilarity.md` (PeTTa-side).
- `/home/dylon/Workspace/f1r3fly.io/petta-specification/spec/C-he-differences.md` (PeTTa's PHE-NNN ledger).
