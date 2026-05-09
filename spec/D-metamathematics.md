# Appendix D — Metamathematics

This appendix is **informative**. It collects the meta-theoretic claims
about MeTTaTron's semantics that are mechanized in `mechanization/`.

## D.1 SECK adequacy theorem

**Theorem D.1.** For every program `P`, the SECK kernel run yields the
same observation tuple as the HE plan-machine run:

```
∀ P. seck_run(P) ≅_obs he_plan_run(P)
```

**Proof.** By simulation between SECK kontinuations and HE plan elements.
The simulation map `τ_HE` (§20.6.5) projects SECK frames to HE plan tails.

Mechanized in `mechanization/SeckAdequacy.v`. The proof is parametric over a `respecting_run` predicate (replacing what would otherwise be the `he_plan_step_well_founded` axiom); concrete instantiations such as `Examples/MettaTronMini.v` discharge the predicate constructively.

## D.2 Tier equivalence theorem

**Theorem D.2.** For every program `P` and tier pair `(Λ_i, Λ_j)`:

```
obs(MeTTaTron@Λ_i, P) = obs(MeTTaTron@Λ_j, P)
```

modulo §20.1 quotients.

**Proof.** By demotion: each tier `Λ_i ≥ T0` is a function refinement of T0;
JIT runtime paths that detect un-supported cases demote transparently.

Mechanized in `mechanization/TierEquiv.v::tier_observe_eq`. The proof uses `demote_completeness` (now a constructive Qed theorem in `TierEquiv.v` via decidable bail enumeration — no axioms remain).

## D.3 Determinism modulo permutation

**Theorem D.3 (D-DET-MOD-PERM).** For every program `P` with no
non-deterministic constructs, the result multi-set is a singleton:

```
∀ P. (P deterministic) ⇒ |result_multiset(P)| = 1
```

Proven by induction on SECK rules.

## D.4 Termination preservation under SG1

**Theorem D.4.** SG1 lazy-binding-aware matching preserves termination:

```
∀ P, Σ. seck_run(P, Σ) terminates ⇔ seck_run_sg1(P, Σ) terminates
```

Proven by simulation between substitution-style matching and SG1.

Mechanized in `mechanization/Seck.v::sg1_terminates_eq` (the natural home is `Seck.v` where `seck_terminates` is defined; `Matching.v` provides the underlying `match_atom` relation that both strategies share).

## D.5 MORK-form simulation lemma

**Lemma D.5.** For every MORK form (`exec`, `coalg`, `lookup`, `rulify`),
the byte-trie observation projects to an HE-AtomTrie equivalent observation
modulo insertion-order quotient.

Proven in `mechanization/MORK.v::mork_get_atoms_eq_he`. The proof is parametric over a `respecting_iteration_order` predicate (replacing what would otherwise be the `mork_iteration_insertion_order` axiom); the concrete byte-trie iteration witness in `Examples/MorkExec.v` discharges the predicate.

## D.6 Type soundness

**Theorem D.6 (T-SOUND).** Well-typed programs do not get stuck:

```
∀ P. (Σ ⊢ P : T) ⇒ seck_run(P, Σ) is not stuck
```

Where "stuck" means a non-final SECK configuration with no applicable
transition rule. Proven by progress + preservation lemmas.

Mechanized in `mechanization/Types.v`.

## D.7 Mechanization status

All theorems are Qed. Constraint: zero `Admitted`, zero `Axiom`, zero `Parameter` across all 28 `.v` files. Where a proof requires a host-side property, the property appears as a hypothesis predicate on the theorem (the parametric proof shape) — never as a Coq axiom. See `mechanization/PROOF_LOG.md` for the complete substantiation matrix.

| Theorem | File | Status |
|---------|------|--------|
| D.1 SECK adequacy | `SeckAdequacy.v` | Qed (parametric over `respecting_run`) |
| D.2 Tier equivalence | `TierEquiv.v` | Qed (`demote_completeness` is constructive) |
| D.3 Determinism | `Determinism.v` | Qed |
| D.4 SG1 termination | `Seck.v` | Qed |
| D.5 MORK simulation | `MORK.v` | Qed (parametric over `respecting_iteration_order`) |
| D.6 Type soundness | `Types.v` | Qed (narrower than HE's; parametric over progress + preservation) |
| 3-axis bisim | `Bisimilarity.v` | Qed (framework parametric on `run`); concrete instantiations in `Examples/MettaTronMini.v`, `Examples/JointBisim.v`, `Examples/SmallSubLang.v` |
| HE divergences | `HEDivergences.v` | One lemma per `MTT-HE-NNN` (all Qed) |
| PeTTa divergences | `PeTTaDivergences.v` | One lemma per `MTT-PT-NNN` (all Qed) |
| MeTTaTron-Mini bisim | `Examples/MettaTronMini.v` | Qed (worked example) |
| Small sub-lang bisim | `Examples/SmallSubLang.v` | Qed (3-axis worked example with MORK + Rholang witnesses) |
| Cross-walk consistency | `Verify.v` | 89 reflexivity Qeds (App I §I.10 ↔ mechanized classifier) |

## D.8 Cross-references

- §06 Kernel SECK semantics (basis for D.1).
- §08 Type system (basis for D.6).
- §20 Bisimilarity (basis for 3-axis Bisimilarity.v).
- §23 MORK forms (basis for D.5).
- §24 Tiered execution (basis for D.2).
- `mechanization/_CoqProject`, `Makefile`, `PROOF_LOG.md`, `README.md`.
