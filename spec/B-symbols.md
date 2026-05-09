# Appendix B — Reserved Symbols

This appendix is **normative**. It catalogues every reserved symbol
introduced across §01–§25 of this spec, plus every grounded operator
registered by MeTTaTron's standard library and runtime.

A reserved symbol is one for which the spec specifies a meaning. A
conforming MeTTaTron implementation MUST give the symbol the specified
meaning whenever it appears as the head of an evaluable expression
(or, for type-level symbols, as the head of a typing expression).

Entries flagged **(MTT)** are MeTTaTron-only; entries flagged
**(MTT-Δ)** have a normative meaning that differs from the corresponding
metta-spec / petta-spec entry — see App I for the divergence row.

## B.1 Kernel symbols (§06–§07)

The kernel reserves the same set of symbols as MeTTa HE for bisim parity:

| Symbol | Arity | Semantics | Rule | Section |
|--------|-------|-----------|------|---------|
| `eval` | 1 | Evaluate atom in current space | `SECK-EVAL-*` | §06.4 |
| `evalc` | 2 | Evaluate atom in named space (reserved — name listed in `dispatch_hints.rs:903-907` but no `eval_loop.rs` arm; falls through to user-rule matching at v1.0) | `SECK-EVALC` | §06.5 |
| `chain` | 3 | Sequence: `(chain expr $v body)` evaluates `expr`, binds to `$v`, evaluates `body` | `SECK-CHAIN-*` | §07.3 |
| `unify` | 4 | `(unify a b ok-branch fail-branch)` | `SECK-UNIFY-*` | §07.4 |
| `cons-atom` | 2 | Prepend atom to expression | `SECK-CONS` | §07.5 |
| `decons-atom` | 1 | Decompose expression into head + tail | `SECK-DECONS` | §07.5 |
| `function` | 1 | Mark expression as evaluable function body | `SECK-FUNCTION` | §07.6 |
| `return` | 1 | Yield value out of `function` body | `SECK-RETURN` | §07.6 |
| `collapse-bind` | 1 | Materialize all bindings as a tuple | `SECK-COLLAPSE-BIND` | §07.7 |
| `superpose-bind` | 1 | Inverse of `collapse-bind` (reserved — name listed in `dispatch_hints.rs:903-907` but no `eval_loop.rs` arm; falls through to user-rule matching at v1.0) | `SECK-SUPERPOSE-BIND` | §07.7 |
| `metta` | 3 | Top-level interpreter `metta(atom, type, space)` | `M-METTA-*` | §11 |
| `call-native` | 2 | Invoke a named native (Rust grounded) op (reserved — name listed in `dispatch_hints.rs:903-907` but no `eval_loop.rs` arm; falls through to user-rule matching at v1.0) | `SECK-CALL-NATIVE` | §07.8 |
| `context-space` | 0 | Yield the active context space (`&self`) (reserved — name listed in `dispatch_hints.rs:903-907` but no `eval_loop.rs` arm; falls through to user-rule matching at v1.0) | `SECK-CONTEXT` | §07.8 |

## B.2 Type-level symbols (§08)

| Symbol | Arity | Role | Section |
|--------|-------|------|---------|
| `:` | 2 | Type assertion `(: atom T)` | §08.2 |
| `:<` | 2 | Subtype assertion `(:< Sub Super)` | §08.5 |
| `=` | 2 | Equation / rule `(= head body)` (also stdlib) | §11.1 |
| `->` | n | Arrow type `(-> A B C)` | §08.3 |
| `(->)` | n | Alias for `->` (parens-required form) | §08.3 |
| `%Undefined%` | 0 | Top type (anything) | §08.4 |
| `Type` | 0 | Universe / kind of types | §08.6 |
| `Atom` | 0 | Meta-type: any atom | §08.7 |
| `Symbol` | 0 | Meta-type: symbol atoms | §08.7 |
| `Variable` | 0 | Meta-type: variable atoms | §08.7 |
| `Expression` | 0 | Meta-type: expression atoms | §08.7 |
| `Grounded` | 0 | Meta-type: grounded atoms | §08.7 |
| `Number` | 0 | Type of numeric values | §08.8 |
| `Bool` | 0 | Type of `True`/`False` | §08.8 |
| `String` | 0 | Type of string literals | §08.8 |
| `SpaceType` | 0 | Type of space handles | §08.8 |
| `DistributedSpace` | 0 | Type of distributed-space handles (gated by `das`) | §17 |
| `ErrorType` | 0 | Type of error atoms | §08.8 |
| `ErrorDescription` | 0 | Sub-type of error description | §08.8 |
| `StateMonad` | 1 | Type of state-monad handles | §08.8 |
| `RandomGenerator` | 0 | Type of RNG handles (gated by `random`) | §17 |
| `FileHandle` | 0 | Type of file handles (gated by `fileio`) | §17 |
| `ThreadHandle` | 0 | Type of thread handles (sub-profile MT-*) | §22 |
| `Undefined` | 0 | **(MTT-Δ)** Returned by `(get-metatype ())` per Ext-1 | §08.8, App I MTT-HE-001 |
| `MemoHandle` **(MTT)** | 0 | Type of memoization handles | §18 |
| `Conjunction` **(MTT)** | 0 | Meta-type of conjunction values | §03.4 |

## B.3 Special results & error symbols (§07, App C)

| Symbol | Arity | Meaning | Section |
|--------|-------|---------|---------|
| `Empty` | 0 | Branch annihilation sentinel **(MTT-Δ in arithmetic per Ext-3)** | §07.9, App I MTT-HE-003 |
| `NotReducible` | 0 | Atom does not reduce further | §07.9 |
| `()` | 0 | Unit value (MeTTaTron `MettaValueInner::Unit`) | §03.4 |
| `Error` | 1, 2, 3 | Error atom; both 2-form `(Error msg)` and HE 3-form `(Error atom code msg)` accepted | App C |
| `error` | 1, 2 | Lowercase alias used by `step/sexpr.rs:344-365`; produces an error atom from the eager-evaluated arguments. Distinct from the capitalised `Error` constructor (line 366) but observation-equivalent | App C |
| `True` | 0 | Boolean truth | §08.8 |
| `False` | 0 | Boolean falsehood | §08.8 |

### Error code symbols (App C)

| Symbol | Section |
|--------|---------|
| `BadType` | App C.2 |
| `BadArgType` | App C.3 |
| `IncorrectNumberOfArguments` | App C.4 |
| `StackOverflow` | App C.5 |
| `NoReturn` | App C.6 |
| `DivisionByZero` | App C.7a |
| `UnsignedIntegerIsExpected` | App C.7b |
| `RangeIsEmpty` | App C.7c |
| `IncorrectArgument` | App C.7d |
| `ServiceNotAvailable` | App C.7e |
| `ServiceNotRegistered` | App C.7f |
| `SubProfileManifestConflict` | App C.7g |
| `CircularImport` | App C.7h |
| `NetworkUnreachable` | App C.7i |
| `BadDasParam` | App C.7j |
| `FeatureNotEnabled` **(MTT)** | App C.7k |
| `TierBailout` **(MTT, informative — never user-visible per R.5)** | App C.7l |

## B.4 Top-level directives (§02, §10)

| Symbol | Arity | Role | Status | Section |
|--------|-------|------|--------|---------|
| `!` | (prefix) | Top-level eval marker | (impl) | §02.3 |
| `=` | 2 | Top-level rule equation | (impl) | §11.1 |
| `:` | 2 | Top-level type assertion | (impl) | §08.2 |
| `import!` | 1 or 2 | Import another `.metta` file | (impl) | §09.2 |
| `include` | 1 | Inline-include semantics | (impl) | §09.3 |
| `pragma!` | 2 | Set a runtime pragma | (reserved — name registered in `builtin_signatures.rs` and `dispatch_hints.rs` but no `sexpr.rs` arm; falls through to user-rule matching) | §11.7 |
| `bind!` | 2 | Register a runtime token substitution | (impl) | §11.x |
| `register-module!` | 2 | Register a module by name | (reserved — name listed in `cesk/branch_analysis.rs` recognized-name set; no eval handler) | §09.x |
| `git-import!` **(MTT)** | 1 or 2 | Fetch and import a module from a git URL (gated by `git-import`) | (impl) | §09.x, App I MTT-HE-016 |
| `mod-space!` | 1 | Switch the active module space | (impl) | §09.x |
| `print-mods!` | 0 | Print loaded modules (debug) | (impl) | §09.x |

## B.5 Stdlib operations (§12–§17)

### Implementation-status convention [N]

App B catalogues every **reserved symbol** the spec assigns a meaning to.
A reserved symbol may be in one of three implementation states:

- **(impl)** — wired through `eval/step/sexpr.rs` dispatch or
  `grounded/registry.rs` registration; conformance tests pin behaviour.
- **(reserved)** — recognised name with NO eval-time handler; calling
  the op falls through to user-rule matching → data constructor
  semantics. Implementations MAY add a handler later. Conformance MUST
  reject implementations that give a non-data interpretation contrary to
  this spec.
- **(future)** — declared in the spec but not yet present at the source
  layer (no reserved-name registration). Implementations MUST NOT
  attempt to handle these; future spec revisions will promote them to
  (reserved) or (impl).

### B.5.1 Control flow (§12)

**(impl):** `if`, `if-equal`, `if-reducible`, `case`, `switch`,
`switch-minimal`, `switch-internal`, `let`, `let*`, `chain`, `function`,
`return`, `quote`, `unquote`, `sealed`, `nop`, `is-function`, `type-cast`,
`superpose`, `amb` **(MTT-Δ — alias of `superpose`)**, `collapse`,
`collapse-bind`, `progn` **(MTT — desugars to nested `let $_`)**,
`reduce` **(MTT — desugars to `(eval ...)`)**, `guard` **(MTT)**,
`commit` **(MTT)**, `backtrack` **(MTT)**, `empty` (alias of `Empty`),
`eval`.

**(future):** `id`, `noeval`, `if-error`, `return-on-error`,
`if-decons-expr`, `capture`. These are HE-compatibility names for which
MeTTaTron has no source handler at v1.0.

### B.5.2 Atom manipulation (§13)

`car-atom`, `cdr-atom`, `cons-atom`, `decons-atom`, `size-atom`,
`index-atom`, `unique-atom` (alpha-equivalence dedup), `union-atom`,
`intersection-atom`, `subtraction-atom`, `min-atom`, `max-atom`,
`atom-subst`, `map-atom`, `filter-atom`, `foldl-atom`, `first-from-pair`,
`get-metatype` **(MTT-Δ per Ext-1, Ext-2)**, `get-type`, `get-type-space`,
`match-types`, `match-type-or`, `validate-atom` (`step/sexpr.rs:934-953`),
`check-type` (`step/sexpr.rs:928-933`).

Non-deterministic wrappers: `unique`, `union`, `intersection`,
`subtraction`.

**MTT-only set/list ops:**
`alpha-unique-atom` **(MTT)** (explicit alpha dedup),
`struct-unique-atom` **(MTT — Ext-7)** (byte-identity dedup),
`tuple-concat` **(MTT)**, `tuple-count` **(MTT)**, `without` **(MTT)**,
`element-of` **(MTT)**, `range` **(MTT)**, `reverse-atom` **(MTT)**,
`flatten-atom` **(MTT)**, `zip-atom` **(MTT)**, `take-atom` **(MTT)**,
`drop-atom` **(MTT)**, `is-member` **(MTT)**, `append` **(MTT)**,
`length` **(MTT)**, `exclude-item` **(MTT)**, `msort` **(MTT)**,
`cut` **(MTT)**, `freeze-tuple` **(MTT)**, `ground-with-bindings` **(MTT)**,
`sort-tuple` **(MTT)**, `best-candidate` **(MTT)**.

### B.5.3 Arithmetic & math (§14)

| Symbol | Arity | Status | Notes |
|--------|-------|--------|-------|
| `+` | 2 (also n-ary at runtime) | (impl) | **MTT-Δ per Ext-3, Ext-6** |
| `-` | 1 or 2 | (impl) | **MTT-Δ per Ext-3, Ext-4 (unary), Ext-6** |
| `*` | 2 | (impl) | **MTT-Δ per Ext-3, Ext-6** |
| `/` | 2 | (impl) | DivisionByZero error |
| `%` | 2 | (impl) | DivisionByZero error |
| `min` | 2 | (impl) | **MTT** addition: also accepts list arg |
| `max` | 2 | (impl) | **MTT** addition: also accepts list arg |
| `/safe` **(MTT)** | 2 | (impl) | Returns `Empty` on division by zero instead of error |
| `clamp` **(MTT)** | 3 | (impl) | `(clamp value lo hi)` |
| `<`, `<=`, `>`, `>=` | 2 | (impl) | **MTT-Δ per Ext-5: also accepts strings (lex order)** |
| `==`, `!=` | 2 | (impl) | Structural equality |
| `and`, `or`, `not`, `xor` | 1-2 | (impl) | Boolean logic |
| `pow-math`, `sqrt-math`, `abs-math`, `log-math`, `trunc-math`, `ceil-math`, `floor-math`, `round-math` | 1-2 | (future) | math functions; signatures declared in `builtin_signatures.rs` but no `*Op` struct in `grounded/` at v1.0 |
| `sin-math`, `cos-math`, `tan-math`, `asin-math`, `acos-math`, `atan-math` | 1 | (future) | trig functions; signatures declared, no impl |
| `isnan-math`, `isinf-math` | 1 | (future) | float predicates; signatures declared, no impl |
| `PI` | 0 | (impl) | constant; tokenizer-registered in `tokenizer.rs:208` |
| `EXP` | 0 | (future) | constant; spec'd but no source binding |

### B.5.4 Space ops (§15)

**(impl):** `new-space`, `add-atom`, `remove-atom`, `match`, `match-or` **(MTT)**,
`get-atoms`, `&self`, `new-state`, `change-state!`, `get-state`.

**(future):** `add-reduct`, `add-reducts`, `add-atoms`, `replace`,
`module-space-no-deps`. These bulk and reductive ops are HE-compatible
shorthands MeTTaTron has not yet wired.

### B.5.5 Debug, docs, assertions (§16)

**(impl):** `trace!`, `println!`, `=alpha`, `assertEqual`,
`assertEqualMsg`, `assertEqualToResult`, `assertEqualToResultMsg`,
`assertAlphaEqual`, `assertAlphaEqualMsg`, `assertAlphaEqualToResult`,
`assertAlphaEqualToResultMsg`, `repr` **(MTT)**,
`format-args` **(MTT)**, `test`, `nop`.

**(reserved, JIT-only):** `assert` (handler exists in
`bytecode/native_registry.rs:342` but is gated to the JIT tier; not in
the tree-walker dispatch).

**(future):** `print-alternatives!`, `assertIncludes`, `for-each-in-atom`,
`noreduce-eq`, plus the entire documentation DSL (`@doc`, `@desc`,
`@param`, `@params`, `@return`, `@type`, `@kind`, `@item`, `get-doc`,
`help!`). These are HE-compatible names with no MeTTaTron source
handler at v1.0.

### B.5.6 Strings (§17)

**(impl):** `format-args` (and the default string-literal
constructor).

**(future):** `sort-strings`, `string-concat`, `string-length`,
`string-substring`, `string-contains`. These are HE-compatible names
with no MeTTaTron source handler at v1.0.

## B.6 Builtin modules (§18)

**Status note [I, MTT-spec-1.0.0-draft].** The five gated modules below
are **specification-only** at v1.0 — no source handlers exist for any
of these symbols. The `random` / `fileio` / `json` / `das` /
`catalog` feature gates are reserved in `Cargo.toml` and `--feature`
acceptance is implemented, but enabling a gate does NOT yet wire the
corresponding ops. Future MeTTaTron versions MUST honour the
HE-compatible signatures listed below. Conformance tests for these
modules are XFAIL at v1.0.

### B.6.1 Random (gated by `random`) **(future)**

`random-int`, `random-float`, `set-random-seed`, `new-random-generator`,
`reset-random-generator`, `flip`, `&rng`.

### B.6.2 FileIO (gated by `fileio`) **(future)**

`file-open!`, `file-read-to-string!`, `file-write!`, `file-seek!`,
`file-read-exact!`, `file-get-size!`.

### B.6.3 JSON (gated by `json`) **(future)**

`json-encode`, `json-decode`, `dict-space`, `get-keys`, `get-value`.

### B.6.4 DAS (gated by `das`) **(future)**

`new-das!`, `das-join-network!`, `das-services!`, `das-service-status!`,
`das-set-param!`, `das-get-params!`, `das-create-context!`,
`das-evolution!`, `das-link-creation!`, `das-helpers!`, `das-barrier!`.

### B.6.5 Catalog (gated) **(future)**

`catalog-list!`, `catalog-update!`, `catalog-clear!`.

### B.6.6 Memoization **(MTT, gated by `memo`)** **(impl)**

| Symbol | Arity | Role |
|--------|-------|------|
| `new-memo` | 1 or 2 | `(new-memo name)` or `(new-memo name capacity)` — allocate a memo handle. (Spec correction: arity 0 listed in earlier draft is wrong; source `sexpr.rs:1908-1932` accepts 1 or 2 args.) |
| `memo` | 2 | `(memo handle expr)` — memoize evaluation of `expr`; binary errors with "memo requires exactly 2 arguments" on arity ≠ 2 |
| `memo-first` | 2 | Memoize, but cache only the first nondeterministic result |
| `clear-memo!` | 1 | Invalidate a memo handle |
| `memo-stats` | 1 | `host-dependent` introspection of cache state |

Cross-ref: §18.6, App I MTT-HE-020.

### B.6.7 State **(MTT, kernel-built-in)**

| Symbol | Arity | Role |
|--------|-------|------|
| `new-state` | 1 | Allocate a state cell with initial value |
| `get-state` | 1 | Read state cell |
| `change-state!` | 2 | `(change-state! handle new-value)` — bumps epoch counter |
| `bind!` | 2 | Bind a top-level token to a runtime value |

Cross-ref: §18.7.

## B.7 Concurrency primitives (§22)

Sub-profile MT only.

**(future):** `spawn!`, `await!`, `await-barrier!`,
`compare-and-swap-state!`. None are wired in source at v1.0; the
sub-profile MT-Shared is provided by the runtime but the user-facing
concurrency primitives are HE-compatibility names not yet implemented.

## B.8 MORK forms **(MTT, §23, gated by `mork`)**

| Symbol | Arity | Role |
|--------|-------|------|
| `exec` | 3 | `(exec priority antecedent consequent)` — fire rule when antecedent matches |
| `coalg` | 2+ | `(coalg pat templates)` — coalgebra unfold |
| `lookup` | 3+ | `(lookup cond yes no)` — fact-presence dispatch |
| `rulify` | 2+ | Generate rule at runtime |
| `,` | n | Conjunction connective `(, g₁ … gₙ)` |
| `O` | n | Operation marker `(O op-expr)` for consequents |

Cross-ref: §23, App I MTT-HE-010..013.

## B.9 Rholang-bridge primitives **(MTT, §25, gated by `rholang`)**

These appear at the `compile_safe` JSON API boundary; they are not
ordinary MeTTa operators but are part of the surface contract.

| Symbol | Role |
|--------|------|
| `@"rho:metta:compile"` | Async compile-and-eval rendezvous channel |
| `@"rho:metta:compile:sync"` | Sync compile-and-eval channel |
| `(produce channel data)` | RSpace produce event (informative; mapped from `add-atom`) |
| `(consume channel pattern continuation)` | RSpace consume event |
| `(install channel pattern continuation)` | RSpace install (continuation registered) |

Cross-ref: §25, App I MTT-HE-021, MTT-PT-011.

## B.10 Reader macros & sigils

| Sigil | Semantics | Section |
|-------|-----------|---------|
| `$x` | Pattern variable | §01.4 |
| `&y` **(MTT)** | Space reference | §01.4 |
| `'expr` **(MTT)** | Quote reader macro: parses to `(quote expr)` | §01.4, §A.2 |
| `_`, `_foo` **(MTT)** | Wildcard | §01.4 |
| `!atom` (top-level only) | Eval directive | §02.3 |

## B.11 Variable IDs

MeTTaTron internal variable IDs (`#N` suffix on display) are
**not observable** per §20.2. Two implementations need not agree on
internal IDs as long as they agree modulo α-equivalence (§20.3).

## B.12 Cross-references

- §03 — Atoms (the atom-kind taxonomy)
- §04 — Matching (α-equivalence definitions)
- §06 — Kernel SECK semantics (kernel symbols B.1)
- §08 — Type system (type symbols B.2)
- §11–§17 — Stdlib per-op sections (B.5)
- §18 — Builtin modules (B.6)
- §22 — Concurrency primitives (B.7)
- §23 — MORK forms (B.8)
- §25 — Rholang-bridge primitives (B.9)
- App C — Error taxonomy
- App I — Divergence ledger (every (MTT-Δ) symbol has a row)

## B.13 Auto-derived inventories

The set of registered symbols is auto-derived from MeTTaTron source by
`verification/gen-special-forms.py` and
`verification/gen-grounded-ops.py`. The auto-generated file
`spec/generated/registered-special-forms.md` is checked against this
appendix by `verification/symbol-coverage.py`. Any drift is a CI-gating
error.
