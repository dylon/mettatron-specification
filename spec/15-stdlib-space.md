# §15 — Stdlib: Space Operations

This chapter applies the per-op template to space-manipulation operators.

## 15.1 `new-space`

1. **Signature.** `(-> SpaceType)`
2. **Arity.** 0.
3. **Meta-type classification.** Stateful (creates a fresh handle).
4. **Evaluation order.** N/A.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Allocates a fresh `Space` handle in the runner's space registry.
7. **Non-determinism.** None.
8. **Side effects.** Creates an empty space with a fresh handle.
9. **Errors.** None.
10. **Example.** `!(new-space)` → `Space(handle=42)`.
11. **Conformance tests.** `M04-spaces/001-new-space-empty`.
12. **Source reference.** `src/backend/eval/processing/space_alloc.rs`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same` (PeTTa: equivalent dynamic predicate).
16. **MORK encoding.** Optional MORK byte-trie backing per `bind!` (§5.3).
17. **Memoization eligibility.** Impure-excluded.
18. **Effect channel.** space-mutation (handle allocation event).
19. **Concurrency profile.** MT-Shared-safe.

---

## 15.2 `add-atom`

1. **Signature.** `(-> Space Atom Unit)` — returns `Unit/()` (NOT `Bool/True` as earlier drafts claimed).
2. **Arity.** 2.
3. **Meta-type classification.** Stateful.
4. **Evaluation order.** Both args evaluated.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Adds atom to space's storage; returns `Unit`. Source: `eval_loop.rs:11749-11751` (and `:11835-11837` for handle-flavored forms). The space handle's PathMap stores values with multiplicity, so adding an already-present atom bumps multiplicity rather than rejecting.
7. **Non-determinism.** None.
8. **Side effects.** space-mutation. Observers are NOT notified (no observer mechanism exists at v1.0).
9. **Errors.** Free-text `(error "...")` if the space handle is invalid; the `ServiceNotRegistered` code claimed in earlier drafts is not emitted.
10. **Example.** `!(add-atom &self (foo 1))` → `()`. `!(get-atoms &self)` now contains `(foo 1)`.
11. **Conformance tests.** `M04-spaces/010-add-atom-*`.
12. **Source reference.** `src/backend/eval/processing/`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same` (PeTTa: assertz on dynamic predicate).
16. **MORK encoding.** When backed by MORK trie: insert at MTTS path key.
17. **Memoization eligibility.** Invalidates-memo (space mutation bumps the cache epoch).
18. **Effect channel.** space-mutation.
19. **Concurrency profile.** MT-Shared-safe; per-space linearization (§22).

---

## 15.3 `remove-atom`

Symmetric to `add-atom` in shape but returns `Unit` regardless of whether
the atom was present. Source: `eval_loop.rs:11835-11837` (and the disabled
`ProcessRemoveAtomAtom` arm at `:11875` whose comment explicitly notes
"Arena engine returns Unit() regardless of whether removal succeeded").

Earlier drafts claimed `remove-atom` returns `True iff atom was present` —
that is **aspirational**; current source returns `Unit` regardless.

`replace` does NOT exist in source. It is **(future)** per App B.5.4.

Tier: all full. HE-bisim: divergence noted (HE returns Bool); current
classification: `mettatron-semantic-extension` (MeTTaTron returns less
information). PeTTa-bisim: similar divergence.

---

## 15.4 `get-atoms`

1. **Signature.** `(-> Space (List Atom))`
2. **Arity.** 1.
3. **Meta-type classification.** Pure (with respect to space state).
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Returns the atom list in **byte-trie iteration order** — NOT insertion order as earlier drafts claimed. The actual iteration at `SpaceHandle::collapse()` (`models/space_handle.rs:412-483`) walks three storage tiers in this fixed order: (1) ground atoms via `space.btm` PathMap in **lexicographic byte-key order**; (2) wide atoms via `space.wide_btm` PathMap in lex order; (3) variable atoms via `space.variable_atoms` Vec in **insertion order** (within tier 3 only). The global iteration is therefore `[ground:lex] ++ [wide:lex] ++ [vars:insertion]`.
7. **Non-determinism.** None.
8. **Side effects.** None.
9. **Errors.** Free-text `(error "...")` for invalid space handle; `ServiceNotRegistered` code claimed in earlier drafts is not emitted.
10. **Example.** After `(add-atom &self a) (add-atom &self b)`: `!(get-atoms &self)` → `(a b)` if `a < b` lex; `(b a)` otherwise. The "always insertion order" expectation is wrong.
11. **Conformance tests.** `M04-spaces/020-get-atoms-*`. Tests should pin **set equality**, not list order, unless the test specifically targets the byte-trie order.
12. **Source reference.** `models/space_handle.rs:412-483` (`SpaceHandle::collapse`); plus `processing/` for the dispatch.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same` modulo a **set-equality quotient**. The strict insertion-order quotient (§5.10) is aspirational; current implementations on both sides are byte-trie-ordered for ground atoms and may diverge on iteration order, but agree on set equality.
15. **PeTTa-bisim class.** `same` modulo set equality (PeTTa: `findall` on dynamic predicate, also non-insertion-ordered).
16. **MORK encoding.** R.3-MORK obligation: MORK-backed enumeration MUST agree with HE's AtomTrie modulo insertion order. Mechanized in `mechanization/MORK.v`.
17. **Memoization eligibility.** Pure (within an epoch).
18. **Effect channel.** None.
19. **Concurrency profile.** MT-Shared-safe; readers see point-in-time snapshot per linearization.

---

## 15.5 `match`, `match-or`

### 15.5.1 `match`

1. **Signature.** `(-> Space Atom Atom Atom)`
2. **Arity.** 3 (canonical). The source at `step/sexpr.rs:598-637` accepts `items.len() == 4 || 5`; the 5-form `(match Σ pattern template extra)` is **recognized but rejected** with an arity error to preserve compatibility with HE-style legacy callers that may still emit it.
3. **Meta-type classification.** Non-deterministic.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Grounded with kernel-form support; uses §04 matching judgment.
6. **Semantics rule(s).** For each atom `a` in `Σ` such that `pattern ≈ a ⊣ θ`, instantiate `template` with `θ`. Yield each instantiation as a separate result.
7. **Non-determinism.** Multi-set of all matching instantiations.
8. **Side effects.** None (read-only on space).
9. **Errors.** `(Error … BadArgType)` if `Space` arg is wrong type; `(Error … IncorrectNumberOfArguments)` if the 5-form legacy signature is used.
10. **Example.** With `(foo 1)` and `(foo 2)` in `&self`: `!(match &self (foo $x) $x)` → `1`, `2` (multi-set).
11. **Conformance tests.** `M04-spaces/100-match-*`.
12. **Source reference.** `src/backend/eval/space_match.rs`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same`.
16. **MORK encoding.** Critical: MORK byte-trie pattern matching is observation-equivalent to the abstract match relation per R.3-MORK.
17. **Memoization eligibility.** Subgoal-cache eligible (SG1) when `&self` epoch is unchanged.
18. **Effect channel.** None.
19. **Concurrency profile.** MT-Shared-safe; MT-Snapshot for atomicity in conjunctive queries.

### 15.5.2 `match-or` **(MTT)**

`(match-or Σ pattern default template)` — fixed arity 4. If `pattern`
matches in `Σ`, yields `template[θ]` for each match; otherwise evaluates
`default`. Source: `step/sexpr.rs:643,650-655`; `builtin_signatures.rs:325`
(`min_arity: 4, max_arity: 4`). **Argument order is `(space pattern default
template)`** — the `default` precedes the `template` per the source-of-truth.

Earlier drafts described a variadic `n-pattern` disjunction
`(match-or Σ p₁ t₁ p₂ t₂ … pₙ tₙ default)` and the swapped order
`(match-or Σ pattern template default)`. **Both alternatives are
unimplemented**; only the fixed 4-arg form with `default` before
`template` is accepted at v1.0.

Tier: all full. HE-bisim: `mettatron-semantic-extension` (HE has no `match-or`).
PeTTa-bisim: `same` (PeTTa-compat shim, single-pattern form).

---

## 15.6 Bulk operations: `add-reduct`, `add-reducts`, `add-atoms`

`add-reduct` adds the reduced form of an expression. `add-reducts` and
`add-atoms` are bulk variants.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 15.7 State ops as space-related

`new-state`, `get-state`, `change-state!` are conceptually space-allocated
mutable cells. Detailed templates in §18.7.

---

## 15.8 Cross-references

- §05 Spaces (abstract signature).
- §22 Concurrency (per-space linearization, MT-Snapshot).
- §23 MORK forms (operate over MORK-backed spaces).
- §25 Rholang integration (RSpace `ISpace<C, P, A, K>` mapping).

## 15.9 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/space_match.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/processing/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/wide_mork/`
