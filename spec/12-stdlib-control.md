# §12 — Stdlib: Control Flow

This chapter applies the per-op template (§0.11) to every control-flow
operator in MeTTaTron's stdlib. Each operator carries the full 19-field
template specifying behaviour over all input classes.

## 12.1 `if`

1. **Signature.** `(-> Bool Atom Atom Atom)`
2. **Arity.** 3
3. **Meta-type classification.** Pure (modulo branch evaluation side effects).
4. **Evaluation order.** Mixed — condition evaluated; selected branch evaluated; un-selected branch is **not** evaluated.
5. **Kernel elaboration.** Direct trampoline step (NOT a syntactic desugar to `case`). The handler at `src/backend/eval/step/sexpr.rs:246-264` produces an `EvalIfCondition { condition, then_branch, else_branch }` work-item; the trampoline continuation at `eval_loop.rs:8695-` dispatches on the evaluated condition.
6. **Semantics rule(s).**
   ```
                                     ⟨S, E, [(if cond then else) | C], K, Σ⟩
                                       → ⟨S, E, [cond | C], ⟦if-cont(then, else, E)⟧ :: K, Σ⟩  (E-IF-START)

                                     K = ⟦if-cont(then, else, E')⟧ :: K'
                                     ⟨True :: S, E, C, K, Σ⟩ → ⟨S, E', [then | C], K', Σ⟩  (E-IF-TRUE)

                                     K = ⟦if-cont(then, else, E')⟧ :: K'
                                     ⟨False :: S, E, C, K, Σ⟩ → ⟨S, E', [else | C], K', Σ⟩  (E-IF-FALSE)

                                     cond reduces to value v ∉ {True, False}
                                     ───────────────────────────────────── (E-IF-NORED-MTT)
                                     ⟨S, E, [(if cond then else) | C], K, Σ⟩
                                       ⇒* ⟨(if cond then else) :: S, E, C, K, Σ⟩
                                     (residual: the unreduced expression is returned as the result)
   ```
7. **Non-determinism.** None (deterministic on the condition).
8. **Side effects.** Only those of the chosen branch.
9. **Errors.** None at the if-step itself. **Important:** when `cond` reduces to a non-Bool value, MeTTaTron returns the **unreduced expression** `(if cond then else)` as a residual normal form — it does NOT raise `(Error <call> (BadArgType 0 Bool <actual>))`. Source: `eval_loop.rs:8828-8855` (the comment at `:8829` documents this; an earlier 2026-04-26 attempt to add `NotReducible` was reverted because it caused runaway memory in PLN). Earlier drafts of this spec specified BadArgType emission — that was aspirational and is no longer normative.
10. **Example.** `!(if (> 3 2) "big" "small")` → `"big"`.
11. **Conformance tests.** `M09a-stdlib-control/001-if-true`, `…-002-if-false`, `…-003-if-non-bool`, `…-004-if-nondet-cond`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs` (control branch dispatch).
13. **Tier behavior.** T0: full / T1: full / T2: full / T3: full.
14. **HE-bisim class.** `same`. (No Ext divergence; bisimilar with HE.)
15. **PeTTa-bisim class.** `same`.
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure; honors-memo.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only or MT-Shared-safe (depending on branch contents).

---

## 12.2 `if-equal`

1. **Signature.** `(-> Atom Atom Atom Atom Atom)`
2. **Arity.** 4
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Applicative on the two compared atoms; mixed on branches.
5. **Kernel elaboration.** `(if-equal a b then else)` ⟶ `(case (== a b) ((True then) (False else)))`.
6. **Semantics rule(s).** Per §11.4 `==` plus E-IF-* rules.
7. **Non-determinism.** None.
8. **Side effects.** Only chosen branch.
9. **Errors.** None (`==` is total).
10. **Example.** `!(if-equal 1 1 "yes" "no")` → `"yes"`.
11. **Conformance tests.** `M09a-stdlib-control/010-if-equal-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:if_equal_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same`.
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

---

## 12.3 `if-reducible`

1. **Signature.** `(-> Atom Atom Atom Atom)`
2. **Arity.** 3
3. **Meta-type classification.** Pure.
4. **Evaluation order.** The first arg is checked for reducibility (a single-step probe); branches are evaluated lazily.
5. **Kernel elaboration.** `(if-reducible expr then else)` — checks if `expr` matches any rule head; branches accordingly.
6. **Semantics rule(s).** `E-IF-REDUCIBLE-YES`, `E-IF-REDUCIBLE-NO`.
7. **Non-determinism.** None at the if-reducible step.
8. **Side effects.** None at probe; chosen branch's effects only.
9. **Errors.** None.
10. **Example.** `!(if-reducible (foo 1) (bar) (baz))` — branches based on whether `(foo 1)` has a matching `=`-rule.
11. **Conformance tests.** `M09a-stdlib-control/020-if-reducible-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:if_reducible_handler`.
13. **Tier behavior.** T0: full / T1: full / T2: full / T3: full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `mettatron-semantic-extension` (PeTTa lacks this op).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

---

## 12.4 `case`

> **Post-rebase note** [N]: per PHE-007 (App I §I.10), the canonical
> `case` supports `(Empty default)` special handling — when the
> scrutinee evaluates to no result (post-rebase Prolog branch failure),
> the `Empty` default branch fires. The pre-rebase HE-aligned
> semantics is retained under `--feature he-compat`.
> Cross-ref `petta-specification/spec/04-translation-semantics.md`.

1. **Signature.** `(-> Atom (List (List Atom Atom)) Atom)`
2. **Arity.** 2
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Scrutinee evaluated; branches are pattern-template pairs, lazily evaluated on match.
5. **Kernel elaboration.** Direct kernel form with case-cont continuation (§06.3).
6. **Semantics rule(s).**
   ```
                                     scrutinee →* v
                                     branches = ⟨(p₁, t₁), …, (pₙ, tₙ)⟩
                                     v ≈ pᵢ ⊣ θᵢ for some i (smallest i wins)
                                     ───────────────────────────────────── (E-CASE-MATCH)
                                     ⟨S, E, [(case scrut branches) | C], K, Σ⟩
                                       → ⟨S, E ⊕ θᵢ, [tᵢ | C], K, Σ⟩

                                     v matches no pᵢ
                                     ───────────────────────────────────── (E-CASE-NOMATCH)
                                     ⟨S, E, [(case scrut branches) | C], K, Σ⟩
                                       → ⟨Empty :: S, E, C, K, Σ⟩
   ```
7. **Non-determinism.** First-match semantics; if multiple branches match the same `v`, only the first fires.
8. **Side effects.** Chosen branch's effects only.
9. **Errors.** None on no-match (yields Empty).
10. **Example.** `!(case 2 ((1 "one") (2 "two") ($x "other")))` → `"two"`.
11. **Conformance tests.** `M09a-stdlib-control/030-case-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:case_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same` (after PeTTa-compat shim — see App I MTT-PT-007 for `(Empty default)` handling).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

---

## 12.5 `switch`, `switch-minimal`, `switch-internal`

These are HE-compatible variants of `case` for the stdlib. Refer to
`metta-specification/spec/11-stdlib-core.md` for the canonical semantics; in
MeTTaTron they desugar to `case` per `src/backend/eval/step/sexpr.rs`.

Tier behavior: all tiers full.
HE-bisim class: `same`.
PeTTa-bisim class: `same`.

---

## 12.6 `let` and `let*`

### 12.6.1 `let`

1. **Signature.** `(-> Variable Atom Atom Atom)`
2. **Arity.** 3
3. **Meta-type classification.** Pure.
4. **Evaluation order.** `(let $x expr body)` evaluates `expr`, binds to `$x`, then evaluates `body`.
5. **Kernel elaboration.** `(let $x expr body) ⟶ (chain expr $x body)`.
6. **Semantics rule(s).** Per §06.5.2 SECK-CHAIN-*.
7. **Non-determinism.** Inherited from `expr`'s non-determinism (Cartesian over results).
8. **Side effects.** Inherited from sub-evaluations.
9. **Errors.** Inherited.
10. **Example.** `!(let $x 5 (+ $x 1))` → `6`.
11. **Conformance tests.** `M09a-stdlib-control/050-let-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:let_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same` (PeTTa `let` is conjugation+goals; observation-equivalent).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure (depends on body).
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only (depends on body).

### 12.6.2 `let*`

1. **Signature.** Variadic; `(let* ((x₁ e₁) … (xₙ eₙ)) body)`.
2. **Arity.** 2 (a list of bindings + body).
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Sequential bindings.
5. **Kernel elaboration.** `(let* ((x₁ e₁) … (xₙ eₙ)) body) ⟶ (let $x₁ e₁ (let* ((x₂ e₂) … (xₙ eₙ)) body))`; base `(let* () body) ⟶ body`.
6. **Semantics rule(s).** Inductive desugar.
7-19. (Inherited from `let`.)

---

## 12.7 `chain`

1. **Signature.** `(-> Atom Variable Atom Atom)`
2. **Arity.** 3
3. **Meta-type classification.** Pure (modulo arg side effects).
4. **Evaluation order.** Strict; `expr` evaluates first, then `body`.
5. **Kernel elaboration.** Direct kernel form (§06.5.2).
6. **Semantics rule(s).** SECK-CHAIN-START, SECK-CHAIN-RESUME (§06.5.2).
7. **Non-determinism.** Cartesian over `expr` results.
8. **Side effects.** Per `expr` and `body`.
9. **Errors.** Inherited.
10. **Example.** `!(chain (+ 1 2) $v (* $v 10))` → `30`.
11. **Conformance tests.** `M09a-stdlib-control/060-chain-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:chain_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `mettatron-semantic-extension` (PeTTa `chain` is unification + body goals; observably-similar but classification per App I MTT-PT-006).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure (depends on body).
18. **Effect channel.** Per `expr` and `body`.
19. **Concurrency profile.** ST-only.

---

## 12.8 `function` / `return`

These are kernel forms covered by §06.5.5; the stdlib wrapper is identity.

---

## 12.9 `quote` / `unquote`

1. **Signature.** `quote: (-> Atom Atom)`; `unquote: (-> Atom Atom)`.
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** `quote` does **not** evaluate its argument; `unquote` is the inverse (only valid inside a quoting context).
5. **Kernel elaboration.** `quote` produces `MettaValueInner::Quoted(arg)`; `unquote` strips the wrapper.
6. **Semantics rule(s).** `E-QUOTE`, `E-UNQUOTE`.
7. **Non-determinism.** None.
8. **Side effects.** None.
9. **Errors.** `unquote` outside a quoting context yields `(Error (unquote a) IncorrectArgument)`.
10. **Example.** `!(quote (+ 1 2))` → `(quote (+ 1 2))` (un-evaluated).
11. **Conformance tests.** `M09a-stdlib-control/070-quote-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:quote_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same`.
16. **MORK encoding.** Quoted values pass through MORK serialization unchanged.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

---

## 12.10 `if-error`, `return-on-error`, `catch`

These are error-handling forms; full templates per §07.5 / App C.

### 12.10.1 `catch`

1. **Signature.** `(-> Atom Atom Atom)` — `(catch expr default)`. **Arity 2**, NOT the 3-arg `(catch body err-pat handler)` claimed in earlier drafts. Source: `step/sexpr.rs:344-361` (handler) + `eval_loop.rs:9953-9981` (continuation).
2. **Arity.** 2.
3. **Meta-type classification.** Stateful (intercepts errors).
4. **Evaluation order.** `expr` evaluated; `default` lazy and only evaluated if any result `is_error()`.
5. **Kernel elaboration.** Direct kernel form with catch-cont continuation.
6. **Semantics rule(s).**
   ```
                                     expr →* v_results
                                     ANY v ∈ v_results satisfies v.is_error()
                                     ───────────────────────────────────── (E-CATCH-REPLACE)
                                     ⟨S, E, [(catch expr default) | C], K, Σ⟩
                                       → ⟨S, E, [default | C], K, Σ⟩
                                     (replace ALL of expr's results with default's results)

                                     expr →* v_results
                                     NO v ∈ v_results is an error
                                     ───────────────────────────────────── (E-CATCH-PASS)
                                     ⟨S, E, [(catch expr default) | C], K, Σ⟩
                                       → ⟨v_results ⊕ S, E, C, K, Σ⟩
                                     (pass through unchanged)
   ```

   **Important:** `catch` is **all-or-nothing** — if any single `expr`
   result is an error, *all* results are replaced by `default`'s results.
   There is no per-result error-vs-success bisection, no pattern matching
   against the error, and no bindings flowing into a handler. Earlier
   draft pattern-matching semantics is aspirational.
7. **Non-determinism.** Either `expr`'s results (no error) or `default`'s results (any error) — never mixed.
8. **Side effects.** Per `expr` and `default`.
9. **Errors.** None (catch swallows them). `expr`'s errors are replaced by `default`'s evaluation.
10. **Example.** `!(catch (/ 1 0) "fallback")` → `"fallback"`.
11. **Conformance tests.** `M09a-stdlib-control/080-catch-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:344-361`; trampoline continuation at `eval_loop.rs:9953-9981`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `mettatron-semantic-extension` (PeTTa uses Prolog `catch` semantics; observable error-shape divergence per App I MTT-PT-005).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Impure-excluded (semantics depend on error path).
18. **Effect channel.** stderr (when error originally would have been emitted).
19. **Concurrency profile.** ST-only.

### 12.10.2 `is-error`

1. **Signature.** `(-> Atom Bool)`.
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4-12. (See §07; structural test for `MettaValueInner::Error(...)`.)
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same`.

---

## 12.11 `eval`, `reduce`, `progn`

### 12.11.1 `eval`

Kernel form; see §06.5.1.

### 12.11.2 `reduce` **(MTT, PeTTa-compat shim)**

1. **Signature.** `(-> Atom Atom)`.
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** `(reduce expr) ⟶ (eval expr)`.
6. **Semantics rule(s).** Inherited from `eval` (§06.5.1).
7-12. (Inherited from `eval`.)
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `he-compat-library-gap` (after shim, observation-equivalent to `eval`); App I MTT-HE-014.
15. **PeTTa-bisim class.** `same` (PeTTa-compat shim is the purpose).
16. **MORK encoding.** N/A.

### 12.11.3 `progn` **(MTT, PeTTa-compat shim)**

1. **Signature.** Variadic; `(progn a₁ a₂ … aₙ)`.
2. **Arity.** ≥1.
3. **Meta-type classification.** Stateful (sequential evaluation).
4. **Evaluation order.** Sequential; results of `a₁` … `aₙ₋₁` discarded; result of `aₙ` returned.
5. **Kernel elaboration.** `(progn a₁ … aₙ) ⟶ (let $_ a₁ (let $_ a₂ … aₙ))` (nested `let $_`).
6-12. (Inherited from nested `let`.)
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `he-compat-library-gap`; App I MTT-HE-015.
15. **PeTTa-bisim class.** `same`.

---

## 12.12 Non-determinism: `superpose`, `amb`, `collapse`, `collapse-bind`, `empty`

### 12.12.1 `superpose`

1. **Signature.** `(-> (List Atom) Atom)`.
2. **Arity.** 1.
3. **Meta-type classification.** Non-deterministic.
4. **Evaluation order.** Lazy on the list; each element produces a separate result branch.
5. **Kernel elaboration.** `(superpose (a₁ … aₙ)) ⟶ (superpose-bind (a₁ … aₙ))` followed by per-element evaluation.
6. **Semantics rule(s).**
   ```
                                     ───────────────────────────────────── (E-SUPERPOSE)
                                     ⟨S, E, [(superpose (a₁ … aₙ)) | C], K, Σ⟩
                                       → ⟨S, E, ε, K, Σ⟩  with k branches: ⟨S, E, [aᵢ], K, Σ⟩ for each i
   ```
7. **Non-determinism.** Yields multi-set `{evaluate(a₁), …, evaluate(aₙ)}`.
8. **Side effects.** Per branch.
9. **Errors.** None at the superpose step.
10. **Example.** `!(superpose (1 2 3))` → `1`, `2`, `3` (multi-set).
11. **Conformance tests.** `M09a-stdlib-control/090-superpose-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:superpose_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same`.
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Impure-excluded.
18. **Effect channel.** Per branch.
19. **Concurrency profile.** ST-only.

### 12.12.2 `amb` **(MTT, alias of `superpose`)**

Identical to `superpose`. Provided for AmbiguousDeclarativeProgramming
ergonomics.

### 12.12.3 `collapse` and `collapse-bind`

`(collapse a)` collects all non-deterministic results of `a` into a single
tuple. `collapse-bind` is the kernel-form sibling.

Tier: all full.
HE-bisim: `same`.
PeTTa-bisim: `same`.

### 12.12.4 `empty`

`(empty)` is the syntactic form; it produces `MettaValueInner::Empty` and
is the **branch-annihilation sentinel** per Ext-3.

Tier: all full.
HE-bisim: `mettatron-semantic-extension` (HE has `Empty` symbol but no
branch-annihilation; App I MTT-HE-003 for the use sites).
PeTTa-bisim: `mettatron-semantic-extension` (PeTTa has Prolog branch failure
which is similar but not equivalent; App I MTT-PT-003).

### 12.12.5 `guard`, `commit`, `backtrack` **(MTT)**

- **`(guard cond)`** — yields zero results if `cond` evaluates to False;
  otherwise yields `Unit`. Implemented via `StartGuard` work-item
  (`step/sexpr.rs:1803-1819`).
- **`(commit)`** — at the tree-walker tier, this is a **no-op** that
  returns `Unit`. Source comment at `step/sexpr.rs:1821-1825`: "In
  tree-walker evaluation, commit is a no-op - returns Unit". The
  "cuts subsequent backtracking points" semantics described in
  earlier drafts is **aspirational** at the tree-walker tier; whether
  it's wired at the JIT tier is implementation-defined.
- **`(backtrack)`** — yields zero results (alias for `(empty)`). Source:
  `step/sexpr.rs:1828-1830` returns `Done((smallvec![], env))`. There is
  no choice-point-stack manipulation; it simply produces nondeterministic
  failure for the current branch.

Tier: T0 full (with the tree-walker-only no-op semantics for `commit`);
T1/T2/T3 inherit.
HE-bisim: `mettatron-semantic-extension` for `(guard ...)`; `same`
(degenerate) for `(commit)` (no-op) and `(backtrack)` (alias of `empty`).
PeTTa-bisim: PeTTa has Prolog cuts that are observably different; classify
case-by-case.

---

## 12.13 `unify`, `sealed`, `atom-subst`

### 12.13.1 `unify`

Kernel form (§06.5.3); per-op template trivially.

### 12.13.2 `sealed`

`(sealed (vars) body)` — protects the listed vars from outer scope's
substitution. Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

### 12.13.3 `atom-subst`

`(atom-subst pat tmpl atom)` — applies a pattern-to-template substitution.

Tier: all full.
HE-bisim: `same`.
PeTTa-bisim: `same`.

---

## 12.14 Cross-references

- §06 Kernel SECK semantics.
- §07 Interpreter elaboration.
- §13 Stdlib atoms (`get-metatype`, etc.).
- §14 Stdlib arithmetic.
- §20 Bisimilarity.
- App I — control-flow divergence rows.

## 12.15 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/step/sexpr.rs:171-2233` — full dispatch table.
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/stdlib/lib_patrick.metta` — MeTTa-defined helpers.
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/stdlib/lib_import.metta` — MeTTa-defined import shims.
