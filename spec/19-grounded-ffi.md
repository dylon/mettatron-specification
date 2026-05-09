# §19 — Grounded FFI

This chapter specifies the contract between MeTTaTron's evaluator and
Rust-implemented grounded operations.

## 19.1 GroundedOperationTCO contract [N]

A grounded operator is registered as an `OpWrapper` (per
`src/backend/grounded/traits.rs` and `src/backend/grounded/registry.rs:206-237`)
implementing the `GroundedOperationTCO` trait at `traits.rs:94-116`:

```rust
pub trait GroundedOperationTCO<V: MettaValueTrait + Clone>: Send + Sync {
    fn name(&self) -> &str;
    fn execute_step<F: MettaValueFactory<V>>(
        &self,
        state: &mut GroundedState<V>,
        factory: &F,
    ) -> GroundedWork<V>;
}
```

The trait has only **two methods**: `name()` (returns the operator's
registered name as a string) and `execute_step()` (drives one step of
the operator's reduction state machine). There is no `type_()`,
`match_()`, `serialize()`, `eq_gnd()`, `clone_gnd()`, `as_any_*()`,
`Display`, or `Debug` requirement.

Earlier drafts described an HE-style `GroundedAtom` trait with five
methods. **That trait does not exist in MeTTaTron source at v1.0.** The
HE-compatible behaviors (type lookup, equality, serialization) are
provided by the surrounding evaluator and value-type machinery, not as
trait methods on grounded operators.

Type information for grounded values is obtained via
`MettaValueInner` pattern-matching in `infer_types_generic_inner`
(`eval/types.rs:65-260`) — see §08.2.

Equality is provided by structural `PartialEq` on `MettaValue`
(`metta_value.rs:1871-1885`), with lossless numeric promotion for
mixed Long/Float comparisons.

## 19.2 Type signature lookup [N]

Note: this is **NOT** a trait method on `GroundedOperationTCO` (which
has only `name()` and `execute_step()` per §19.1). Type signatures for
grounded operators are stored in the `BuiltinSignature` registry
(`src/backend/builtin_signatures.rs`) and consulted by
`infer_types_generic_inner` (`src/backend/eval/types.rs:65-260`).

For a grounded function with arity `n` and signature
`(-> T₁ T₂ … Tₙ R)`, the registry returns the SExpr
`(-> T₁ T₂ … Tₙ R)`. Earlier drafts of this spec described `type_()` as
a trait method on grounded operators (HE-style). MeTTaTron does not
follow this design at v1.0; type lookup is centralized in the
`BuiltinSignature` registry.

## 19.3 execute_step method [N]

`execute_step(state, factory)` drives one step of the operator's
reduction state machine, returning a `GroundedWork<V>` value. The
state machine pattern lets a grounded operator request argument
evaluation lazily (`EvalArg`), produce results (`Done`), or signal
errors (`Error`).

The full `GroundedWork<V>` enum (variants approximated):
- `Done(Vec<(V, Option<Bindings>)>)` — multi-set of (value, optional bindings) results.
- `EvalArg { arg_idx: usize, state: GroundedState<V> }` — request evaluation of arg `arg_idx`; the trampoline will re-invoke `execute_step` once the arg is evaluated.
- `Error(ExecError)` — error termination.

The `ExecError` enum (`src/backend/grounded/mod.rs:52-66`) has **four**
variants:

- `NoReduce` — try other rules (no reduction at this op).
- `Runtime(String)` — runtime error; converted by the trampoline to a
  user-visible `(error msg TypeError)` 2-form (per App C §C.7).
- `Arithmetic(String)` — arithmetic error; converted to
  `(error msg ArithmeticError)`.
- `IncorrectArgument(String)` — converted to `(error msg IncorrectArgument)`.

There is **no** `IncorrectNumberOfArguments` variant — earlier drafts
listed it but the variant does not exist; arity errors are reported as
`IncorrectArgument` with a "+ requires N arguments, got M" message.

## 19.4 Argument meta-typing [N]

The grounded op's signature declares each argument's **meta-type**:

- `Atom` / `Expression` — argument passed un-evaluated (raw atom).
- `Symbol` / `Variable` — argument passed un-evaluated.
- `Grounded` (or specific grounded type like `Number`) — argument fully reduced before passing.
- `%Undefined%` — argument passed as-is.

This drives the dispatch at `src/backend/eval/mod.rs:730-769`. The
HE-compatibility note: the meta-type-driven dispatch matches HE's behaviour
exactly (App I — no row).

## 19.5 Cartesian-product convention **(MTT-Δ Ext-6)**

When an arithmetic/comparison grounded op receives a non-deterministic
argument (a `BindingsSet` with k > 1), MeTTaTron unfolds the Cartesian
product **before** invoking `execute`. This is normative.

HE leaves Cartesian unfolding as caller responsibility (via `chain`).
App I MTT-HE-006.

## 19.6 Custom matcher [I, future]

The HE convention of grounded values providing a custom `match_`
implementation is **not implemented in MeTTaTron at v1.0**. The
`GroundedOperationTCO` trait has no `match_()` method
(`traits.rs:94-116`). Pattern matching on grounded values uses
`pattern_match_impl` (`pattern.rs`) with byte-equality for grounded
variants; values whose `MettaValueInner` arms aren't matched fall
through to `_ => false` at `pattern.rs:185`.

Future MeTTaTron versions MAY add custom-matcher support; until then,
grounded types requiring richer matching MUST use explicit `unify` or
manually unwrap.

## 19.7 Equality [N]

Note: this is **NOT** a trait method on `GroundedOperationTCO` (per §19.1).
Equality of grounded values is provided by the `MettaValue: PartialEq`
implementation (`src/backend/models/metta_value.rs:1871-1885`,
`numeric_equal_generic`).

For numeric variants (`Long`, `Float`), MeTTaTron uses **lossless
numeric equality** with mixed-type promotion: `(== 2 2.0)` returns
`True`. For non-numeric types, `PartialEq` is structural. For grounded
types without a meaningful equality (e.g., distinct `Space` handles),
the structural equality returns false. This equality is invoked by
`==` (§14.2.2). Earlier drafts described `eq_gnd` as a trait method;
the trait `GroundedOperationTCO` has no such method.

## 19.8 Serialization [N]

Note: this is **NOT** a trait method on `GroundedOperationTCO` (per §19.1).
Serialization of grounded values uses external serializer machinery
(`MettaValue → bytes`) implemented in `src/pathmap_par_integration.rs`
(MTTS / MTTL byte formats per §23.2 / §25.5) and the JSON adapter in
`src/rholang_integration.rs`.

The round-trip contract:

```
∀ v ∈ Grounded.
  deserialize(serialize(v)) ≡α v
```

Earlier drafts described `serialize()` as a trait method on grounded
operators; the trait has no such method. Round-trip correctness is
informative (§02.5 status note: the cited proptest does not exist).

## 19.9 Cloning and identity [N]

Note: this is **NOT** a trait method on `GroundedOperationTCO` (per §19.1).
`MettaValue` derives `Clone` structurally (slab-pointer reference for
compound variants, NaN-boxed scalar copy for inline variants); cloning
preserves all observable fields. Identity (e.g., `Arc::ptr_eq`) is
**not** observable in the spec — only `MettaValue: PartialEq` (§19.7)
is. Earlier drafts described `clone_gnd()` as a trait method; the trait
has no such method.

## 19.10 Registration [N]

Grounded ops are registered in `src/backend/grounded/registry.rs:206-237`
(`with_standard_ops`) via:

```rust
registry.register(Box::new(OpWrapper(AddOp)));
registry.register(Box::new(OpWrapper(SubOp)));
// ... etc.
```

Note: `OpWrapper` is a tuple-struct constructor (positional argument);
the operator's name comes from `op.name()` inside the wrapper. There is
no `register_op(name, ...)` helper — earlier drafts described that
fictional API.

The registry is built at startup and is **immutable** during a session
unless extended by `bind!` directives.

## 19.11 Cross-references

- §03.5 Grounded variants.
- §06.5 Kernel forms.
- §11–§17 Stdlib (calls into grounded ops).
- §C App Errors (`ExecError` mapping).
- §18 Builtin modules.
- App I MTT-HE-006 (Cartesian convention).

## 19.12 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/traits.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/registry.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/builtin_signatures.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/arithmetic.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/comparison.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/logical.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/mod.rs:730-769`
