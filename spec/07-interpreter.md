# §07 — Interpreter (Top-level `metta()`)

This chapter defines the **top-level interpreter** layer — the SOS rules
that drive the SECK kernel (§06) on directives and elaborate stdlib forms
into kernel calls.

## 7.1 Top-level configuration [N]

The interpreter operates on a configuration `⟨a, T, Σ, μ, R⟩`:

| Component | Meaning |
|-----------|---------|
| `a` | atom being processed |
| `T` | expected return type (or `%Undefined%`) |
| `Σ` | active space |
| `μ` | module context (current module name + pragmas) |
| `R` | current results (multi-set, accumulated across non-determinism) |

The interpreter step relation is `→ᵗ`. Each top-level step elaborates `a`
into one or more SECK kernel steps (per §06).

## 7.2 Directive dispatch [N]

```
                                          ──────────────────────────── (M-METTA-EVAL-DIR)
                                          interpret( !a , T, Σ, μ, R )
                                            →ᵗ append_results(R, seck_run(a, Σ))

                                          ──────────────────────────── (M-METTA-ADD-DIR)
                                          interpret( a , T, Σ, μ, R )    [a not !-prefixed]
                                            →ᵗ ⟨ next-directive, T, add-atom(Σ, a), μ, R ⟩
```

## 7.3 Form elaboration [N]

Some stdlib forms are elaborated as **direct trampoline steps** (no
syntactic desugar); others are elaborated as **syntactic rewrites**. The
distinction matters because directly-stepped forms cannot be inspected
at the source level.

| Surface form | Elaboration | Type |
|--------------|-------------|------|
| `(if cond then else)` | direct trampoline step `EvalIfCondition` (`sexpr.rs:246-264`); behavior is observably equivalent to a `case`-based form | direct |
| `(let $x expr body)` | direct trampoline step `StartLetBinding` (`sexpr.rs:635-653`); behavior is observably equivalent to `(chain expr $x body)` | direct |
| `(let* ((x e₁) (y e₂)) body)` | **syntactic** rewrite to `(let $x e₁ (let $y e₂ body))` at `sexpr.rs:657-737` | syntactic |
| `(reduce expr)` **(MTT)** | direct trampoline step `EvalEval` (`sexpr.rs:386-402`) — same as `eval` | direct |
| `(progn a b … z)` **(MTT)** | **syntactic** rewrite to nested `(let $_progn_unused a (let $_progn_unused b … z))` at `sexpr.rs:420-447` | syntactic |

Note the `progn` placeholder is `$_progn_unused`, not the wildcard `$_` —
using a non-wildcard binding ensures the body's evaluation is not skipped
as a discarded wildcard.

The full elaboration table is given per-op in §11–§19.

## 7.4 M-METTA-* rule families [I, spec-level abstractions]

| Family | Rules | Purpose |
|--------|-------|---------|
| `M-METTA-*` | M-METTA-EVAL-DIR, M-METTA-ADD-DIR, M-METTA-DONE | Directive-level dispatch |
| `M-EXPR-*` | M-EXPR-EVAL, M-EXPR-NORED, M-EXPR-EMPTY | Expression-headed reduction |
| `M-FUNC-*` | M-FUNC-CALL, M-FUNC-RETURN, M-FUNC-NORETURN | function/return mechanics |
| `M-CAST-*` | M-CAST-OK, M-CAST-FAIL | type-cast |
| `M-CALL-*` | M-CALL-NATIVE | native-grounded-op invocation |
| `M-CHECK-*` | M-CHECK-ARG, M-CHECK-RESULT | type-checking pre/post hooks |

These rule names are **spec-level abstractions** for grouping and
discussion; they do NOT appear as named entities in MeTTa-Compiler source
or in any current mechanization tree. The actual implementations live in
the trampoline / step dispatcher and are organized differently. Future
mechanization work may instantiate these names as inductive judgments.

The runtime dispatch sites:
- Directive-level: `src/main.rs:371-443` (top-level loop) plus
  `src/backend/eval/processing/`.
- Expression-headed reduction: `src/backend/eval/step/sexpr.rs` (one
  match arm per form).
- Type-check pre-hook: `eval/trampoline/eval_loop.rs:7181` ("Phase 8.5"
  type pre-check for typed patterns).
- Type-cast / post-check: `eval/types.rs:1867+` (`eval_type_cast_generic`).

## 7.5 Kernel-form rules at the interpreter level

The kernel forms `eval`, `chain`, `unify`, `cons-atom`, `decons-atom`,
`function`, `return`, `collapse-bind`, `superpose-bind`, `metta`,
`call-native`, `context-space` are passed through to the SECK machine
without elaboration. Their semantics are specified in §06.5.

## 7.6 Type-check hooks [N]

When evaluating an expression `(h a₁ … aₙ)`:

1. **Pre-call check.** If `h` has a function type `(-> T₁ … Tₙ R)` and
   each `aᵢ` synthesizes a type, `M-CHECK-ARG` verifies argument-type
   compatibility (§08).
2. **Post-call check.** After `seck_run` produces a result `r`, `M-CHECK-RESULT`
   verifies that `r ⇐ R` if `R ≠ %Undefined%`.

Failures produce `(Error <call> (BadArgType …))` or `(Error <call> (BadType …))`
per App C.

**Tier note.** The check hooks fire at the same tier as the eval; T2/T3
optimize the typecheck out for ops with statically-known type-OK arguments
(per `bytecode/jit/type_inference.rs`); the optimization is observation-equivalent.

## 7.7 Type fixpoint after eval **(MTT-Δ)**

After top-level eval directives, MeTTaTron **conditionally** runs a
**type fixpoint pass** (`run_type_fixpoint` in
`src/backend/eval/type_fixpoint.rs:39`) via the gating wrapper
`maybe_run_type_fixpoint` at `src/backend/environment/type_system.rs:342-370`:

- A generation counter `inferred_type_generation` is bumped whenever
  new inferred types are added to the environment (`type_system.rs:343-356`).
- The fixpoint runs only when the counter has advanced since the last
  fixpoint pass; a CAS guard at `:359-367` prevents concurrent runs.

Earlier drafts said "after every top-level eval, MeTTaTron runs a type
fixpoint pass". **That overstates the trigger condition** — fixpoint
runs lazily, only when new inferred types have been added since the
last call. Programs that don't add typed atoms incur no fixpoint cost.

This is observable when rules added during the eval introduce new arrow
constraints. HE has no equivalent.

Classification: `mettatron-semantic-extension`; App I MTT-HE-017.

## 7.8 Multi-rule firing semantics

When multiple rules match a query, **all matching rules fire
nondeterministically** — MeTTaTron is HE-bisimilar on this point.

Earlier drafts of this spec claimed a "pattern specificity filter"
(most-specific match wins). **That claim was incorrect.** Source code
explicitly documents the absence of any such filter:

- `src/backend/environment/rule_management.rs:240-244`: "NOTE: The old
  `specificity` field … was removed. MeTTa HE has NO specificity filter
  — all matching rules fire nondeterministically."
- `src/lib.rs:845, :921`: tests confirming HE-parity nondeterminism.
- `src/rholang_integration.rs:1098`: same comment.

Classification: `same` (no divergence on this axis).
App I MTT-HE-018 is reclassified accordingly.

## 7.9 Cross-references

- §06 Kernel SECK SOS.
- §08 Type system.
- §11–§19 Stdlib (per-op elaborations).
- §20 Bisimilarity.
- App I MTT-HE-017 (type fixpoint), MTT-HE-018 (specificity).

## 7.10 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/step/sexpr.rs:171-2233`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/step/step.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/trampoline/engine.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/type_fixpoint.rs`
