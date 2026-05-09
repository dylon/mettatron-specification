# §13 — Stdlib: Atoms

This chapter applies the per-op template to atom-manipulation operators.
Critical: this chapter contains the **Ext-1, Ext-2, Ext-7** divergence
operators (`get-metatype`, `struct-unique-atom`).

## 13.1 `cons-atom`

1. **Signature.** `(-> Atom Expression Expression)`
2. **Arity.** 2.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Both arguments evaluated.
5. **Kernel elaboration.** Direct kernel form (§06.5.4).
6. **Semantics rule(s).** SECK-CONS (§06.5.4).
7. **Non-determinism.** None.
8. **Side effects.** None.
9. **Errors.** `(Error <call> IncorrectArgument)` if the second arg is not an Expression.
10. **Example.** `!(cons-atom 1 (2 3))` → `(1 2 3)`.
11. **Conformance tests.** `M09b-stdlib-atom/001-cons-*`.
12. **Source reference.** `src/backend/eval/list_ops/ops.rs:cons_atom`.
13. **Tier behavior.** T0/T1/T2/T3: full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same`.
16. **MORK encoding.** Constructed as a fresh `MettaValueInner::SExpr([head, ...tail])`.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

---

## 13.2 `decons-atom`

1. **Signature.** `(-> Expression (Pair Atom Expression))`
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Direct (§06.5.4).
6. **Semantics rule(s).** SECK-DECONS.
7. **Non-determinism.** None.
8. **Errors.** `(Error <call> IncorrectArgument)` if argument is not an Expression or is empty.
9-19. (See cons-atom; symmetric.)

---

## 13.3 `car-atom` / `cdr-atom`

`car-atom` returns first element; `cdr-atom` returns the tail.

Errors: `(Error (car-atom ()) IncorrectArgument)` on empty list.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 13.4 `size-atom`, `index-atom`, `length`, `tuple-count`, `is-member`, `element-of`

Standard list ops; templates omitted for brevity. All:

- Tier: all full.
- HE-bisim: `same`.
- PeTTa-bisim: `same` (where PeTTa has the op) or `mettatron-semantic-extension`
  for the few MTT-only `tuple-*` variants.

---

## 13.5 Higher-order: `map-atom`, `filter-atom`, `foldl-atom`

Standard higher-order list ops applied via stdlib `.metta` definitions
(`stdlib/lib_patrick.metta`). All:

- Tier: T0 full; T1/T2/T3 full when the function arg is a closed grounded op.
- HE-bisim: `same`.
- PeTTa-bisim: `same`.

---

## 13.6 `get-metatype` **(MTT-Δ Ext-1, Ext-2)**

1. **Signature.** `(-> Atom Symbol)`
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Grounded (Rust); dispatch entry at `eval/trampoline/eval_loop.rs:4946` (`StartGetMetatype` → `Continuation::ProcessGetMetatype`); main switch at `eval_loop.rs:12365-12410`. The `_ => "Undefined"` catch-all (`:12265, :12268`) covers every variant not explicitly named in the match arms.
6. **Semantics rule(s).**
   ```
                                     a is empty expression ()
                                     ───────────────────────────────────── (E-METATYPE-EMPTY-MTT)
                                     ⟨S, E, [(get-metatype a) | C], K, Σ⟩
                                       → ⟨Undefined :: S, E, C, K, Σ⟩

                                     (HE: behavior undefined / not in closed list — App I MTT-HE-001)

                                     a is (Error _ _) or (Error _ _ _)
                                     ───────────────────────────────────── (E-METATYPE-ERROR-MTT)
                                     ⟨S, E, [(get-metatype a) | C], K, Σ⟩
                                       → ⟨Error :: S, E, C, K, Σ⟩

                                     (HE: returns Expression — App I MTT-HE-002)

                                     a is symbol
                                     ───────────────────────────────────── (E-METATYPE-SYMBOL)
                                     ⟨S, E, [(get-metatype a) | C], K, Σ⟩
                                       → ⟨Symbol :: S, E, C, K, Σ⟩

                                     (Same as HE.)

                                     a is variable / expression / grounded / quoted / etc.
                                     ───────────────────────────────────── (E-METATYPE-OTHER)
                                     ⟨S, E, [(get-metatype a) | C], K, Σ⟩
                                       → ⟨[meta-type per §3.6 table] :: S, E, C, K, Σ⟩
   ```
7. **Non-determinism.** None.
8. **Side effects.** None.
9. **Errors.** None.
10. **Example.** `!(get-metatype ())` → `Undefined`. `!(get-metatype (Error f msg))` → `Error`. `!(get-metatype foo)` → `Symbol`.
11. **Conformance tests.** `M11-bisimilarity-he/001-ext1-undefined-metatype`, `M11-bisimilarity-he/002-ext2-error-metatype`. **Status:** the regression tests `tests/mettatron_extensions_regression.rs::ext1_*` and `::ext2_*` are deferred per the file's own comments (lines 40-42); these conformance tests stand in until the regression tests are written.
12. **Source reference.** `src/backend/eval/trampoline/eval_loop.rs:12365-12410` (canonical match) plus `:4873` (StartGetMetatype dispatch).
13. **Tier behavior.** T0: full / T1: full / T2: bail-to-T0 (rare cases per `bytecode/jit/runtime/special_forms.rs`) / T3: bail-to-T0.
14. **HE-bisim class.** `mettatron-semantic-extension` (Ext-1, Ext-2). App I MTT-HE-001, MTT-HE-002.
15. **PeTTa-bisim class.** `mettatron-semantic-extension`. App I MTT-PT-001.
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

### Input class enumeration

The behaviour below is what the source actually returns at `eval_loop.rs:12244-12269`. The match arms are: `Quoted | SExpr → "Expression"`; `Atom(s) where is_variable_str(s) → "Variable"`; `Atom(_) → "Symbol"`; `Bool|Long|Float|String → "Grounded"`; `Error(..) → "Error"`; `Spanned → strip_one_span() then re-dispatch`; `_ → "Undefined"`. **Every variant not explicitly named falls through to `Undefined`.**

| Input | MeTTaTron (actual) | HE | PeTTa | App I |
|-------|---------------------|-----|-------|-------|
| Symbol `foo` | `Symbol` | `Symbol` | `Symbol` | — |
| Variable `$x` (any sigil) | `Variable` | `Variable` | `Variable` (after alpha) | — |
| Number `42` (Long/Float) | `Grounded` | `Grounded` | `Grounded` | — |
| String `"x"` | `Grounded` | `Grounded` | `Grounded` | — |
| Bool `True` | `Grounded` | `Grounded` | `Grounded` | — |
| Expression `(f a)` (non-empty SExpr) | `Expression` | `Expression` | `Expression` | — |
| **Empty inner-eval result (zero results)** | **`Undefined`** (`eval_loop.rs:12238`) | undef behaviour | (varies — closer to PeTTa branch failure) | **MTT-HE-001** |
| **Error `(Error f m)` or `(error msg)`** | **`Error`** (`:12252`; matches both 2-form and 3-form) | **`Expression`** | (PeTTa: caught exception) | **MTT-HE-002** |
| Quoted `(quote x)` | **`Expression`** always (`:12245`; the variant is not introspected) | (depends) | (PeTTa: no quoting) | — |
| Conjunction (MTT) | **`Undefined`** (catch-all `_` arm at `:12268`; no explicit `Conjunction` arm exists yet) | n/a | n/a | MTT-HE-CJ1 (gap) |
| Space `&self` (resolved to `MettaValueInner::Space`) | **`Undefined`** (catch-all) | (HE: `Grounded`) | (PeTTa: `Grounded`) | gap (open) |
| State handle (`MettaValueInner::State`) | **`Undefined`** (catch-all) | (HE: `Grounded`) | (PeTTa: `Grounded`) | gap (open) |
| Memo handle (MTT) | **`Undefined`** (catch-all) | n/a | n/a | gap (open) |
| `MettaValueInner::Type(..)` | **`Undefined`** (catch-all) | (HE: `Grounded` per `Type` symbol) | n/a | gap (open) |
| `MettaValueInner::Unit` | **`Undefined`** (catch-all) | (HE: `Expression` for `()`) | n/a | gap (open) |
| `MettaValueInner::Empty` | **`Undefined`** (catch-all) | (HE: not in closed list) | n/a | gap (open) |
| `Spanned(inner, _)` | strips span and re-dispatches via lines `:12253-12267` (with the same partial coverage) | n/a | n/a | — |

**Note (gap rows).** The seven "gap" rows (Conjunction, Space, State, Memo, Type, Unit, Empty) reflect that the source's `_ => "Undefined"` arm absorbs every grounded-handle variant. Two interpretations are possible:

- **Implementation-completion view:** these should each be returning a more informative meta-type (e.g., `Grounded` for Space/State/Memo/Type, `Expression` for Unit). The current source is incomplete; spec entries are aspirational and the source should be extended.
- **Source-as-truth view:** `Undefined` is the *intended* value for every variant the runtime cannot statically classify. Spec entries should match.

This spec adopts the **source-as-truth view** at v1.0; the table above shows what conforming MeTTaTron implementations are required to produce. A future spec revision (or implementation patch) MAY tighten the catch-all and add explicit arms for the gap rows; until then, `Undefined` is normative.

---

## 13.7 `get-type`, `get-type-space`, `match-types`, `match-type-or`, `is-function`, `type-cast`

Type-system operators; full per-op templates per §08. All:

- Tier: all full.
- HE-bisim: `same` for the four match/cast ops; `mettatron-semantic-restriction`
  for `get-type` because of the narrower type system (App I MTT-HE-T1).
- PeTTa-bisim: `mettatron-semantic-extension` (PeTTa types are Prolog
  predicates, observably distinct).

---

## 13.8 Set operations: `unique-atom`, `alpha-unique-atom`, `struct-unique-atom`, `union-atom`, `intersection-atom`, `subtraction-atom`

### 13.8.1 `unique-atom` (alpha-equivalence dedup) [N]

1. **Signature.** `(-> (List Atom) (List Atom))`.
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Dedup using `≡α` (§04.8). The source-side predicate is `atoms_are_alpha_equivalent` from `crate::backend::eval::alpha_equiv` (called at `set_ops.rs:160`).
7. **Non-determinism.** None.
8. **Errors.** None.
9. **Example.** `!(unique-atom (($x) ($y)))` → `(($x))`. (`$x` and `$y` are α-equivalent.)
10. **Conformance tests.** `M09f-stdlib-set/001-unique-atom-*`.
11. **Source reference.** `src/backend/eval/set_ops.rs:125-168` (`eval_unique_atom_generic`); the alpha predicate is at `:160`.
12. **Tier behavior.** All full.
13. **HE-bisim class.** `same` (matches HE source's `atoms_are_equivalent` — note the function names differ across codebases: MeTTaTron uses `atoms_are_alpha_equivalent`, HE uses `atoms_are_equivalent`; both implement α-equivalence. The metta-spec text saying "structural equality" is a *spec drift* in metta-spec, not a real divergence — see §0.6).
14. **PeTTa-bisim class.** `mettatron-semantic-extension` (PeTTa lacks alpha-dedup; App I MTT-PT-008).
15-19. (Pure, no MORK, none, ST-only.)

### 13.8.2 `alpha-unique-atom` [N, MTT]

Explicit alias of `unique-atom`. Same semantics. Provided for clarity.

### 13.8.3 `struct-unique-atom` **(MTT, Ext-7) [N]**

1. **Signature.** `(-> (List Atom) (List Atom))`.
2. **Arity.** 1.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Dedup using **byte-identity** via Rust `PartialEq` (structural equality on `MettaValue`, not α-equivalence). For variable atoms, this compares by name string; `$x` and `$y` are byte-distinct because their names differ.
7. **Non-determinism.** None.
8. **Errors.** None.
9. **Example.** `!(struct-unique-atom (($x) ($y)))` → `(($x) ($y))`. ($x and $y differ by **name** under `PartialEq`; internal IDs are not observed because §3.3 makes them un-observable, and `PartialEq` does not compare them.)
10. **Conformance tests.** `M11-bisimilarity-he/007-ext7-struct-unique`. Regression: `tests/mettatron_extensions_regression.rs::ext7_*` (lines 136-183).
11. **Source reference.** `src/backend/eval/set_ops.rs:191-236` (`eval_struct_unique_atom_generic`); the byte-identity predicate is at `:228` (`seen.iter().any(|s| s == item)`).
12. **Tier behavior.** All full.
13. **HE-bisim class.** `mettatron-semantic-extension` (HE has no byte-identity dedup; App I MTT-HE-007).
14. **PeTTa-bisim class.** `same` (PeTTa-compat shim is the entire purpose of this op).
15-19. (Pure, no MORK, none, ST-only.)

### 13.8.4 `union-atom`, `intersection-atom`, `subtraction-atom`

**Multiset operations**, NOT set operations. The equality predicate
varies by op:

- **`union-atom`** (`set_ops.rs:313-360`): pure concatenation —
  preserves multiplicities and element order from both inputs. No
  equality predicate is consulted; both lists are appended.
- **`intersection-atom`** (`set_ops.rs:362-445`): uses **structural
  equality** (`PartialEq`/`==` at `set_ops.rs:418`) to compute the
  multiset intersection — for each distinct element, takes
  `min(left_count, right_count)` occurrences.
- **`subtraction-atom`** (`set_ops.rs:447-509+`): uses **structural
  equality** (`set_ops.rs:501,517`) to compute multiset
  difference — for each distinct element, takes
  `max(0, left_count − right_count)` occurrences.

Earlier drafts described all three as "Set-algebraic versions over
alpha-equivalence". That is **incorrect** on two counts: (1) they're
multiset operations, not set operations; (2) `intersection-atom` and
`subtraction-atom` use **structural equality (PartialEq)**, not
alpha-equivalence. Only `unique-atom` and `alpha-unique-atom` use
alpha-equivalence.

Tier: all full. HE-bisim: `same` modulo equality-predicate selection
(HE may use alpha-equivalence in some operators; verify per-op against
metta-spec §12). PeTTa-bisim: `same`.

---

## 13.9 Non-deterministic wrappers

`unique`, `union`, `intersection`, `subtraction` are non-deterministic
wrappers that materialize a multi-set, dedup, then re-emit. Per-op templates
omitted; all classify identically to the `*-atom` family.

---

## 13.10 MTT-only list ops

`tuple-concat`, `tuple-count`, `without`, `element-of`, `range`,
`reverse-atom`, `flatten-atom`, `zip-atom`, `take-atom`, `drop-atom`,
`exclude-item`, `msort`, `cut`.

All `mettatron-semantic-extension` for HE comparison; `same` or
`mettatron-semantic-extension` for PeTTa depending on whether PeTTa has
the op. All tier-full.

---

## 13.11 `freeze-tuple`, `ground-with-bindings`, `sort-tuple`, `best-candidate` **(MTT, MORK-related)**

Operators used by MORK forms (§23). Full per-op specs deferred to §23.

---

## 13.12 Cross-references

- §03.6 `get-metatype` table.
- §04 Matching (alpha equivalence).
- §08 Type system.
- §20 Bisimilarity (Ext-1, Ext-2, Ext-7 divergence rows).
- §23 MORK forms.
- App I MTT-HE-001 (Ext-1), MTT-HE-002 (Ext-2), MTT-HE-007 (Ext-7).

## 13.13 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/set_ops.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/list_ops/ops.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/trampoline/eval_loop.rs:12365-12410` (canonical `get-metatype` match) plus `:4873` (StartGetMetatype dispatch entry)
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/metta-extensions/MeTTaTron_specific.md`
