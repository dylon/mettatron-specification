# §03 — Atoms

## 3.1 Atom kinds [N]

MeTTaTron has the **same four atom kinds** as MeTTa HE for bisim parity:

| Kind | Examples | Section |
|------|----------|---------|
| `Symbol` | `foo`, `+`, `bar-baz!42` | 3.2 |
| `Variable` | `$x`, `&self`, `'expr` (parsed), `_` | 3.3 |
| `Expression` | `(f $x 42)`, `()` | 3.4 |
| `Grounded` | `42`, `3.14`, `True`, `"hello"`, `MettaValueInner::Space(...)`, etc. | 3.5 |

These four kinds are reflected in the meta-types `Symbol`, `Variable`,
`Expression`, `Grounded` (App B.2), and recognized by `get-metatype`
(§13, with Ext-1 / Ext-2 deviations from HE).

## 3.2 Symbol atoms [N]

A symbol atom is a UTF-8 word (§01.4.6) that is not matched by any tokenizer
entry. Two symbol atoms are equal iff their texts are byte-equal. Symbols
do not carry any internal identity beyond their text.

## 3.3 Variable atoms [N]

A variable atom carries:

- A **name** (string).
- A **sigil kind** ∈ { `Pattern`, `SpaceRef`, `Wildcard` } **(MTT)**.
- An **internal ID** (an integer; not observable per §20.2).

Variable kinds:

- **Pattern variable** (`$x`): may be bound during matching.
- **Space reference** (`&y`) **(MTT)**: at evaluation time resolves to a
  `MettaValueInner::Space(handle)` value via the runner's space registry
  (§05.4). Unresolved at parse time.
- **Wildcard** (`_`, `_name`) **(MTT)**: matches any atom but does not bind.

**Both PeTTa and MeTTaTron require the `$`-prefix for variables.** Both treat
`$Name` as a variable and bare `Name` as a symbol. The historical
"PeTTa treats capitalized identifiers as variables" claim has been
**repudiated** based on `PeTTa/src/parser.pl:41-50` evidence (only
`$`-prefixed tokens enter the `var_symbol` arm; capitalized identifiers
fall through to `atom_symbol`). The two implementations are
observation-equivalent on this axis. See App I MTT-PT-002 / MTT-PT-V1.

### 3.3.1 α-equivalence on variables [N]

Two atoms `a` and `b` are α-equivalent (`a ≡α b`) iff they are syntactically
identical up to consistent renaming of variable atoms. The full inductive
definition follows metta-spec §03.12 verbatim.

## 3.4 Expression atoms [N]

An expression atom is an ordered tuple of zero or more child atoms,
written `(c₀ c₁ … c_n)`. The empty expression `()` is a valid expression
atom (representing the unit value `MettaValueInner::Unit`).

### 3.4.1 Quoted expressions **(MTT extension)**

`MettaValueInner::Quoted(inner)` is a runtime variant that carries an
arbitrary inner atom in **un-evaluable** form. The variant is produced by:

- The `'expr` reader macro (§01.4.7) at parse time.
- The `(quote a)` form at evaluation time (§11.3).

Quoted atoms have meta-type `Expression` for `get-metatype` purposes when
the inner atom is an expression; otherwise they take the inner atom's
meta-type. Pattern matching is **transparent** through quoted atoms in
non-quoting contexts and **rigid** in quoting contexts (§04.7).

### 3.4.2 Conjunction expressions **(MTT extension)**

`MettaValueInner::Conjunction(children)` is a runtime variant representing
a **logical conjunction** of child atoms. Conjunctions are produced by:

- The MORK form `(, g₁ … gₙ)` at parse time when MORK feature gate is on
  (§23).
- The `freeze-tuple` operator at evaluation time.

Conjunctions have meta-type `Conjunction` for `get-metatype` purposes
(this is an MTT meta-type extension; see App I MTT-HE-CJ1). Conjunctions
are flattened during MORK pattern matching.

## 3.5 Grounded atoms [N]

A grounded atom is any value drawn from a fixed set of runtime types.
MeTTaTron's grounded value space is captured by the `MettaValueInner`
enum at `src/backend/models/metta_value.rs:374-410`.

The "Meta-type (target)" column below is the **implementation-completion
view**: what each variant *would* return from `get-metatype` if the
runtime had complete coverage. The **source-truth** column is what the
v1.0 source actually returns from `eval_loop.rs:12244-12269` — see §3.6
for the empirical table. Where the two differ, source-truth is normative
at v1.0; the target column is aspirational.

| Variant | Meaning | Meta-type (target) | Source-truth (v1.0) |
|---------|---------|---------------------|----------------------|
| `Atom(symbol)` | Symbol atom (also covered by §3.2) | `Symbol` | `Symbol` (or `Variable` if `is_variable_str`) ✓ |
| `Bool(bool)` | Boolean literal | `Grounded` | `Grounded` ✓ |
| `Long(i64)` | Integer | `Grounded` (specialized `Number`) | `Grounded` (no specialization at runtime) |
| `Float(f64)` | Float | `Grounded` (specialized `Number`) | `Grounded` (no specialization at runtime) |
| `String(text)` | String literal | `Grounded` (specialized `String`) | `Grounded` (no specialization at runtime) |
| `SExpr(children)` | Expression atom | `Expression` | `Expression` ✓ |
| `Error(msg, details)` | Error atom **(MTT-Δ per Ext-2)** | `Error` | **`Expression`** (Ext-2 deferred per regression file lines 40-42) |
| `Type(inner)` | First-class type | `Type` | **`Undefined`** (catch-all) |
| `Conjunction(children)` | Conjunction **(MTT)** | `Conjunction` | **`Undefined`** (catch-all) |
| `Space(handle)` | Space handle | `Grounded` (specialized `SpaceType`) | **`Undefined`** (catch-all) |
| `State(id)` | Mutable state cell ID | `Grounded` (specialized `StateMonad`) | **`Undefined`** (catch-all) |
| `Memo(handle)` **(MTT)** | Memoization handle | `Grounded` (specialized `MemoHandle`) | **`Undefined`** (catch-all) |
| `Quoted(inner)` **(MTT)** | Quoted atom | inner's meta-type | **`Expression`** always (per §3.6 / `eval_loop.rs:12245`) |
| `Unit` | Unit value `()` | `Expression` | **`Undefined`** (catch-all) |
| `Empty` **(MTT-Δ)** | Branch annihilation sentinel | `Empty` (HE: not in closed list) | **`Undefined`** (catch-all) |
| `Spanned(inner, span)` | Source-position-tagged wrapper (transparent) | inner's meta-type | recurses on stripped inner (per `eval_loop.rs:12253-12267`) |

The `Spanned` variant is **transparent**: matching, evaluation, equality,
and observation all unwrap it. Spans are not observable per §20.2.

### 3.5.1 Value representation (informative)

The `MettaValue` runtime type is a 64-bit `tagged: usize` field
(`src/backend/models/metta_value.rs:341-374`) that takes one of two
forms:

- **NaN-boxed inline scalar** for `Bool`, `Long`, `Unit`, `Empty`. The
  value is encoded directly in the 64-bit word using IEEE 754 NaN bit
  patterns. Tag constants at `metta_value.rs:365-374`:
  - `NB_TAG_LONG  = 0x7FF8_0000_0000_0000` — note: `Long` is encoded
    as a **48-bit signed integer** per `metta_value.rs:326`. Values
    outside `[-(2^47), 2^47-1]` fall to the slab-pointer-tagged form.
  - `NB_TAG_BOOL  = 0x7FF9_0000_0000_0000`
  - `NB_TAG_EMPTY = 0x7FFA_0000_0000_0000`
  - `NB_TAG_UNIT  = 0x7FFB_0000_0000_0000`
- **Slab-pointer-tagged** for compound variants and `Float`: `Atom`,
  `Float`, `String`, `SExpr`, `Error`, `Type`, `Conjunction`, `Quoted`,
  `Space`, `State`, `Memo`, `Spanned`. The value is heap-allocated in
  a slab arena and the 64-bit word holds a tagged pointer. Note: there
  is no `NB_TAG_FLOAT`; floats are slab-allocated (earlier drafts
  omitted Float from the slab list).

The encoding is an internal optimization and is **not observable**.
Bisimilarity tests must not depend on representation; identical
`MettaValueInner` semantic values may carry different bit patterns
across implementations.

### 3.5.2 Numeric type promotion [N]

When arithmetic ops mix `Long` and `Float` arguments, the result is `Float`
(promotion is left-to-right but commutative). `Long + Long` stays `Long`
unless overflow occurs (in which case wrapping i64 is applied).

## 3.6 `get-metatype` semantics [N]

The `get-metatype` operator returns the meta-type of its argument. The
**actual source dispatch** at `eval_loop.rs:12244-12269` is a `match` over
`MettaValueInner`:

| Argument variant | Returned meta-type | Source line |
|------------------|---------------------|-------------|
| `Quoted(_)` or `SExpr(_)` (any expression) | `Expression` | `:12245` |
| `Atom(s)` where `is_variable_str(s)` | `Variable` | `:12246` |
| `Atom(_)` (other symbols) | `Symbol` | `:12247` |
| `Bool(_)`, `Long(_)`, `Float(_)`, `String(_)` | `Grounded` | `:12248-12251` |
| `Error(..)` | `Error` | `:12252` (**MTT Ext-2, App I MTT-HE-002**) |
| `Spanned(inner, _)` | strips one span via `:12253-12267`, then re-classifies inner | `:12253-12267` |
| **everything else** (Conjunction, Space, State, Memo, Type, Unit, Empty) | `Undefined` (catch-all `_ =>`) | `:12268` |
| **Empty inner-eval result** (zero results from evaluating the argument) | `Undefined` (early return at `:12238-12241`) | (**MTT Ext-1, App I MTT-HE-001**) |

**HE behaviour:**

- `(get-metatype ())` is undefined behaviour in HE; MeTTaTron pins
  `Undefined` (Ext-1).
- `(get-metatype (Error ...))` returns `Expression` in HE; MeTTaTron
  returns `Error` (Ext-2).

These are **normative MeTTaTron extensions** (Ext-1, Ext-2), tracked by
App I MTT-HE-001 / MTT-HE-002, classified `mettatron-semantic-extension`
per §20.12. The promised regression tests `ext1_*` and `ext2_*` in
`tests/mettatron_extensions_regression.rs` are **deferred** per the
file's own comments at lines 40-42; the M11 conformance tests
(`M11-bisimilarity-he/001` and `/002`) stand in until the regression
tests are written.

**Source-as-truth note.** The `_ => "Undefined"` catch-all at `:12268`
absorbs every non-listed variant — Conjunction, Space, State, Memo,
Type, Unit, Empty all return `Undefined` rather than a more informative
classification. This is the **normative** behavior at v1.0: a future
spec/source revision MAY add explicit arms (e.g. `Space → Grounded`,
`Conjunction → Conjunction`); until then, conforming MeTTaTron
implementations MUST return `Undefined` for these variants. See
§13.6 input-class table for the full enumeration.

## 3.7 Equality [N]

MeTTaTron defines two equality relations on atoms:

- **Structural equality** (`==`): byte-identity over the `MettaValueInner`
  representation, modulo `Spanned` transparency.
- **α-equivalence** (`=alpha`, `≡α`): equality up to consistent renaming
  of variable atoms.

The two coincide on closed atoms (those with no free variables).

## 3.8 Free variables [N]

The set of free variable atoms in atom `a`, `fv(a)`, is defined inductively:

```
fv(Symbol s)        = ∅
fv(Variable x)      = { x }                        ; pattern, space-ref, wildcard
fv(Bool/Long/Float/String/Unit/Empty)  = ∅
fv(Error msg deets) = fv(deets)
fv(Type inner)      = fv(inner)
fv(SExpr [c₀ … cₙ]) = fv(c₀) ∪ … ∪ fv(cₙ)
fv(Conjunction cs)  = ∪ᵢ fv(cᵢ)
fv(Quoted q)        = fv(q)
fv(Space _)         = ∅
fv(State _)         = ∅
fv(Memo _)          = ∅
fv(Spanned v _)     = fv(v)
```

Wildcards `_` and `_foo` are technically variables in `fv(·)`, but they
**do not contribute to bindings** during matching (§04.x).

## 3.9 Substitution [N]

Capture-avoiding substitution `a[b/x]` replaces every free occurrence of
variable `x` in `a` with `b`. The standard inductive definition applies;
α-renaming is performed where necessary to avoid capture.

Reference: `src/backend/eval/freshening.rs` for the freshening side of
substitution.

## 3.10 Cross-references

- §01 Lexical (parsing into atoms).
- §04 Matching (α-equivalence, unification).
- §05 Spaces (storing atoms).
- §06 Kernel (evaluation rules over atoms).
- §13 Stdlib atoms (`get-metatype`, `cons-atom`, etc.).
- App I MTT-HE-001, MTT-HE-002 (Ext-1, Ext-2 divergences in `get-metatype`).
- App I MTT-HE-CJ1 (`Conjunction` meta-type extension).

## 3.11 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/models/metta_value.rs:374-410`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/alpha_equiv.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/freshening.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/ir.rs`
