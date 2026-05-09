# §14 — Stdlib: Arithmetic, Comparison, Logical

This chapter applies the per-op template to all grounded arithmetic,
comparison, and logical operators. **Critical: this chapter contains the
Ext-3, Ext-4, Ext-5, Ext-6** divergence operators with full input class
enumeration.

## 14.1 Arithmetic operators: `+`, `-`, `*`, `/`, `%`

### 14.1.1 `+`

1. **Signature.** `(-> Number Number Number)` (also n-ary at runtime; §14.6.1).
2. **Arity.** 2 (canonical), n-ary accepted.
3. **Meta-type classification.** Pure (Cartesian over non-deterministic args; see Ext-6).
4. **Evaluation order.** Applicative.
5. **Kernel elaboration.** Grounded; see `src/backend/grounded/arithmetic.rs`.
6. **Semantics rule(s).**
   ```
                                     a, b ∈ Long
                                     ───────────────────────────────────── (E-PLUS-LL)
                                     ⟨S, E, [(+ a b) | C], K, Σ⟩
                                       → ⟨Long(a+b mod 2^64) :: S, E, C, K, Σ⟩

                                     a ∈ Long, b ∈ Float
                                     ───────────────────────────────────── (E-PLUS-LF)
                                     ⟨S, E, [(+ a b) | C], K, Σ⟩
                                       → ⟨Float((a as f64) + b) :: S, E, C, K, Σ⟩

                                     a, b ∈ Float
                                     ───────────────────────────────────── (E-PLUS-FF)
                                     ⟨S, E, [(+ a b) | C], K, Σ⟩
                                       → ⟨Float(a + b) :: S, E, C, K, Σ⟩

                                     ANY of {a, b} = Empty
                                     ───────────────────────────────────── (E-PLUS-EMPTY-MTT) [Ext-3]
                                     ⟨S, E, [(+ a b) | C], K, Σ⟩
                                       → ⟨Empty :: S, E, C, K, Σ⟩
                                     (HE: (Error <call> IncorrectArgument); App I MTT-HE-003)

                                     {a, b} contains nondeterministic value
                                     ───────────────────────────────────── (E-PLUS-CARTESIAN-MTT) [Ext-6]
                                     unfold to (superpose (+ aᵢ bⱼ) for each (aᵢ, bⱼ) ∈ A×B)
                                     (HE: error or caller's responsibility; App I MTT-HE-006)
   ```
7. **Non-determinism.** Cartesian over non-deterministic args (Ext-6).
8. **Side effects.** None.
9. **Errors.**
   - `(Error (+ a b) IncorrectArgument)` — when neither Long+Long, Long+Float, Float+Long, Float+Float, nor Empty (per Ext-3) nor nondeterministic (per Ext-6).
   - **NO** error on Empty arg (Ext-3 returns Empty).
10. **Example.**
    - `!(+ 2 3)` → `5` (Long).
    - `!(+ 2 3.5)` → `5.5` (Float).
    - `!(+ Empty 5)` → `()` (Empty multi-set; Ext-3).
    - `!(+ (superpose (1 2)) 10)` → `(11 12)` (Ext-6).
    - `!(+ "abc" 1)` → `(Error (+ "abc" 1) IncorrectArgument)`.
11. **Conformance tests.** `M09c-stdlib-arithmetic/001-plus-ll-positive`, `…-002-plus-lf-promotion`, `…-003-plus-ff`, `…-100-plus-overflow-wraps`, `M11-bisimilarity-he/003-ext3-plus-empty`, `M11-bisimilarity-he/006-ext6-plus-cartesian`.
12. **Source reference.** `src/backend/grounded/arithmetic.rs:24` (`pub struct AddOp`); reduction body at `:33-108`; Empty-skip at `:94-97`; Cartesian outer-loop at `:73-103`.
13. **Tier behavior.**
    - T0: full
    - T1: full
    - T2: bail-to-T0 on Ext-3 (Empty) and Ext-6 (nondet) inputs (`bytecode/jit/runtime/arithmetic.rs:plus_handler` checks for these and demotes)
    - T3: bail-to-T0 on Ext-3, Ext-6
14. **HE-bisim class.** `mettatron-semantic-extension`. App I MTT-HE-003 (Ext-3), MTT-HE-006 (Ext-6).
15. **PeTTa-bisim class.** `mettatron-semantic-extension`.
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure; honors-memo.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only or MT-Shared-safe.

### Input class enumeration for `+`

| Input | MeTTaTron | HE | PeTTa | App I |
|-------|-----------|-----|-------|-------|
| `Long × Long` | Sum (wrapping i64) | Sum (wrapping i64) | Sum | — |
| `Long × Float` | Promote, sum | Promote, sum | Promote (SWI) | — |
| `Float × Long` | Promote, sum | Promote, sum | Promote | — |
| `Float × Float` | Sum (IEEE 754) | Sum | Sum | — |
| **`Empty × *`** | **`Empty`** | error | (PeTTa: branch failure, observably similar) | **MTT-HE-003** |
| **`* × Empty`** | **`Empty`** | error | (PeTTa: branch failure) | **MTT-HE-003** |
| `Bool × *` | error (IncorrectArgument) | error | error | — |
| `String × *` | error | error | error | — |
| **`(superpose) × *`** | **Cartesian unfold** | error or wraps via chain | wraps | **MTT-HE-006** |
| Missing arg (1) | error (IncorrectNumberOfArguments) | error | error | — |
| Extra args (>2) | n-ary fold (left-associative) | error in HE-strict mode | varies | — |
| Unevaluated arg (S-expr) | evaluate first | evaluate first | translate first | — |
| Variable arg (unbound) | propagate symbolically | propagate | propagate | — |
| `i64::MAX + 1` | `i64::MIN` (wrapping) | `i64::MIN` | (SWI may overflow differently) | — |
| `Float::INFINITY + Float::INFINITY` | `+inf` | `+inf` | `+inf` | — |
| `Float::NAN + *` | `NaN` | `NaN` | `NaN` | — |

### 14.1.2 `-` (binary AND unary, **Ext-4**)

1. **Signature.** `(-> Number Number Number)` (binary) AND `(-> Number Number)` (unary, **MTT-Δ Ext-4**).
2. **Arity.** 1 OR 2.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Applicative.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Per `+` (with subtraction); plus:
   ```
                                     unary form, a ∈ Long
                                     ───────────────────────────────────── (E-MINUS-UNARY-MTT) [Ext-4]
                                     ⟨S, E, [(- a) | C], K, Σ⟩
                                       → ⟨Long(-a mod 2^64) :: S, E, C, K, Σ⟩
                                     (HE: (Error (- a) IncorrectNumberOfArguments); App I MTT-HE-004)
   ```
7-19. (See `+`; Ext-4 case appended.)

**Wrap behaviour.** `(- i64::MIN)` returns `i64::MIN` (silent wrap), per
two's-complement semantics.

### 14.1.3 `*`, `/`, `%`

Standard binary arithmetic. `/` raises `(Error (/ a 0) DivisionByZero)` on
Long/0 (Float/0.0 returns IEEE 754 result). `%` raises `DivisionByZero`
similarly.

`*`, `/`, `%` honor Ext-3 (Empty) and Ext-6 (Cartesian) per `+`.

### 14.1.4 `min`, `max`

Binary ops; **MTT extension**: also accept a list arg
`(min (1 2 3))` → `1`. HE has `min-atom` / `max-atom` for the list form;
MeTTaTron offers both.

Tier: all full. HE-bisim: `same` for binary form, `mettatron-semantic-extension`
for the list-form polymorphism.

### 14.1.5 `/safe` **(MTT)**

Returns `Empty` (zero results) for **non-positive divisors**, NOT just
`b == 0`. Source `arithmetic.rs:719` checks `y > 0.0`; the prune fires
for any `b ≤ 0` (including negative Float and Long(0)).

```
                                     b ≤ 0
                                     ───────────────────────────────────── (E-DIV-SAFE-NONPOS-MTT)
                                     ⟨S, E, [(/safe a b) | C], K, Σ⟩
                                       → ⟨S, E, C, K, Σ⟩  (zero results / branch annihilated)
```

Earlier drafts said only `b = Long(0)` triggers the prune; that's
narrower than reality. Classification: `mettatron-semantic-extension`.

### 14.1.6 `clamp` **(MTT)**

`(clamp value lo hi)` — clamps to `[lo, hi]` via
`v.max(lo).min(hi)` (`arithmetic.rs:813-822`). NaN handling per
IEEE 754 propagation:

- NaN value → NaN result (per `f64::max`/`f64::min` semantics).
- NaN bound → NaN result (NOT an error; earlier drafts claimed an
  error path — that is unimplemented).

Classification: `mettatron-semantic-extension`.

---

## 14.2 Comparison: `<`, `<=`, `>`, `>=`, `==`, `!=`

### 14.2.1 `<` (and `<=`, `>`, `>=`) **(MTT-Δ Ext-5)**

1. **Signature.** `(-> Number Number Bool)` (HE) OR `(-> (∪ Number String) (∪ Number String) Bool)` (**MTT, Ext-5**).
2. **Arity.** 2.
3. **Meta-type classification.** Pure.
4. **Evaluation order.** Applicative.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).**
   ```
                                     a, b ∈ Number
                                     ───────────────────────────────────── (E-LT-NUM)
                                     ⟨S, E, [(< a b) | C], K, Σ⟩
                                       → ⟨Bool(a < b) :: S, E, C, K, Σ⟩

                                     a, b ∈ String
                                     ───────────────────────────────────── (E-LT-STR-MTT) [Ext-5]
                                     ⟨S, E, [(< a b) | C], K, Σ⟩
                                       → ⟨Bool(a < b lex) :: S, E, C, K, Σ⟩
                                     (HE: (Error (< a b) IncorrectArgument); App I MTT-HE-005)

                                     ANY of {a, b} = Empty
                                     ───────────────────────────────────── (E-LT-EMPTY-MTT) [Ext-3]
                                     ⟨S, E, [(< a b) | C], K, Σ⟩
                                       → ⟨Empty :: S, E, C, K, Σ⟩
   ```
7. **Non-determinism.** Cartesian over nondet args (Ext-6).
8. **Side effects.** None.
9. **Errors.** Mixed Number-String → `IncorrectArgument`. NaN handling: any comparison with NaN returns `False`, including `==`.
10. **Example.**
    - `!(< 1 2)` → `True`.
    - `!(< "abc" "abd")` → `True` (Ext-5).
    - `!(< "a" 1)` → `(Error … IncorrectArgument)`.
11. **Conformance tests.** `M09d-stdlib-comparison/001-lt-numeric`, `M11-bisimilarity-he/005-ext5-string-cmp`.
12. **Source reference.** `src/backend/grounded/comparison.rs:191-200` for the string lex case.
13. **Tier behavior.**
    - T0/T1: full.
    - T2/T3: bail-to-T0 on Ext-5 (string args) and Ext-3 / Ext-6 cases.
14. **HE-bisim class.** `mettatron-semantic-extension`. App I MTT-HE-005.
15. **PeTTa-bisim class.** `same` (PeTTa via SWI accepts string lex).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Pure.
18. **Effect channel.** None.
19. **Concurrency profile.** ST-only.

### 14.2.2 `==`, `!=`

The actual equality predicate is `numeric_equal_generic` at
`metta_value.rs:1871-1885`:

- **Numeric mixed-type** (`Long ↔ Float`): uses **lossless numeric
  equality** via `as f64` cast at `:1879-1882`. Earlier drafts said
  "mixed-type returns False"; that is **incorrect**. `(== 2 2.0)` is
  `True`; `(== 2 2.5)` is `False`. The pinning test at
  `comparison.rs:391-398` (`test_equal_long_float`) verifies this.
- **Same-type non-numeric** (Bool/Bool, String/String, Atom/Atom,
  SExpr/SExpr, etc.): falls back to structural `PartialEq`.
- **Different non-numeric types** (e.g., `Bool == Long(1)`): structural
  `PartialEq` returns False.
- **NaN**: `(== NaN NaN)` is `False` per IEEE 754. Bare `f64 == f64` at
  `metta_value.rs:1880`; no explicit NaN check.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 14.3 Logical: `and`, `or`, `not`, `xor`

Standard short-circuit semantics. `and` and `or` honor short-circuit
(don't evaluate second arg if first determines result). `xor` evaluates
both.

Type errors on non-Bool args: `(Error <call> IncorrectArgument)`.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 14.4 Math: `pow-math`, `sqrt-math`, etc.

Standard math functions. All inherit the Ext-3 (Empty) propagation rule.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same` (when PeTTa has SWI
counterpart) or `mettatron-semantic-extension` (when not).

Constants `PI`, `EXP` are nullary symbols that resolve to grounded floats.

---

## 14.5 Trig: `sin-math`, `cos-math`, `tan-math`, etc.

Standard. Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 14.6 Variadic forms

### 14.6.1 N-ary arithmetic

MeTTaTron accepts n-ary `+`, `*`, `min`, `max` as left-associative folds:

```
(+ a b c) ⟶ (+ (+ a b) c)
```

This is observable — the order matters for non-Float arithmetic only via
overflow (which wraps). For Float arithmetic, association is observable
modulo IEEE 754 rounding (App I MTT-HE-NA1, classified `text-cosmetic`
since the difference is within ULPs).

---

## 14.7 Cross-references

- §03.5 Numeric type promotion.
- §06 Kernel SECK SOS (Ext-3, Ext-6 rules).
- §20 Bisimilarity (Ext-3..Ext-6 divergence ledger).
- §24 Tiered execution (T2/T3 bail-to-T0 conditions).
- App I MTT-HE-003 (Ext-3), MTT-HE-004 (Ext-4), MTT-HE-005 (Ext-5), MTT-HE-006 (Ext-6).
- App I MTT-TI-001 (Ext-3 tier divergence), MTT-TI-002 (Ext-5), MTT-TI-003 (Ext-6).

## 14.8 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/arithmetic.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/comparison.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/logical.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/registry.rs:202-226`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/jit/runtime/arithmetic.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/jit/runtime/comparison.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/tests/mettatron_extensions_regression.rs::ext3_*`, `::ext4_*`, `::ext5_*`, `::ext6_*`
