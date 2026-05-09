# Appendix C — Error Taxonomy

**Normative.** This appendix catalogues every `Error` atom pattern produced
by a conforming MeTTaTron implementation. Each entry gives the pattern,
where it is produced, the section of this spec that defines it, and the
classification (App I) for any HE/PeTTa divergence.

## C.1 `Error` expression shape [N]

MeTTaTron produces errors in **three shapes**, all rooted at
the symbol `Error` (or its lowercase alias `error`):

```
(error <message> <code-atom>)                              ; 2-element-style MTT-native — actually 3 elements: `error` symbol + message + code (or details atom)
(Error <original-atom> <message-atom>)                     ; 3-element (HE-compatible — accepted; rarely emitted by MeTTaTron itself)
(Error <original-atom> <code-atom> <message-atom>)         ; 4-element (HE-compatible — accepted; rarely emitted by MeTTaTron itself)
```

**Source-truth note [N, MTT-spec-1.0.0-draft].** As of v1.0, MeTTaTron's
runtime overwhelmingly emits the **MTT-native form**
`(error "message text" <code-atom-or-details>)` via
`MettaValueInner::Error(message, details)`. The HE 3-form / 4-form are
**accepted by the parser** (per §C.1.1) and normalized by the comparator
at the §21 boundary, but MeTTaTron source rarely produces them. Test
fixtures that pin error shapes SHOULD use the 2-element-style form for
MTT, and rely on the comparator to bridge HE-form when running 3-way
bisim tests.

The 2-element form is **MeTTaTron-native** and originates from the
`MettaValueInner::Error(message, details)` runtime representation
(`src/backend/models/metta_value.rs:374-410`); the 3- and 4-element forms
are accepted for HE compatibility and are normalized at the comparator
boundary (§20.1.2). See App I MTT-HE-E1.

`<original-atom>` is the atom that was being evaluated when the error
occurred. `<code-atom>` is a short classifying symbol (see §C.2–§C.10).
`<message-atom>` is a human-readable symbol or string.

### C.1.1 Decision rule [N]

A conforming MeTTaTron implementation SHOULD choose the error shape by
the following rules:

- **2-element form** `(error <message>)`. MeTTaTron-native; preferred for
  internal grounded-op errors that already carry a precise context via
  the runtime `Error(msg, details)` value.
- **4-element form** `(Error <atom> <code> <message>)`. Use when the
  error has an HE-compatible classification code (App C.2–C.10) and
  bisimilarity-test parity matters.
- **3-element form** `(Error <atom> <message>)`. Use when an opaque/custom
  runtime error needs to carry its `<atom>` context but no HE-aligned code
  applies.

**Code atoms MUST be symbols** (not strings, not expressions).
Message atoms MAY be symbols or strings.

**Consistency [N].** When the same semantic error is produced by multiple
code paths, conforming MeTTaTron MUST use a consistent shape and code
across all those paths.

**Levenshtein "Did you mean?" suffix [I, MTT].** MeTTaTron's diagnostic
emitter may append a `liblevenshtein`-generated suggestion to the message
text for unknown-symbol errors. This is **classified `text-cosmetic`** for
HE/PeTTa comparison (§20.12); the comparator strips the suggestion before
matching. See App I MTT-HE-019.

## C.2 `BadType` [N]

```
(Error <atom> (BadType <expected-type> <actual-type>))
```

Produced by: `type-cast` (§11.7) when the atom's actual type does not match
the expected type.

## C.3 `BadArgType` [N]

```
(Error <atom> (BadArgType <idx> <expected-type> <actual-type>))
```

Produced by:
- `check_argument_type` (§07.9) when argument at position `idx` (0-based)
  does not match the expected function-type signature.
- `change-state!` (§18.7) when the new-value argument's type does not
  match the state monad's wrapped type.

## C.4 `IncorrectNumberOfArguments` [N]

```
(Error <atom> IncorrectNumberOfArguments)
```

Produced by: `check_if_function_type_is_applicable` (§07.9) when the
expression's arity (excluding the head) does not match the function type's
declared arity.

**MTT-Δ note.** Per Ext-4, `(- value)` (unary `-`) is **accepted** by
MeTTaTron and does not raise this error; HE raises it. App I MTT-HE-004.

## C.5 `StackOverflow` [N]

```
(Error <atom> StackOverflow)
```

Produced by: SECK kernel (§06.3.3) when the kontinuation stack at a
`(metta …)` step exceeds the configured `max-stack-depth` pragma.

**Tier note (informative).** When tier T2 or T3 detects SECK stack growth
beyond a JIT-runtime guard (`bytecode/jit/runtime/stack_ops.rs:30,53`),
the JIT bails to T0; the user-visible error is identical (R.5).

## C.6 `NoReturn` [N]

```
(Error <enclosing-call-atom> NoReturn)
```

Produced by: SECK's `function_ret` rule (§07.6) when a `function`'s body
produces a non-`return` terminal value.

## C.7 Runtime errors [N]

```
(error <message-string> <code-atom>)
```

Produced by SECK's grounded-op invocation when an op returns an `ExecError`
variant. The downstream conversion at `eval_loop.rs:3358-3389, 6656-6688,
6807-6841` maps `ExecError` to a code-atom and emits the MTT-native
2-element-style form via `factory.error(msg, code_atom)`.

**Real (emitted in source as of v1.0):**

| Code atom | Triggering `ExecError` | Source line |
|-----------|-------------------------|-------------|
| `TypeError` | `ExecError::Runtime(msg)` (general-purpose runtime error — also used for `BadType`-flavored errors when no specific code applies) | `eval_loop.rs:3358` |
| `ArithmeticError` | `ExecError::Arithmetic(msg)` (division by zero, overflow on safe ops, NaN where unexpected) | `eval_loop.rs:3361, 6658, 6809` |
| `IncorrectArgument` | `ExecError::IncorrectArgument(msg)` (any arg-shape mismatch the grounded op detects) | `eval_loop.rs:3366, 6661, 6812` |
| `OperationNotFoundError` | grounded op not in registry / not registered with the active feature gate | `eval_loop.rs:3388, 6677, 6828` |

These four codes account for the vast majority of runtime errors observable
at the user level.

**App I cross-reference for HE-parity error shapes:** §21 conformance test
schema accepts both the MTT-native 2-form and the HE-compatible 3-form/4-form
(via comparator normalization). When writing conformance tests, prefer the
MTT-native form for tests targeting MeTTaTron and the HE form (with
`he_observation:` field) for 3-way bisim tests against HE.

### C.7a Division-by-zero [N]

```
(error "Division by zero" ArithmeticError)
```

Produced by `/` and `%` when the divisor is `Number::Integer(0)`. The
emitted code atom is `ArithmeticError` (not `DivisionByZero`); message
text varies. Earlier drafts of this spec specified
`(Error (/ a 0) DivisionByZero)` — that is **aspirational**; current
source emits `ArithmeticError` per `grounded/arithmetic.rs:359-361` and
`eval_loop.rs:3361`.

**MTT-Δ:** `/safe` returns `Empty` instead of this error (Ext-style
extension; see §14.1).

**Float divisor.** `Float / 0.0` does NOT raise this error; it returns the
IEEE 754 result (`+∞`, `-∞`, or `NaN` for `0.0 / 0.0`) as a `Number::Float`.

### C.7b `UnsignedIntegerIsExpected` [N]

```
(Error (pow-math a e) UnsignedIntegerIsExpected)
(Error (pragma! max-stack-depth n) UnsignedIntegerIsExpected)
```

Produced when a non-negative-integer argument is required.

### C.7c `RangeIsEmpty` [N]

```
(Error (random-int gen lo hi) RangeIsEmpty)
```

Produced when `hi <= lo` for `random-int`.

### C.7d `IncorrectArgument` [N]

```
(Error <call> IncorrectArgument)
```

Produced for malformed grounded-op arguments. **MTT-Δ:** The Ext-3 (Empty
annihilation), Ext-4 (unary `-`), Ext-5 (string lex), and Ext-6 (Cartesian)
extensions deliberately AVOID this error in cases where HE would raise
it; classification `mettatron-semantic-extension` per App I MTT-HE-003..006.

### C.7e `ServiceNotAvailable` [N]

```
(Error <call> ServiceNotAvailable)
```

Produced when a feature-gated service is invoked without the gate enabled.

### C.7f `ServiceNotRegistered` [N]

Produced when a registered service name is queried but no provider has
been bound.

### C.7g `SubProfileManifestConflict` [N]

```
(Error <directive> SubProfileManifestConflict)
```

Produced when a profile manifest declaration conflicts with another.

### C.7h `CircularImport` [N]

```
(Error (import! <path>) CircularImport)
```

Produced by `import!` and `git-import!` when a cycle is detected.

### C.7i `NetworkUnreachable` [N]

```
(Error (git-import! <url>) NetworkUnreachable)
```

Produced by `git-import!` when the URL cannot be fetched. Classification
`feature-gated` (gate `git-import`) + `host-dependent`.

### C.7j `BadDasParam` [N]

```
(Error (das-set-param! <key> <value>) BadDasParam)
```

Produced by DAS module ops when a parameter is invalid.

### C.7k `FeatureNotEnabled` [N, MTT]

```
(Error <call> (FeatureNotEnabled <feature-name>))
```

Produced when a feature-gated op is invoked without the gate enabled.
Examples:
```
(Error (memo $h $k $body) (FeatureNotEnabled memo))
(Error (exec $p $a $c) (FeatureNotEnabled mork))
(Error (git-import! $u) (FeatureNotEnabled git-import))
```

Classification `feature-gated`. App I MTT-HE-G1.

### C.7l `TierBailout` [I, MTT, never user-visible]

```
(Error <call> TierBailout)
```

This error code is **never produced for user observation**. It is an
internal sentinel emitted by JIT runtime paths to signal demotion to
tree-walker; the demotion is transparent (R.5) and the user-visible run
proceeds at T0. The code is documented here purely for completeness in
mechanization.

Sites: `src/backend/bytecode/jit/runtime/{arithmetic,comparison,bindings,
nondeterminism,space_ops,pattern_matching,special_forms,stack_ops}.rs`.

## C.8 ErrorDescription roster [N]

The full enumeration of `ErrorDescription` symbols and their implementation
status as of `mettatron-spec-1.0.0-draft`:

| Symbol | Status | Origin |
|--------|--------|--------|
| `BadType` | (impl, 3-form) — `eval/types.rs:1940-1944` | §C.2 |
| `BadArgType` | (impl, 4-form) — `eval/types.rs:1715-1738, 2471-2476` | §C.3 |
| `IncorrectArgument` | **(impl, MTT 2-style)** — `eval_loop.rs:3366` | §C.7d (re-numbered below) |
| `TypeError` | **(impl, MTT 2-style; not previously catalogued)** — `eval_loop.rs:3358` | §C.7 |
| `ArithmeticError` | **(impl, MTT 2-style; not previously catalogued)** — `eval_loop.rs:3361` | §C.7a |
| `OperationNotFoundError` | **(impl, MTT 2-style; not previously catalogued)** — `eval_loop.rs:3388` | §C.7 |
| `CircularImport` | (Rust-enum-only) — `LoadError::CircularImport` at `loader.rs:53`, but never reified into an Error atom; runtime returns `Unit` silently on cycle | §C.7h |
| `IncorrectNumberOfArguments` | (future) — never emitted; spec is aspirational | §C.4 |
| `StackOverflow` | (future, internal only) — appears as `JitBailoutReason::StackOverflow` for tier demotion (`bytecode/jit/runtime/stack_ops.rs:30`); never emitted as user-visible Error atom | §C.5 |
| `NoReturn` | (future) — never emitted | §C.6 |
| `DivisionByZero` | (future) — actual emission is `ArithmeticError`, not `DivisionByZero` | §C.7a |
| `UnsignedIntegerIsExpected` | (future) — never emitted | §C.7b |
| `RangeIsEmpty` | (future) — never emitted; `random-int` itself is unimplemented | §C.7c |
| `ServiceNotAvailable` | (future) — never emitted | §C.7e |
| `ServiceNotRegistered` | (future) — never emitted; unknown `&name` lookups produce free-text errors | §C.7f |
| `SubProfileManifestConflict` | (future) — never emitted | §C.7g |
| `NetworkUnreachable` | (future) — `git-import!` emits free-text `(error "git-import!: ..." detail)` instead | §C.7i |
| `BadDasParam` | (future) — DAS module is entirely unimplemented | §C.7j |
| `FeatureNotEnabled` **(MTT)** | (future) — never emitted; gates currently silently skip the op | §C.7k |
| `TierBailout` **(MTT, internal-only)** | (Rust-enum-only) — `JitBailoutReason::TypeError | DivisionByZero | StackOverflow | ...` are the actual bail variants; `TierBailout` is a spec-level abstraction over the bail mechanism, never a real code atom | §C.7l |

**Conformance impact.** Tests pinning specific error codes MUST verify
which code atom the source emits. The four real codes are `TypeError`,
`ArithmeticError`, `IncorrectArgument`, `OperationNotFoundError` (plus
the structured `BadType` / `BadArgType` for type-cast / arg-type
violations). All other codes in this roster are **aspirational** and
should not be referenced in M11 / M18 conformance tests until source
emits them.

## C.9 Tier-divergence note (informative)

Per App I MTT-TI-001..005, JIT tiers T2/T3 do not currently implement
Ext-3/Ext-5/Ext-6 fully; they bail to T0. Bail is transparent: the
T0 evaluator produces the documented MeTTaTron-native error (or
non-error per Ext) and the user-visible run is bisimilar across tiers.

## C.11 Post-rebase: `(Error Type Ctx)` shape **(canonical)** [N]

After the MeTTaTron-on-PeTTa re-base (App I §I.10, PHE-009), the canonical error shape is:

- `(Error Type Ctx)` — for SWI-Prolog-style `error(Type, Ctx)` exception shapes (the typical case).
- `(Error Exception)` — for arbitrary thrown values not in the `error/2` shape.

The 2-element MeTTaTron-native form `(Error <expr> <message>)` and the 3-element `(Error <expr> <code> <message>)` and 4-element forms from §C.1 are **retained as feature-gated under `--feature he-compat`**. The canonical profile MUST exhibit the PT-aligned shape; the HE-compat profile MUST exhibit the pre-rebase shape.

### C.11.1 Canonical Error mapping

| Pre-rebase (HE-aligned) | Post-rebase (PT-aligned canonical) |
|---|---|
| `(Error (+ Empty 5) IncorrectArgument)` | branch failure (`SECK-EVAL-DROP`) — no Error atom emitted |
| `(Error (foo) NotReducible)` | branch failure |
| `(Error <expr> BadType)` | `(Error type_error(<type>, <expr>) <ctx>)` |
| `(Error <expr> IncorrectNumberOfArguments)` | branch failure with type-mismatch (smart dispatch yields no candidate) |
| `(Error <module> ImportError)` | `(Error import_error(<module>) <reason>)`, but per PHE-010 imports catch-and-fail silently — no atom emitted unless explicitly caught |
| `(Error <user-thrown>)` | `(Error <user-thrown>)` (2-form retained for thrown-value case) |

### C.11.2 Cross-references

- §6.12 SECK kontinuation `K-Catch-PT` (catches and shapes errors).
- `petta-specification/spec/12.9` (PT exception semantics).
- App I §I.10 row reclassifications.
- `mechanization/PeTTaDivergences.v::PHE_009_post_pt_mtt` (classifies `(Error Type Ctx)` as `C_same` post-rebase).

## C.10 Bisimilarity-test fixture format

For App I divergence ledger entries that involve errors, the conformance
test format (§21) supports declaring expected errors per implementation:

```yaml
errors:
  - "(Error (+ Empty 5) IncorrectArgument)"  # HE-side baseline
he_observation:
  errors:
    - "(Error (+ Empty 5) IncorrectArgument)"
mettatron_observation:
  errors: []   # MeTTaTron Ext-3 produces no error
  results:
    - "()"     # MeTTaTron Ext-3 produces empty result
classification: mettatron-semantic-extension
ledger_id: MTT-HE-003
```

Cross-ref §21.4 conformance test schema, §20.5 bisim relations.
