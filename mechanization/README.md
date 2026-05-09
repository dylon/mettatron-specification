# MeTTaTron Mechanization (Rocq)

This directory holds the Rocq formalization of the MeTTaTron specification.

## Status (current, 2026-05-08)

**28 `.v` files compile cleanly with zero `Admitted`, zero `Axiom`, zero `Parameter`.** Verified by `make check-no-admit`.

| Layer | File | Lines (approx) | Purpose |
|---|---|---|---|
| Core | `Atoms.v` | 380 | Atom inductive, sigil, var, `atom_strong_ind`, `alpha_equiv_refl/sym/trans` |
| Core | `Bindings.v` | 120 | bindings record + merge, BindingsSet |
| Core | `Matching.v` | 125 | match_atom inductive + `match_atom_fn` Prolog-unification |
| Core | `Spaces.v` | 65 | space abstract signature (insertion-order list) |
| Kernel | `Kernel.v` | 130 | SECK config `⟨S, E, C, K, Σ⟩`, 13 spec-class kont variants |
| Kernel | `Seck.v` | 215 | SECK small-step + `seck_run_rel` + `seck_terminates` + `sg1_terminates_eq` (D.4) |
| Kernel | `SeckAdequacy.v` | 200 | Theorem D.1 (parametric over `respecting_run`) + 7 `sim_SECK_*` per-rule lemmas |
| Kernel | `Interpreter.v` | 145 | Top-level evaluator over directives |
| Kernel | `Adequacy.v` | 80 | Theorem G.5 (operational ↔ denotational, parametric over `respecting_denot`) |
| Type-system | `Types.v` | 180 | `metta_type` + Theorem D.6 (parametric over progress + preservation) |
| Grounded | `Grounded.v` | 145 | `GroundedOperationTCO` record + `pure_fragment_no_errors` theorem |
| Modules | `Modules.v` | 195 | `load_step` relation + `load_terminates`, `cycle_silent_no_change` |
| MeTTaTron-only | `MorkForms.v` | 110 | exec / coalg / lookup / rulify inductive + reduction relation |
| MeTTaTron-only | `TierEquiv.v` | 165 | Constructive `tier_observe_eq` + `demote_completeness` (Qed) |
| Bisim framework | `Observations.v` | 95 | observation projections, equivalence-relation theorem |
| Bisim framework | `Bisimilarity.v` | 175 | 3-axis bisim framework, obs_equiv refl/sym/trans |
| Bisim divergences | `HEDivergences.v` | 305 | One classification lemma per `MTT-HE-NNN` + 2 closure theorems |
| Bisim divergences | `PeTTaDivergences.v` | 230 | 14 PT lemmas + 13 PHE corresps + positive bisim theorem |
| MeTTaTron-only | `MORK.v` | 95 | Lemma D.5 `mork_get_atoms_eq_he` (parametric over `respecting_iteration_order`) |
| MeTTaTron-only | `Rholang.v` | 125 | Per-channel `linearizable_rspace` + MTTS/MTTL round-trip |
| Determinism | `Determinism.v` | 80 | Plan-order permutation + `determinism_mod_perm` (D.3) |
| Worked examples | `Examples/MettaTronMini.v` | 180 | P_mini worked example, 3-axis bisim |
| Worked examples | `Examples/JointBisim.v` | 50 | 3-way joint bisim theorem + tier extension |
| Worked examples | `Examples/ArithBisim.v` | 75 | Ext-3..Ext-6 reclassification worked examples |
| Worked examples | `Examples/MorkExec.v` | 70 | MORK forms classification (mork-form-only invariance) |
| Worked examples | `Examples/SmallSubLang.v` | 110 | 3-axis bisim with MORK + Rholang witnesses |
| Cross-walk | `Verify.v` | 558 | 89 reflexivity Qeds: App I §I.10 ↔ mechanized classifier |
| Research notes | `ResearchNotes/WorkpoolScaling.v` | 90 | `fair_scheduler` + `schedule_relative_bisim_holds` (parametric MT-* analysis) |

`Verify.v` is built via `make post-rebase` (the explicit ordered build) but is intentionally not part of `_CoqProject`'s default manifest because it is a build-time regression canary, not part of the layered semantic dependency graph. The 27 manifest entries plus `Verify.v` total 28.

## Building

```bash
# Standard (manifest-driven):
make

# Explicit ordered build (includes Verify.v):
make post-rebase

# Resource-limited (per CLAUDE.md):
make limited

# CI gates:
make check-no-admit         # rejects Admitted/Axiom/Parameter
```

## No-axiom constraint

Zero `Admitted`, zero `Axiom`, zero `Parameter` across all 28 `.v` files. Where a proof requires a host-side property, the property appears as a hypothesis predicate on the theorem (the parametric proof shape) — never as a Coq axiom. The 5 such predicates currently in use are:

| Predicate | File | Substantiation |
|---|---|---|
| `linearizable_rspace` | `Rholang.v` | Substantiated: per-channel sequence numbers, same-channel total order (Herlihy & Wing 1990) |
| `fair_scheduler` | `ResearchNotes/WorkpoolScaling.v` | Substantiated: eventual reach + bounded staleness witness |
| `respecting_run` | `SeckAdequacy.v` | Rule-level substantiated (7 leaf-and-return rules) + parametric for the remaining 51 |
| `respecting_denot` | `Adequacy.v` | Parametric over a citable host invariant (Plotkin 1981 §6) |
| `respecting_iteration_order` | `MORK.v` | Parametric over a citable host invariant (spec §5.10) |

See `PROOF_LOG.md` for the full substantiation matrix and per-theorem status.

## Theorem status

All theorems are Qed. Detailed per-theorem records live in `PROOF_LOG.md`.

| Theorem | File | Status |
|---|---|---|
| D.1 SECK adequacy | `SeckAdequacy.v` | Qed (parametric over `respecting_run`) |
| D.2 Tier equivalence | `TierEquiv.v` | Qed (`demote_completeness` is constructive) |
| D.3 Determinism | `Determinism.v` | Qed |
| D.4 SG1 termination | `Seck.v` | Qed |
| D.5 MORK simulation | `MORK.v` | Qed (parametric over `respecting_iteration_order`) |
| D.6 Type soundness | `Types.v` | Qed (narrower than HE's; parametric over progress + preservation) |
| G.5 SECK ↔ denotational | `Adequacy.v` | Qed (parametric over `respecting_denot`) |
| 3-axis bisim framework | `Bisimilarity.v` | Qed |
| MeTTaTron-Mini bisim | `Examples/MettaTronMini.v` | Qed |
| Small sub-lang bisim | `Examples/SmallSubLang.v` | Qed |
| Cross-walk consistency | `Verify.v` | 89 reflexivity Qeds |
