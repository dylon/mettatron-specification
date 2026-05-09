# §23 — MORK Forms ★ (MTT-only)

This chapter is **MeTTaTron-specific**; neither MeTTa HE nor PeTTa has a
direct counterpart. The MORK forms (`exec`, `coalg`, `lookup`, `rulify`)
implement non-deterministic rule execution over a MORK byte-trie space and
are gated on the `mork` feature.

Source: `src/backend/eval/mork_forms.rs`,
`/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/MORK_SPECIAL_FORMS.md`.

## 23.1 Conjunction syntax [N]

MORK forms use a **conjunction connective** `,`:

```
(, g₁ g₂ … gₙ)        ; conjunction of n goals
```

A conjunction has runtime representation `MettaValueInner::Conjunction(children)`
and meta-type `Conjunction` (App B.10).

The conjunction connective `,` is **distinct** from PeTTa's Prolog comma
(also conjunction) but observation-equivalent within MORK forms.

## 23.2 MTTS / MTTL byte encoding [N]

MeTTaTron uses two byte-level serialization formats for cross-process
data exchange (Rholang bridge, etc.). The magic constants are at
`src/pathmap_par_integration.rs:33-34`:

```rust
const METTA_SPACE_MAGIC: &[u8] = b"MTTS"; // MeTTa Space
const METTA_LARGE_EXPRS_MAGIC: &[u8] = b"MTTL"; // MeTTa Large Expressions (arity >= 64)
```

- **MTTS** (`b"MTTS"`, "**M**e**T**ta **S**pace") — encodes an entire
  space's atom contents in a paired symbol-table + paths byte stream.
- **MTTL** (`b"MTTL"`, "**M**e**T**ta **L**arge expressions") —
  encoding for arity ≥ 64 expressions, which fall outside MORK's normal
  byte-trie packing.

Round-trip property:

```
∀ v ∈ MettaValue. deserialize(serialize(v, MTTS)) ≡α v
∀ v ∈ MettaValue. deserialize(serialize(v, MTTL)) ≡α v
```

Earlier drafts gave fabricated expansions ("MeTTaTron Serial Standard",
"MeTTaTron Serial Lex"). The actual format names per source are "MeTTa
Space" and "MeTTa Large Expressions". The byte encoding is
**informative** for this spec; only the `MettaValue ↔ byte` function
must be inverse-equivalent. See also §25.5.

## 23.3 `exec`

1. **Signature.** `(-> Long Conjunction Atom Atom)` — `(exec priority antecedent consequent)`.
2. **Arity.** 3.
3. **Meta-type classification.** Stateful (fires rules; mutates space).
4. **Evaluation order.** `priority` and `antecedent` evaluated; `consequent` deferred.
5. **Kernel elaboration.** Direct kernel form with MORK-form continuations.

> **Implementation status note [I].** As of `mettatron-spec-1.0.0-draft`,
> the priority argument is **captured but unused** in source
> (`mork_forms.rs:167`: `let _priority = &args[0]; // Priority for future use`).
> Multiple eligible rules fire in **insertion order of binding-set discovery**,
> not by priority. The "lower priority fires first" semantics in this section
> is the **target** behavior; conforming MeTTaTron implementations MUST
> eventually implement priority ordering. Conformance tests for priority
> ordering (`M14-mork-forms/002-exec-priority`) are currently XFAIL.
6. **Semantics rule(s).**
   ```
                                     antecedent matches some atom set in MORK space with bindings θ
                                     consequent[θ] = c'
                                     priority is Long(p)
                                     ───────────────────────────────────── (MORK-EXEC-FIRE)
                                     ⟨S, E, [(exec p antecedent consequent) | C], K, Σ_MORK⟩
                                       → ⟨Unit :: S, E, C, K, add-atom(Σ_MORK, c')⟩

                                     antecedent matches no atoms
                                     ───────────────────────────────────── (MORK-EXEC-NOMATCH)
                                     ⟨S, E, [(exec p antecedent consequent) | C], K, Σ⟩
                                       → ⟨Unit :: S, E, C, K, Σ⟩
   ```
7. **Non-determinism.** For each matching binding `θ`, the rule fires once. Multiple firings produce a multi-set of consequent insertions.
8. **Side effects.** `mork-mutation` (and `space-mutation` if back-projected to non-MORK space).
9. **Errors.** `(Error <call> (FeatureNotEnabled mork))` *[I, future, never emitted at v1.0 — `mork` is always-on per §00.3.3; the `FeatureNotEnabled` code is reserved for future use, see App C.7k]*.
10. **Example.** Given `(parent alice bob)` in `&mork`: `!(exec 0 (, (parent $p $c)) (child $c $p))` adds `(child bob alice)`.
11. **Conformance tests.** `M14-mork-forms/001-exec-trivial`, `…-002-exec-priority`, `…-003-exec-multi-match`.
12. **Source reference.** `src/backend/eval/mork_forms.rs:exec_handler`.
13. **Tier behavior.** T0: full / T1: full / T2 + T3: bail-to-T0 (MORK forms not yet ported to JIT runtime).
14. **HE-bisim class.** `mork-form-only`. App I MTT-HE-010.
15. **PeTTa-bisim class.** `mork-form-only` (partial overlap with PeTTa Prolog rules; observation-equivalent under specific antecedents). App I MTT-PT-007.
16. **MORK encoding.** Antecedent compiled to a byte-trie traversal pattern; consequent serialized to MTTS format.
17. **Memoization eligibility.** Impure-excluded (mutates `Σ_MORK`).
18. **Effect channel.** `mork-mutation`, `space-mutation`.
19. **Concurrency profile.** MT-Shared-safe; per-space linearization.

### Priority semantics

The priority argument is a Long; **target semantics:** lower values fire
first when multiple rules are eligible; priority-equal rules fire in
insertion order. **Current source behavior:** priority is ignored
(captured as `_priority`, see implementation status note above); all
rules fire in insertion order regardless of priority value.

## 23.4 `coalg`

1. **Signature.** `(-> Atom (List Atom) (List Atom))` — `(coalg pat templates)`.
2. **Arity.** 2.
3. **Meta-type classification.** Non-deterministic.
4. **Evaluation order.** `pat` evaluated; `templates` is a list of templates.
5. **Kernel elaboration.** Coalgebra unfold over `pat`'s match in `Σ_MORK`.

> **Implementation status note [I].** As of `mettatron-spec-1.0.0-draft`,
> `coalg` is a **placeholder implementation** in source
> (`mork_forms.rs:495` comment: `// Placeholder implementation`). Lines
> 496-500 reconstruct `(coalg pat (, t₁ … tₘ))` and return it as a single
> result without performing matching or instantiation. The MORK-COALG-MATCH
> rule below describes the **target** semantics. Conforming MeTTaTron
> implementations MUST eventually implement matching + instantiation;
> conformance tests for `coalg` are currently XFAIL.
6. **Semantics rule(s).**
   ```
                                     pat matches atoms a₁, a₂, … in Σ_MORK with bindings θ₁, θ₂, …
                                     templates = (t₁ t₂ … tₘ)
                                     instantiations = { tⱼ[θᵢ] for each (θᵢ, tⱼ) }
                                     ───────────────────────────────────── (MORK-COALG-MATCH)
                                     ⟨S, E, [(coalg pat templates) | C], K, Σ_MORK⟩
                                       → ⟨instantiations :: S, E, C, K, Σ_MORK⟩
   ```
7. **Non-determinism.** Multi-set of all (binding × template) instantiations.
8. **Side effects.** None.
9. **Errors.** `(Error <call> (FeatureNotEnabled mork))` *[I, future, never emitted at v1.0 — `mork` is always-on per §00.3.3; the `FeatureNotEnabled` code is reserved for future use, see App C.7k]*.
10. **Example.** With `(node a)` and `(node b)` in `&mork`: `!(coalg (node $x) ((unfold $x) (visit $x)))` → `(unfold a)`, `(visit a)`, `(unfold b)`, `(visit b)`.
11. **Conformance tests.** `M14-mork-forms/010-coalg-*`.
12. **Source reference.** `src/backend/eval/mork_forms.rs:coalg_handler`.
13. **Tier behavior.** T0/T1: full; T2/T3: bail-to-T0.
14. **HE-bisim class.** `mork-form-only`. App I MTT-HE-011.
15. **PeTTa-bisim class.** `mork-form-only`.
16. **MORK encoding.** Pattern compiled to trie traversal; templates remain in tree form.
17. **Memoization eligibility.** Pure (within an epoch).
18. **Effect channel.** None (read-only).
19. **Concurrency profile.** MT-Shared-safe.

## 23.5 `lookup`

1. **Signature.** `(-> Atom Atom Atom Atom)` — `(lookup cond yes no)`.
2. **Arity.** 3.
3. **Meta-type classification.** Stateful (fact-presence dispatch).
4. **Evaluation order.** `cond` evaluated; `yes` and `no` lazy.
5. **Kernel elaboration.** Direct kernel form. Both `yes` and `no` are
   required to be conjunctions (validated at `mork_forms.rs:532-546`).

> **Implementation status note [I].** As of `mettatron-spec-1.0.0-draft`,
> the `cond` test is **syntactic on the head atom**, not a semantic
> Σ_MORK presence test (`mork_forms.rs:549-553`:
> `pattern.as_atom().map(|n| !n.starts_with('$')).unwrap_or(true)`). A
> `cond` whose head is a non-variable symbol always picks `yes`; a `cond`
> whose head starts with `$` always picks `no`. The MORK-LOOKUP-YES /
> MORK-LOOKUP-NO rules below describe the **target** semantics
> (semantic presence in Σ_MORK). Conforming MeTTaTron implementations
> MUST eventually implement the semantic test; conformance tests for
> `lookup` semantic presence are currently XFAIL.

6. **Semantics rule(s) (target).**
   ```
                                     cond matches at least one atom in Σ_MORK
                                     ───────────────────────────────────── (MORK-LOOKUP-YES)
                                     ⟨S, E, [(lookup cond yes no) | C], K, Σ_MORK⟩
                                       → ⟨S, E, [yes | C], K, Σ_MORK⟩

                                     cond matches no atom
                                     ───────────────────────────────────── (MORK-LOOKUP-NO)
                                     ⟨S, E, [(lookup cond yes no) | C], K, Σ_MORK⟩
                                       → ⟨S, E, [no | C], K, Σ_MORK⟩
   ```
7. **Non-determinism.** None at the lookup step; chosen branch may be nondeterministic.
8. **Side effects.** Per chosen branch.
9. **Errors.** `(Error <call> (FeatureNotEnabled mork))` *[I, future, never emitted at v1.0 — `mork` is always-on per §00.3.3; the `FeatureNotEnabled` code is reserved for future use, see App C.7k]*.
10. **Example.** `!(lookup (foo $x) (found) (not-found))` — branches based on whether `(foo _)` exists in `&mork`.
11. **Conformance tests.** `M14-mork-forms/020-lookup-*`.
12. **Source reference.** `src/backend/eval/mork_forms.rs:lookup_handler`.
13. **Tier behavior.** T0/T1: full; T2/T3: bail-to-T0.
14. **HE-bisim class.** `mork-form-only`. App I MTT-HE-012.
15. **PeTTa-bisim class.** `mork-form-only`.
16. **MORK encoding.** Compiled to a trie membership test.
17. **Memoization eligibility.** Pure (within an epoch).
18. **Effect channel.** None at lookup; per branch.
19. **Concurrency profile.** MT-Shared-safe.

## 23.6 `rulify`

1. **Signature.** `(-> Atom Atom Conjunction Atom Atom Atom)` —
   `(rulify name pattern_conj templates_conj rule_antecedent rule_consequent)`.
2. **Arity.** **5** (verified at `mork_forms.rs:681`: `if args.len() < 5`).
3. **Meta-type classification.** Stateful (constructs a meta-rule value;
   does **not** mutate any space at v1.0).
4. **Evaluation order.** All five args evaluated.
5. **Kernel elaboration.** Direct kernel form.

> **Implementation status note [I].** As of `mettatron-spec-1.0.0-draft`,
> `rulify` does **not** mutate Σ_MORK. The source at `mork_forms.rs:720-727`
> constructs and returns a value of shape `(meta-rule name pattern (, templates) antecedent consequent)`
> as a single result. The MORK-RULIFY rule below describes the **target**
> semantics (rule registration). Conforming MeTTaTron implementations
> MUST eventually mutate Σ_MORK; until then, the returned `(meta-rule …)`
> value is observable and `rulify` is effectively pure at the runtime layer.

6. **Semantics rule(s) (current source behavior).**
   ```
                                     ───────────────────────────────────── (MORK-RULIFY-CURRENT)
                                     ⟨S, E, [(rulify name pat templ ant cons) | C], K, Σ_MORK⟩
                                       → ⟨(meta-rule name pat (, templ) ant cons) :: S, E, C, K, Σ_MORK⟩
   ```

   **Target semantics (future):**
   ```
                                     ───────────────────────────────────── (MORK-RULIFY-TARGET)
                                     ⟨S, E, [(rulify name pat templ ant cons) | C], K, Σ_MORK⟩
                                       → ⟨Unit :: S, E, C, K, add-rule(Σ_MORK, name, pat, templ, ant, cons)⟩
   ```

7. **Non-determinism.** None.
8. **Side effects.** None at v1.0; `mork-mutation` after target semantics implemented.
9. **Errors.** `(Error <call> (FeatureNotEnabled mork))` *[I, future, never emitted at v1.0 — `mork` is always-on per §00.3.3]*; `(Error <call> IncorrectNumberOfArguments)` if fewer than 5 args.
10. **Example.** `!(rulify greet-rule (greet $x) (, (greet-template $x)) (knows $x) (greet $x))` returns the meta-rule value; future implementations would also register the rule for runtime use.
11. **Conformance tests.** `M14-mork-forms/030-rulify-*`. Currently XFAIL on the rule-registration assertion.
12. **Source reference.** `src/backend/eval/mork_forms.rs:670-730` (full handler); arity check at `:681`; meta-rule construction at `:720-727`.
13. **Tier behavior.** T0/T1: full; T2/T3: bail-to-T0.
14. **HE-bisim class.** `mork-form-only`. App I MTT-HE-013.
15. **PeTTa-bisim class.** `mork-form-only`.
16. **MORK encoding.** Rule encoded as a key-value pair in the trie.
17. **Memoization eligibility.** Impure-excluded.
18. **Effect channel.** `mork-mutation`.
19. **Concurrency profile.** MT-Shared-safe.

## 23.7 Helper ops

`freeze-tuple`, `ground-with-bindings`, `sort-tuple`, `best-candidate` are
helper operators commonly used inside MORK form bodies.

### 23.7.1 `freeze-tuple`

`(freeze-tuple t)` converts an `Expression` to a `Conjunction` (i.e.,
"freezes" the tuple's constituents into a logical conjunction).

### 23.7.2 `ground-with-bindings`

`(ground-with-bindings θ a)` — applies a bindings value to atom `a`,
producing a fully-grounded form.

### 23.7.3 `sort-tuple`

`(sort-tuple t comparator)` — sorts the tuple's elements using a
comparator op.

### 23.7.4 `best-candidate`

`(best-candidate scoring candidates)` — selects the highest-scoring
candidate from a list using a scoring function.

All four: tier T0/T1 full; T2/T3 bail; HE-bisim `mork-form-only` /
`mettatron-semantic-extension`; PeTTa-bisim varies.

## 23.8 R.3-MORK obligation [N]

The byte-trie observation projection MUST satisfy:

```
∀ Σ_MORK reachable.
  get-atoms-in-insertion-order(Σ_MORK) =
  he-AtomTrie-equivalent-snapshot(Σ_MORK)
```

Mechanized in `mechanization/MORK.v::mork_get_atoms_eq_he`.

## 23.8a MM2 query language — post-rebase substrate role [N]

After the MeTTaTron-on-PeTTa re-base (App I §I.10), MORK's MM2 query language is the substrate over which MTT's pattern matching, space queries, and dynamic-DB operations execute. MM2 replaces the role that SLD-on-WAM plays in PeTTa.

The full PeTTa-primitive → MM2-on-MORK mapping is specified in `spec/05-spaces.md §5.9a.2`. MORK forms `exec`/`coalg`/`lookup`/`rulify` (this chapter) are translator-rule extensions per `petta-specification/spec/04.3`: they register as custom Prolog goals in PeTTa terms, but execute as MM2 queries on MORK in MTT terms.

### 23.8a.1 Post-rebase reclassification of MORK forms

Per App I §I.10.1, the MORK-form rows MTT-HE-010..013 retain the `mork-form-only` classification post-rebase. They are MTT-original semantic extensions that use MM2 as their query substrate.

After re-base, MORK forms gain a secondary role: they are the canonical mechanism by which MTT realizes PeTTa's translator-rule extensions. A user-defined Prolog clause translated via PeTTa `spec/04.3` lowers to a MORK form invocation in MTT.

### 23.8a.2 MM2 expressivity coverage [N]

The §5.9a.1 expressivity contract applies: every PeTTa translation-rule output goal MUST lower to a valid MM2 query, OR the primitive is marked `feature-gated` in App J. Coverage is verified by `verification/three_way_align.py` (Phase A4) which cross-walks PT P-suite fixtures to MTT M-suite via MAPPING.yaml and asserts MM2 representability.

### 23.8a.3 Cut semantics — separate proof scope

The Prolog `!` cut commits choice points across `superpose`/`case`/type-dispatch disjunctions per `petta-specification/spec/15.3`. MTT's `K-Cut-Barrier` kontinuation mirrors WAM choice-point scope. The cut-free fragment is the canonical bisim domain at v1.0; the cut-bisim theorem is a separate proof scope under `mechanization/PeTTaDivergences.v` and plan §C.13. The two scopes share `K-Cut-Barrier` as the bridge.

## 23.9 Cross-references

- §05 Spaces (MORK byte-trie integration).
- §13.11 Helper ops shared with stdlib.
- §15.4-§15.5 `get-atoms`, `match` over MORK-backed spaces.
- §20.1.6 MORK trie quotient observation.
- §20.6.3 R.3-MORK obligation.
- §24 Tiered execution (MORK forms bail to T0).
- App I MTT-HE-010..013 (MORK forms not in HE).

## 23.10 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/mork_forms.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/wide_mork/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/mork_convert.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/MORK_SPECIAL_FORMS.md`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/mork/`
