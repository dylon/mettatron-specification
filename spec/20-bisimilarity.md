# §20 — Bisimilarity & Observational Equivalence ★

This is the canonical bisimilarity chapter. The short navigation chapter
§10 directs readers here.

## 20.1 Observable channels [N]

The observation tuple `O` for an implementation `I` running program `P` is:

```
obs(I, P) = ⟨ result_directives, error_multi_set,
              side_effect_stream, terminates?,
              mork_trie_quotient, rholang_event_stream ⟩
```

### 20.1.1 Result multi-set [N]

For each top-level `! atom` directive, the multi-set of final atoms after
SECK reduction modulo:

- α-equivalence (§04.8).
- Within-directive disorder (unless test declares `order_significant: true`).
- The `Spanned` wrapper (transparent).

Identical to `metta-specification/spec/19-bisimilarity.md` §19.1.1.

### 20.1.2 Error multi-set [N]

The multi-set of `(Error …)` atoms produced. Modulo:

- α-equivalence on the original-atom field.
- Multi-set ordering.
- **`text-cosmetic` normalization** of message text — the comparator strips
  `liblevenshtein`-generated "Did you mean?" suffixes.

The 2-form `(error msg)` and the 3- or 4-form `(Error atom [code] msg)` are
treated as **equivalent up to the comparator's normalization** (§C.10).

### 20.1.3 Side-effect stream [N]

Ordered sequence of side-effect events:

- stdout / stderr writes.
- space-mutation events (add-atom, remove-atom).
- state-mutation events (change-state!).
- mork-mutation events (exec, coalg, lookup, rulify).
- file I/O events.
- DAS network events.
- **Rholang RSpace produce/consume/install events (MTT)**.
- **MORK trie iteration events (MTT)**, ordered by insertion sequence.

Sub-profile-dependent ordering:
- ST: total order via branch-serialization (§5.6.1).
- MT-Shared: per-space happens-before partial order (§22.7 OBS-CONC).
- MT-Snapshot: stronger atomicity per §22.4.
- MT-Partitioned: per-partition total order.

### 20.1.4 Termination status [N]

Boolean: did the program reach a final SECK configuration within the
configured timeout?

### 20.1.5 Tier identity (informative) [I, MTT]

Per `--tier=N` flag *(aspirational at v1.0; see §11.6 / §24.6)*: which tier `Λ ∈ {T0, T1, T2, T3}` executed each
compiled chunk. **Not observable** per §20.2; selectable for tier-consistency
testing (M16).

### 20.1.6 MORK trie quotient [N, MTT]

The final atom multi-set returned by `(get-atoms)` over MORK-backed spaces,
projected into the MORK byte-trie observation quotient.

Compared to HE's `AtomTrie` only up to insertion-order quotient (§5.10).
R.3-MORK obligation: `mork_get_atoms_in_order = he_get_atoms_in_order` after
canonicalization.

### 20.1.7 Memo-cache observation [I, MTT]

Memo cache statistics are introspection-observable via `(memo-stats)`. Two
implementations need not agree on cache state but MUST agree on visible
behaviour of programs that read those ops; classified `host-dependent` for
HE comparison (App I MTT-HE-020).

### 20.1.8 GC liveness signal [I, MTT]

Whether atoms are reachable at quiescence. Observable only when programs
trigger introspection or OOM. Classified `host-dependent`.

### 20.1.9 Type-fixpoint convergence event [N, MTT]

The post-eval type-fixpoint pass emits a discrete event observable for tests
that watch type-assertion membership. Classified `mettatron-semantic-extension`
(App I MTT-HE-017).

### 20.1.10 Rholang RSpace continuations [N, MTT]

When the host is `f1r3node`, MeTTaTron exposes JSON API + future
`ISpace<C, P, A, K>` channels yielding produce/consume events and
continuation values. Observable per stream rules (§25).

## 20.2 What is NOT observable [N]

The following are **never observable** in conformance tests:

- Variable internal IDs (`#N` suffixes).
- SECK kontinuation depth values.
- Bindings internal representation.
- GC / allocation / object identity.
- Timing.
- Within-directive result order (unless `order_significant`).
- Tier identity (informative only).
- JIT machine code (Cranelift IR is internal).
- NaN-boxed value layout.
- Work-stealing thread-id.
- P²-runtime-estimator state.
- Scheduler priority-slot identity.

## 20.3 α-equivalence for observations [N]

Observations are compared modulo α-equivalence on results and errors per
§03.12 / §04.8.2. Two atoms are observation-equivalent iff α-equivalent.

## 20.4 Observational equivalence relation `≈_obs` [N]

Two run tuples `O₁` and `O₂` are observationally equivalent iff:

```
result_directives_1 ≡α,multi-set result_directives_2
error_multi_set_1 ≡α,multi-set error_multi_set_2
side_effect_stream_1 = side_effect_stream_2          (ordered eq, scope per §20.1.3)
terminates?_1 = terminates?_2
mork_trie_quotient_1 = mork_trie_quotient_2          (modulo §5.10)
rholang_event_stream_1 = rholang_event_stream_2      (per channel linearization)
```

## 20.5 Three bisimilarity relations [N]

**Post-rebase note (App I §I.10):** after the MeTTaTron-on-PeTTa re-base, `≈_PT` is the **canonical** bisim relation. `≈_HE` becomes the divergence-relative relation (it captures everything that moves from canonical to HE-compat-feature-gated). The order below reflects this canonical-first orientation. Pre-rebase users should consult `spec/I-divergences.md §I.10.1` for the legacy ordering.

### 20.5.1 `≈_PT` — MeTTaTron vs PeTTa **(canonical post-rebase)**

```
∀ P. obs(MeTTaTron, P) ≈_PT obs(PeTTa, P)
   modulo classification (App I MTT-PT-NNN), where every row whose
   pt_mtt_class post-rebase = `same` is required to satisfy this relation.
```

This is the **canonical bisim relation**. The post-rebase `≈_PT` is the **positive** form of the bisim claim: MTT-canonical realizes PeTTa semantics observationally. The supporting theorem is `bisim_PT_kernel_holds` in `mechanization/PeTTaDivergences.v`, which discharges the relation for the cut-free fragment of the kernel + stdlib core.

The substrate difference (SECK + MM2-on-MORK in MTT vs WAM + dynamic-DB in PeTTa) is **not observable** when the program does not directly inspect substrate-internal state. Where it is observable (e.g., `mork_trie_quotient` per §20.1.6, host-scheduler-dependent rows MTT-PT-006 and MTT-PT-010), the divergence is classified `host-dependent` or `host-scheduler-dependent` per §20.12.

Cut handling (`!`) is restricted: the cut-free fragment is canonically bisim; cut-bisim is a follow-up theorem (see plan §C.13).

### 20.5.2 `≈_HE` — MeTTaTron vs MeTTa HE **(divergence-relative post-rebase)**

```
∀ P. obs(MeTTaTron, P) ≈_HE obs(HE, P)
   modulo classification (App I MTT-HE-NNN) per §20.12 taxonomy,
   with the post-rebase reclassification per §I.10.1.
```

A divergence is **classified** rather than a bisim violation if it appears in App I with a non-`same` class. Post-rebase, many former `same`-class rows reclassify to `mettatron-semantic-extension` or `feature-gated` because MTT moved with PeTTa.

The HE-compat profile (`mettatron-he-compat.yaml`) gates `feature-gated` rows back to `same`-class, restoring the pre-rebase ≈_HE relation under the `--feature he-compat` flag.

The forward closure theorem `bisim_HE_modulo_classification` in `mechanization/HEDivergences.v` discharges this relation for programs whose divergences are all `C_same` post-rebase.

### 20.5.3 `≈_tier` — Intra-MeTTaTron tier-internal

```
∀ P, ∀ Λ_i, Λ_j ∈ {T0, T1, T2, T3}.
  obs(MeTTaTron@Λ_i, P) ≈_tier obs(MeTTaTron@Λ_j, P)
```

Tier-divergent partial JIT support (Ext-3/5/6 not yet ported to T2/T3) is
permitted ONLY because T2/T3 transparently demote to **T1** (the bytecode
VM, via `BytecodeVM::resume_from_bailout` at `bytecode/vm/mod.rs:639-647`),
which itself transitively falls back to T0 for opcodes the bytecode VM
does not implement. The current JIT bail catalog (App I MTT-TI-001..003)
is the set of cases where T2/T3 demote, and the demotion is verified to
preserve observation. This is the **R.5 obligation**.

### 20.5.4 Schedule-relative bisimilarity (MT sub-profiles) [N]

For sub-profiles MT-*, bisimilarity is per **schedule equivalence class**:
two implementations are bisimilar iff they produce identical observations
under each scheduler-fixed schedule, modulo the per-channel happens-before
partial order (§22.7).

## 20.6 R.1–R.5 simulation framework [N]

The bisimulation between MeTTaTron and a comparison implementation is
established by exhibiting a simulation relation `R` satisfying:

### 20.6.1 R.1 — Initial configuration agreement

For every program `P`:

- HE axis: `τ_HE(C^MTT_init(P)) = C^HE_init(P)`.
- PeTTa axis: `τ_PT(C^MTT_init(P)) = C^PT_init(P)` (factored through HE for
  programs that round-trip via `lib_he.metta`).
- Tier axis: `C^MTT@T_i_init(P) = π_i(C^MTT@T0_init(P))` for each tier.

### 20.6.2 R.2 — Step matching

For `(C₁, C₂) ∈ R`: each `→` step on either side is matched by a `→*`
multi-step on the other, with paired result configurations in `R` and
observable-event prefixes coinciding (forward + backward).

Explicit cases for MeTTaTron divergences:
- Ext-3 (Empty annihilation): `R_HE` at this step records the `error_multi_set`
  difference and tags it `mettatron-semantic-extension` per App I MTT-HE-003.
- Ext-4 (unary `-`): tagged MTT-HE-004.
- Ext-5 (string lex): tagged MTT-HE-005.
- Ext-6 (Cartesian): tagged MTT-HE-006.
- MORK forms: tagged `mork-form-only`.
- Type fixpoint: tagged MTT-HE-017.

### 20.6.3 R.3 — Observation compatibility

Projection of `R`-paired configurations to `O` agrees up to §20.1 quotients.

**R.3-MORK sub-obligation [N]**: MeTTaTron's MORK byte-trie observation
projects to the same atom multi-set as HE's `AtomTrie`, both ordered by
insertion. Mechanized in `mechanization/MORK.v::mork_get_atoms_eq_he`.

### 20.6.4 R.4 — Termination preservation

Both terminate or both don't. Schedule-relative variant: termination
preservation holds within each schedule equivalence class.

### 20.6.5 R.5 — Tier-transparency obligation **(MTT)**

For every program `P` and tier pair `(Λ_i, Λ_j)`, the run tuple is
bit-identical (modulo §20.1 quotients). Tier-divergent extensions MUST
demote rather than diverge.

```
∀ P, ∀ Λ_i, Λ_j ∈ {T0, T1, T2, T3}.
  obs(P, Λ_i) = obs(P, Λ_j)
```

The current JIT bail catalog (App I MTT-TI-001..003) is the set of cases
where T2/T3 demote to **T1** (BytecodeVM via `BytecodeVM::resume_from_bailout`
at `bytecode/vm/mod.rs:639-647`); T1 may further fall back to T0 for
opcodes that bytecode does not implement. In each demotion case, the
demotion is verified to preserve observation.

## 20.7 Worked example: MeTTaTron-Mini [N]

A sub-language demonstrating simulations on all three axes. See
`mechanization/Examples/MettaTronMini.v`.

### 20.7.1 Sub-language definition

Atoms: Symbol/Variable/Expression + Float/Int grounded + `(empty)` sentinel.
Spaces: single static `Σ`.
Top-level: `!` directives only.
Kernel ops: `eval`, `chain`, `unify`, `cons-atom`, `decons-atom`.
Plus three MeTTaTron-extension ops:
- `(empty-sentinel-arith op a b)` — Ext-3 in miniature.
- `(unary-neg a)` — Ext-4 in miniature.
- `(cartesian-arith op as bs)` — Ext-6 in miniature.
Plus one MORK form: `(exec p a c)`.

### 20.7.2 The MeTTaTron-Mini SECK reference machine

Direct transcription from `src/backend/eval/cesk/state.rs`. Operand stack
used for grounded args. See §06.

### 20.7.3 The HE companion machine `HE_mini`

Identical to metta-spec §19.7 `HE_mini` — interpreter stack with bindings
union-find.

### 20.7.4 The PeTTa companion machine `PT_mini`

Translation-relation form: each MeTTaTron-Mini program compiles to a Prolog
goal queue per `petta-specification/spec/04-translation-semantics.md`.

### 20.7.5 Simulation `R_HE` (MeTTaTron-Mini ↔ HE_mini)

R.1-R.4 case analysis; explicit case for Ext-3 (`Empty` branch annihilation):
both spawn a degenerate empty-result branch with classification
`mettatron-semantic-extension`.

### 20.7.6 Simulation `R_PT` (MeTTaTron-Mini ↔ PT_mini)

Per-rule translation correctness; cites PHE-001..PHE-013 where the comparison
must invoke `lib_he.metta` shim.

### 20.7.7 Simulation `R_tier` (MeTTaTron-Mini intra-tier)

Trivial under demotion-on-failure: each tier is a function refinement of T0;
equivalence reduces to "T0 is a fixed point under the tier-promotion
functor." Mechanized as `tier_observe_eq`.

### 20.7.8 Theorem: BISIM-MTT-MINI

Conjunction of the three simulations. **Qed** in
`mechanization/Examples/MettaTronMini.v`.

### 20.7.9 Generalizing to the full implementation

Each axis adds rows to `R`; bounded by ops + atoms + sources count. The full generalization is sketched at §20.7.10 and instantiated for each per-axis worked example in `mechanization/Examples/`. The framework theorems (Bisimilarity.v) and concrete worked examples (Examples/MettaTronMini.v, Examples/SmallSubLang.v) cover the canonical sub-language; row-by-row coverage of the full implementation proceeds incrementally without changing the framework.

### 20.7.10 Generalization sketch [I]

Adds:
- Full grounded-FFI (§19).
- Full kernel ops (§07).
- MORK byte-trie (lifted to `Σ_MORK` axis on `R`; mechanized in
  `mechanization/MORK.v`).
- Mutable spaces.
- Modules.
- Side effects.
- MT concurrency.
- Rholang RSpace bridge (mechanized in `mechanization/Rholang.v`).

## 20.8 Strong vs weak bisimilarity [I]

**Strong** bisimilarity requires step-by-step equivalence; **weak**
allows multi-step matches. MeTTaTron only requires **weak** for conformance.

**Tier note:** strong bisimilarity is *NEVER* required across tiers
(T2/T3 collapse multi-step T0 reductions into a single native instruction
by design).

## 20.9 Non-determinism caveats [N]

### 20.9.1 `collapse-bind` ordering

Per metta-spec §19.9.1; insertion order pinned.

### 20.9.2 Space iteration order

Per §5.10; MeTTaTron MORK trie agrees on this quotient.

### 20.9.3 Custom grounded matcher results

Per metta-spec §19.9.3.

### 20.9.4 Random number generation

Cross-implementation RNG bisimilarity not required; classified
`host-scheduler-dependent` for PeTTa (App I MTT-PT-006).

### 20.9.5 DistributedSpace observability

Per metta-spec §19.9.5 (Rholang RSpace replicas counted as DistributedSpace
when applicable).

### 20.9.6 MORK trie iteration order **(MTT)**

The byte-trie iterator is required to emit entries in insertion order to
satisfy §5.10. Tier-divergent fast-paths that use trie pre-order are
flagged `mork-form-only`.

### 20.9.7 Rholang RSpace produce/consume ordering **(MTT)**

RSpace's `ISpace<C, P, A, K>` linearizes per channel `C`; MeTTaTron observes
the linearization-order events. Cross-channel events are unordered (matches
metta-spec §21.7 happens-before).

### 20.9.8 Priority-pool task ordering **(MTT)**

The P²-priority scheduler ordering is observable via side-effect stream
order BUT is `host-scheduler-dependent`; bisimilarity tests over priority-
distinct branches MUST mark `order_significant: false`.

### 20.9.9 Multi-rule firing semantics **(formerly: pattern-specificity filter)**

Earlier drafts of this section claimed MeTTaTron applies a specificity
filter where HE fires all matches non-deterministically.
**That claim was incorrect.** Source `rule_management.rs:240-244`
explicitly says: "MeTTa HE has NO specificity filter — all matching
rules fire nondeterministically." Both MeTTaTron and HE behave the same
way; App I MTT-HE-018 has been reclassified to `same`.

This section retained as a deprecation marker. See §07.8 for the current
description.

## 20.10 IEEE 754 edge cases [N]

Inherits metta-spec §19.10 verbatim:

- NaN: any comparison with NaN is False.
- Signed zero: `(== -0.0 0.0)` is True; but `(repr -0.0) ≠ (repr 0.0)`.
- ULP differences in n-ary float ops are `text-cosmetic` (App I MTT-HE-NA1).

NaN-boxing layout is internal-only (§3.7).

## 20.11 Concurrency / scheduler-relative bisimilarity [N]

Cross-references §22 (concurrency chapter). Tokio + work-stealing +
priority pool produce schedule-dependent outputs; bisimilarity per §20.5.4.

Sub-profiles:
- ST → MT-Shared (Arc-RwLock spaces).
- MT-Snapshot (per-query snapshot).
- MT-Partitioned (per-thread spaces with explicit cross-thread channels).

## 20.12 Three-axis classification table [N]

Every divergence MUST be classified as exactly one of:

| Class | Definition | HE | PT | tier |
|-------|------------|----|----|------|
| `same` | Match modulo §20.1 / §20.3 / §20.10 | ✓ | ✓ | ✓ |
| `mettatron-semantic-extension` | MeTTaTron accepts where the other rejects | ✓ | ✓ | — |
| `mettatron-semantic-restriction` | MeTTaTron filters / narrows | ✓ | ✓ | — |
| `tier-divergent` | Internal divergence between tiers, masked by demotion | — | — | ✓ |
| `mork-form-only` | Behaviour only via MORK forms; no HE counterpart, partial PeTTa overlap | ✓ | ✓ | — |
| `rholang-only` | Behaviour visible only when host = f1r3node | ✓ | ✓ | — |
| `feature-gated` | Belongs to undeclared feature gate | ✓ | ✓ | — |
| `host-dependent` | Specified but value depends on environment | ✓ | ✓ | ✓ |
| `host-scheduler-dependent` | Specified but interleaving non-deterministic | ✓ | ✓ | ✓ |
| `text-cosmetic` | Difference in error/output text, not in atom shape | ✓ | ✓ | — |
| `he-compat-library-gap` | Disappears under `lib_he.metta` shim | ✓ | (PeTTa-only role) | — |

## 20.13 Applying bisimilarity to programs [N]

Per metta-spec §19.11 with multi-directive handling and Rholang JSON API
surface. Each directive is observed independently; the program-level
observation is the concatenation of per-directive observations.

## 20.14 Conformance relationship [N]

The `M11-bisimilarity-he` test category folds bisim tests into the
conformance harness. Each test declares `classification:` in its
`expected.yaml`; the comparator (`verification/compare.py`) runs the test
on MeTTaTron + HE adapter (and optionally PeTTa adapter) and verifies
the classification.

Tier-consistency tests in `M16-tier-consistency` re-run each test under
each declared `normative` tier and assert R.5.

## 20.15 Summary [N]

An implementation is a conformant MeTTaTron iff its observations agree with
the reference MeTTaTron under the three axes (`≈_HE`, `≈_PT`, `≈_tier`)
for every program in the applicable conformance profile.

## 20.16 Open questions for spec evolution [I]

Per the plan-file open questions:

1. **Tier-invariance: normative or informative?** Current draft: §20.6.5
   is **normative** (R.5 is a MUST). Open: whether T2/T3 must implement
   Ext-3/5/6 directly, or demotion suffices. Current source treats demotion
   as the designed transparency mechanism.
2. **JIT compile-failure trace observability** — RUST_LOG output is **not
   in the side-effect stream** at v1.0; future versions may include it
   under a feature gate.
3. **Rholang RSpace `consume` blocking** — classified
   `host-scheduler-dependent`.
4. **`git-import!` re-execution** — gated + content-hash pin recommended in
   conformance fixtures.
5. **Memoization observability** — `(memo-stats)` is `host-dependent`; not
   `feature-gated` because the gate just enables `memo-stats` itself.
6. **Pattern-specificity filter** — *resolved.* Reclassified `same` in round-3
   audit; both MeTTaTron and HE fire all matching rules nondeterministically
   (per `rule_management.rs:240-244`). The `--no-specificity` flag is no
   longer needed. App I MTT-HE-018 retained as deprecation marker.

## 20.17 Source references

- Park, "Concurrency and Automata on Infinite Sequences," 1981.
- Milner, "Communication and Concurrency," 1989.
- Plotkin, "A Structural Approach to Operational Semantics," 1981 / 2004 reprint.
- Sangiorgi, "Introduction to Bisimulation and Coinduction," Cambridge 2011.
- Van Horn & Might, "Abstracting Abstract Machines," CACM 2011.
- `metta-specification/spec/19-bisimilarity.md` — canonical R.1–R.4 framework.
- `petta-specification/spec/10-bisimilarity.md` — classification taxonomy origin.
- `MeTTa-Compiler/tests/mettatron_extensions_regression.rs` — Ext-1..Ext-7 pinning.
- `MeTTa-Compiler/docs/metta-extensions/MeTTaTron_specific.md`.
- `mechanization/Bisimilarity.v`, `mechanization/Examples/MettaTronMini.v`.
