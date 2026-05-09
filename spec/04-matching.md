# §04 — Matching

## 4.1 Matching judgment [N]

The core matching judgment is `a ≈ b ⊣ θ` (atom `a` matches atom `b`,
producing bindings `θ`). The implementation is structural unification with
variable binding; the algorithm is iterative and uses an explicit work-stack
(`src/backend/eval/pattern.rs`).

A successful match yields a `Bindings` value (a finite partial map from
variables to atoms, plus var-var equalities). Multiple successful matches
collapse into a `BindingsSet` (§04.4) — a multiset of bindings.

## 4.2 M-rule families [N]

| Rule | Premise | Conclusion |
|------|---------|------------|
| `M-SYM-SYM-EQ` | `s₁ = s₂` | `s₁ ≈ s₂ ⊣ ε` |
| `M-SYM-SYM-NEQ` `[failure]` | `s₁ ≠ s₂` | no derivation of `s₁ ≈ s₂` |
| `M-VAR-RIGID` | `x` not bound in `θ`; `x ∉ fv(b)` (occurs check) | `x ≈ b ⊣ θ ∪ {x ↦ b}` |
| `M-RIGID-VAR` | symmetric | `b ≈ x ⊣ {x ↦ b}` |
| `M-VAR-VAR` | distinct vars `x`, `y` | `x ≈ y ⊣ {x ↦ y}` |
| `M-EXPR-EXPR-LEN-EQ` | matching child-by-child | see 4.2.1 |
| `M-EXPR-EXPR-LEN-DIFF` `[failure]` | different lengths | no derivation |
| `M-GND-GND-EQ` | grounded values byte-equal | `g₁ ≈ g₂ ⊣ ε` |
| `M-GND-GND-NEQ` `[failure]` | grounded values byte-distinct | no derivation |
| `M-GND-CUSTOM` | grounded type provides custom matcher | matcher-defined; see §18 |
| `M-WILDCARD` **(MTT)** | wildcard `_` or `_foo` | matches any `b`; produces `ε` (no binding) |
| `M-QUOTED-QUOTED` **(MTT)** | both quoted | recurse on inner atoms (`pattern.rs:171-174`) |
| `M-CONJUNCTION-CONJUNCTION` **(MTT)** | both conjunctions; same length | child-wise match (`pattern.rs:146-155`) |
| `M-SPANNED-TRANSPARENT` | `Spanned(v, _)` | `v ≈ b ⊣ θ` — unwrap implicitly via `MettaValue::view()`; not via a dedicated arm |
| `M-UNIT-EMPTY-SEXPR-CROSS` **(MTT)** | `Unit ↔ Empty atom ↔ empty SExpr` cross-symmetry | three reciprocal arms at `pattern.rs:108-131` |
| `M-ERROR-ERROR` **(MTT)** | `Error(p_msg, p_details) ≈ Error(v_msg, v_details)` | message must equal byte-wise; details match recursively (`pattern.rs:158-168`) |
| `M-QUOTE-FORM-TRANSPARENT` **(MTT)** | SExpr `(quote $x)` pattern matches `Quoted(v)` value | HE quote-form transparency (`pattern.rs:177-183`) |

### 4.2.1 Expression-expression matching

```
        a₀ ≈ b₀ ⊣ θ₀     a₁[θ₀] ≈ b₁[θ₀] ⊣ θ₁     …     aₙ[θ₀ ⊕ … ⊕ θₙ₋₁] ≈ bₙ[…] ⊣ θₙ
        ─────────────────────────────────────────────────────────────────────────────── (M-EXPR-EXPR-LEN-EQ)
                          (a₀ a₁ … aₙ) ≈ (b₀ b₁ … bₙ) ⊣ θ₀ ⊕ θ₁ ⊕ … ⊕ θₙ
```

(`⊕` is bindings merge; see §4.4.)

## 4.3 Occurs check [N]

When binding a variable `x` to atom `b`, the rule `M-VAR-RIGID` requires
`x ∉ fv(b)`. Without this check, infinite terms could be created.

**Implementation note:** MeTTaTron implements occurs-check at the
**unification path**, not the fast-path pattern-match. The actual
function is `occurs_in_generic` / `occurs_in_generic_pub` in
`src/backend/eval/bindings.rs:1181-1237`, invoked from
`bidirectional_unify_generic_impl` at `bindings.rs:1287` and
`src/backend/eval/trampoline/unification.rs:43`. The bytecode VM has an
`OccursCheck` opcode at `src/backend/bytecode/vm/mod.rs:2725`.

**`pattern_match_impl` (the fast-path rule applier) does NOT do an
occurs check** — see `src/backend/eval/pattern.rs:74-100`, which
directly inserts `bindings.insert(p, val)` without the `x ∉ fv(b)`
guard. Programs that rely on occurs-check correctness MUST use a path
that goes through unification (e.g., `(unify a b ok fail)`).

Earlier drafts cited `pattern.rs:occurs_check`. That function does not
exist; the occurs-check lives in `bindings.rs`.

## 4.4 Bindings, BindingsSet, and merge [N]

### 4.4.1 Bindings

A `Bindings` is a finite partial map from variable atoms to atoms.
Earlier drafts of this section gave a fictional `HashMap+Vec<var-eq>`
shape; the actual source uses a **`SmartBindings` enum** at
`src/backend/models/bindings.rs:41-49`:

```rust
pub enum SmartBindings {
    Empty,
    Single((&'static str, MettaValue)),
    Small(SmallVec<[(&'static str, MettaValue); 8]>),
}
```

Re-exported as `Bindings` at `src/backend/models/mod.rs:35`. The three
variants optimize for the common cases (no bindings / single binding /
≤8 bindings inline) before promoting to a heap allocation. There is **no
`var_eqs` field**; var-var equality assertions, where needed, are handled
via repeated insertion plus the chain-resolution path in
`space_match.rs`.

The unification path uses a parallel `GenericBindings<V>` enum at
`src/backend/models/generic_bindings.rs:95-101`, with the same
Empty/Single/Small shape but extended with a `ScopeId` per entry
(`generic_bindings.rs:42-58`) for scoped substitutions.

Two bindings are α-equivalent if they map the same domain to
α-equivalent atoms.

### 4.4.2 BindingsSet

A `BindingsSet` is a **multiset** of `Bindings`. Multiple successful matches
on the same query atom (e.g., from multiple rules with the same head) are
collected into a BindingsSet.

### 4.4.3 Merge

`θ₁ ⊕ θ₂ ⇒ Θ`: the merge of `θ₁` and `θ₂` yields a BindingsSet `Θ`.
The merge is **non-associative in cardinality** in the general case but
agrees as a multiset modulo α-equivalence. This spec follows metta-spec
§04.4.3's left-associative convention:

```
fold(θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ) = ((θ₁ ⊕ θ₂) ⊕ θ₃) ⊕ … ⊕ θₙ
```

Implementations MAY use any algorithm whose final BindingsSet is equal as
a multi-set modulo α to the left-associative fold.

## 4.5 Lazy bidirectional matching **(MTT, observationally equivalent)**

MeTTaTron's space-matching path uses a lazy-binding-aware bidirectional
algorithm that **does not materialize all intermediate bindings**. The
strategy is observationally equivalent to the substitution-style
algorithm specified above; the divergence is impl-only and not observable.

The implementation lives at `src/backend/eval/space_match.rs` —
`space_match_bidirectional_generic` and its supporting `try_bind` /
`resolve_chains` helpers. There is **no function literally named `sg1`**
in source; earlier drafts called this strategy "SG1" — that nickname is
spec-only and refers to the concept, not a source-side identifier.

- Source: `src/backend/eval/space_match.rs`,
  `src/backend/eval/pattern.rs`, `src/backend/eval/bindings.rs`.
- Mechanization: `mechanization/Matching.v` (with proof obligations
  for observation-equivalence).
- Conformance: tests in `M03-matching/` cross-check the lazy strategy
  against the reference substitution-style algorithm.

## 4.6 Custom matchers (grounded values) [I, future]

The HE convention of grounded values providing a custom matcher
(via `OpWrapper` / `GroundedAtom` traits) is **not implemented in
MeTTaTron at v1.0**. `pattern_match_impl` (`src/backend/eval/pattern.rs`)
uses byte-equality on grounded variants; values whose `MettaValueInner`
arms aren't matched fall through to the `_ => false` arm at `:185`.

Custom matchers may be added in future versions. For now, grounded
values that need richer matching semantics MUST be unwrapped before
matching, or the surrounding rule MUST use explicit `unify` to drive
matching through the bidirectional path.

## 4.7 Matching under quoting [N]

The `Quoted` variant (§3.4.1) creates a quoting context. Matching rules
within quoting:

- **Default (non-quoting context)**: `Quoted(a)` matches `Quoted(b)` iff
  `a` matches `b` (transparent through the wrapper); `Quoted(a)` does not
  match a non-quoted `b`.
- **Inside `(unquote …)` (within a quoting context)**: matching reverts to
  the default rules.

## 4.8 α-equivalence [N]

The α-equivalence judgment `a ≡α b` is defined inductively per metta-spec
§04.8.2. Two atoms with no free variables are α-equivalent iff structurally
equal modulo `Spanned` transparency.

## 4.11 Post-rebase: Prolog unification alignment **(canonical)** [N]

After the MeTTaTron-on-PeTTa re-base (App I §I.10, PHE-006), the matching judgment `a ≈ b ⊣ θ` aligns with **Prolog unification** rather than the asymmetric MeTTa custom-matcher dispatch retained for HE-compat.

### 4.11.1 Prolog unification rules

The matching judgment is now defined by the standard Robinson unification algorithm extended for MeTTa atoms:

```
                                           ───────────────────────────────────── (M-VAR-FRESH)
                                           Var(v, _) ≈ a ⊣ {v ↦ a}    if v ∉ fv(a) [no occurs-check at unify]

                                           ───────────────────────────────────── (M-VAR-SAME)
                                           Var(v, _) ≈ Var(v, _) ⊣ ∅

                                           Forall2 (≈ ⊣ θ_i) cs₁ cs₂    ⊕(θ_i) = θ
                                           ───────────────────────────────────── (M-EXPRESSION)
                                           Expression(cs₁) ≈ Expression(cs₂) ⊣ θ
```

The merge `θ₁ ⊕ θ₂` is standard substitution composition: `θ₁ ⊕ θ₂ = θ₁ ∘ θ₂` if compatible, else `fail`.

### 4.11.2 Occurs-check policy

Per `petta-specification/spec/15.2` and the SWI-Prolog default:

- **At unification time**: occurs-check is **OFF**. `Var(v) ≈ Expression([Var(v), ...])` succeeds with `{v ↦ Expression([Var(v), ...])}` (cyclic term).
- **Post-hoc**: cyclic terms are detected by `cyclic_term/1` and rejected at observation time. The §20 observation tuple normalizes cyclic terms via `cyclic_term` rejection.

This is the canonical policy. The HE-compat profile retains the pre-rebase strict-cyclic-rejection from §4.3.

### 4.11.3 Removal of left-side custom-matcher asymmetry

Pre-rebase MeTTa-HE matching exhibits **left-side custom-matcher dispatch asymmetry** (HE §4.1.1): the LHS grounded matcher fires first and may short-circuit before the RHS is examined, making `match(a, b) ≠ match(b, a)` observable.

Post-rebase, matching is **symmetric** (Prolog unification is symmetric). Pre-rebase asymmetric behavior is retained as feature-gated under `--feature he-compat`. The canonical profile MUST exhibit symmetric unification.

### 4.11.4 Variable renaming and freshness

Per `petta-specification/spec/15.2`, every clause invocation gets fresh variables. In MTT post-rebase:

- The SECK environment `E` extends with new variable cells for each clause invocation (`K-MM2-Query-Branch` push).
- Variables are renamed per `var_id` to ensure freshness; the renaming is observation-equivalent under α-equivalence (§4.8).
- Per `metta-specification/spec/E.9.1` (variable-ID exhaustion), the ID counter MUST be ≥ 64-bit and abort or widen on saturation.

### 4.11.5 Mechanization handoff

The post-rebase matching judgment is mechanized via:

- `mechanization/Atoms.v::alpha_equiv` — α-equivalence relation used for modulo-α observation.
- `mechanization/PeTTaDivergences.v::PHE_006_post_pt_mtt` — classifies PHE-006 (`chain`/`let` Prolog unification) as `C_same` post-rebase.

## 4.9 Cross-references

- §03 Atoms.
- §07 Interpreter (`unify` invokes matching).
- §11 Stdlib (`match`, `case`, `unify`).
- §06.12 Post-rebase SECK reinterpretation (canonical kontinuation variants for matching).
- App I §I.10 (post-rebase reclassifications, including matching rows).
- App I MTT-HE-002 (matching `Error` is α-equivalence-classed normally; the
  Error meta-type is the divergence, not the matching).

## 4.10 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/pattern.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/bindings.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/alpha_equiv.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/freshening.rs`
