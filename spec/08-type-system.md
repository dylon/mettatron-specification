# §08 — Type System

This chapter specifies MeTTaTron's **assertion-based** type system. Unlike
metta-spec §08's bidirectional/dependent system, MeTTaTron's type system is
**narrower** — multi-type per atom, arrow types with fixpoint, but
NOT bidirectional, NOT dependent.

The narrowing is **normative** for MeTTaTron and is classified
`mettatron-semantic-restriction` for HE comparison; App I MTT-HE-T1.

## 8.1 Type assertions [N]

Type membership is asserted via the `:` operator at the atom level:

```
(: atom T)
```

Multiple assertions for the same atom are permitted; the atom carries
**multiple types** simultaneously (a Cartesian product, not a union).

Subtype assertions use `:<`:

```
(:< Sub Super)
```

## 8.2 Type synthesis [N]

The synthesis judgment `Σ ⊢ a ⇒ T` reads as: "in space `Σ`, atom `a` has
type `T`". The actual implementation is `infer_types_generic_inner` at
`src/backend/eval/types.rs:50-260`. Per atom kind:

| Atom kind | Synthesis rule (actual) | Source line |
|-----------|--------------------------|-------------|
| Symbol `s` | Look up `(: s T)` in Σ via `env.get_types_generic(name)`; if empty, return `%Undefined%`. Transitive supertype closure applied. | `:115-134`, `type_system.rs:65-95` |
| Variable `x` | Synthesizes `Type($name)` — i.e., a `MettaValueInner::Type(Atom("$name"))` wrapper, NOT the bare `%Undefined%` symbol. (Earlier drafts said `%Undefined%` — that's incorrect.) | `:117-120` |
| Grounded `Bool` | `Bool` | `:65-69` |
| Grounded `Long` / `Float` | `Number` (no Long/Float specialization at the type-synthesis layer) | `:70-74` |
| Grounded `String` | `String` | `:75-79` |
| Grounded `Type(_)` | `Type` | `:85-89` |
| Expression `(h a₁ … aₙ)` | If `h` has arrow type `(-> T₁ … Tₙ R)` and each `aᵢ ⇒ Tᵢ` matches, return `R` (with type-variable freshening to avoid cross-arrow contamination) | `:135-235`, `infer_types_sexpr_body` at `:293+` |
| Quoted `(quote a)` | **`Expression`** (NOT `Atom` as earlier drafts claimed) | `:249-253` |
| `Spanned(_, _)` | recurses on stripped inner | `:254-259` |

There is **no `type_()` method** on grounded atoms; type lookup is
purely by `MettaValueInner` variant pattern matching in
`infer_types_generic_inner`.

Multiple types per atom are returned as a multi-set (synthesized via
`get-type` returning all matches).

## 8.3 Arrow types [N]

```
(-> T₁ T₂ … Tₙ R)
```

denotes a function from `(T₁ × T₂ × … × Tₙ)` to `R`. Arrow types may be
nested (`(-> A (-> B C))`) but MeTTaTron does **not** automatically curry;
explicit grouping is required.

## 8.4 `%Undefined%` and meta-types [N]

`%Undefined%` is the **top type**: every atom is `: %Undefined%`. The
meta-types `Atom`, `Symbol`, `Variable`, `Expression`, `Grounded` form a
disjoint partition; `%Undefined%` is above them all.

Special types:

- `Bool`, `Number`, `String`, `Unit` — concrete grounded types.
- `Type` — the kind of types.
- `SpaceType` — the type of space handles.
- `StateMonad` — type constructor `(StateMonad T)`.
- `MemoHandle` **(MTT)** — the type of memo handles.
- `Conjunction` **(MTT)** — meta-type of conjunctions.
- `Empty` **(MTT-Δ)** — meta-type returned by `(get-metatype Empty)`.
- `Error` **(MTT-Δ)** — meta-type returned for `Error(...)` per Ext-2.
- `Undefined` **(MTT-Δ)** — returned by `(get-metatype ())` per Ext-1.

## 8.5 Subtyping [N]

The subtype relation `Σ ⊢ T₁ <: T₂` is reflexive and transitive.
Sub-typings are introduced by `:<` assertions and are tracked in the
space's `subtypes` HashMap. The implementation is `is_subtype_of` at
`src/backend/environment/type_system.rs:248-253` plus BFS via
`get_all_supertypes` at `:214-243`.

```
                              ─────────── (T-SUB-REFL)
                              T <: T

                              T₁ <: T₂      T₂ <: T₃
                              ───────────────────── (T-SUB-TRANS)
                              T₁ <: T₃
```

**T-SUB-TOP and T-SUB-ARROW** were specified in earlier drafts but are
**not implemented** at v1.0:

- **T-SUB-TOP** (`T <: %Undefined%` for all T): there is no hardcoded
  rule making every type a subtype of `%Undefined%`. `%Undefined%` is
  used as a "no type information" fallback at `eval/types.rs:124-132`,
  but `is_subtype_of("Foo", "%Undefined%")` returns true only if a user-
  declared `(:< Foo %Undefined%)` chain exists.
- **T-SUB-ARROW** (contravariant args, covariant result): no arrow-
  subtype rule. Arrow types are matched structurally via
  `match_types_with_bindings`; there is no variance-aware comparison.

Both rules are **aspirational** at v1.0; conforming MeTTaTron
implementations MUST eventually implement them. Until then, programs
that rely on T-SUB-TOP / T-SUB-ARROW will need explicit `:<` assertions.

## 8.6 Type matching [N]

Type matching `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ` extends the basic match judgment (§04)
with type-specific rules:

- `match-types` — performs type matching with type-specific α-equivalence.
- `match-type-or` — disjunction over type alternatives.

## 8.7 Type fixpoint **(MTT)**

After every top-level eval, MeTTaTron runs a **type fixpoint pass** that
re-evaluates arrow-type assertions in the presence of newly-added rules
(`type_fixpoint.rs`). The fixpoint converges in finite iterations because
the type-assertion graph is well-founded.

This is observable when rules added during evaluation introduce new arrow
type constraints. App I MTT-HE-017.

## 8.8 `get-type` semantics [N]

`(get-type a)` returns the multi-set of types `T` such that `Σ ⊢ a ⇒ T`.
For an atom with no explicit assertion, `get-type` returns `%Undefined%`.

The actual results for grounded atoms (per `infer_types_generic_inner`
at `src/backend/eval/types.rs:65-260`):

| Grounded variant | `get-type` result (actual) | Source line |
|------------------|------------------------------|-------------|
| `Bool(_)` | `Bool` | `:65-69` |
| `Long(_)` | `Number` (no `Long` specialization) | `:70-74` |
| `Float(_)` | `Number` (no `Float` specialization) | `:70-74` |
| `String(_)` | `String` | `:75-79` |
| `Type(_)` | `Type` | `:85-89` |
| `Space(_)` | **`Space`** (NOT `SpaceType` as earlier drafts claimed) | (catch-arm; verify at v1.1) |
| `State(_)` | **`State`** (NOT `(StateMonad T)` — no type parameterization) | (catch-arm) |
| `Memo(_)` **(MTT)** | **`Memo`** (NOT `MemoHandle`) | (catch-arm) |
| `Error(_, _)` | **`Error`** (NOT `ErrorType`) | (catch-arm) |
| `Conjunction(_)` **(MTT)** | type of last goal, or `Expression` if empty | `:237-247` |
| `Quoted(_)` **(MTT)** | **`Expression`** (NOT `Atom`) | `:249-253` |
| `Unit` | **`Expression`** (NOT `()` unit type) | (catch-arm) |
| `Empty` **(MTT)** | `Empty` | (verified) |
| `Spanned(_, _)` | recurses on stripped inner | `:254-259` |

Earlier drafts of this table had several wrong rows. The corrections
above match actual source. Future spec revisions MAY tighten — e.g., to
expose `Long/Float` specializations or `(StateMonad T)` parametrization —
but the v1.0 normative contract is what the source actually returns.

## 8.9 `validate-atom` and `type-cast` [N]

- `(validate-atom a)` — check that `a` is well-typed; produces a Bool.
- `(type-cast a T)` — coerce `a` to type `T`; returns `(Error a (BadType …))`
  on failure.

## 8.10 `is-function` [N]

`(is-function a)` returns `True` iff `a` has an arrow type at the head, else
`False`.

## 8.13 Post-rebase: Prolog-predicate type system **(canonical)** [N]

After the MeTTaTron-on-PeTTa re-base (App I §I.10, PHE-008), the type system aligns with PeTTa's **Prolog-predicate model**: type facts are ordinary `(:, T, Type)` space atoms, `get-type` is an MM2 query, and dispatch is "smart dispatch" per `petta-specification/spec/07.4`. The HE-aligned bidirectional `⇒/⇐` system from §8.1–§8.6 is retained as feature-gated under `--feature he-compat`.

### 8.13.1 Type facts as space atoms

Type assertions are written as ordinary atoms in the canonical atomspace. Per `petta-specification/spec/07.1`, the type-fact representation is a Prolog clause head `:(T, Type)` registered in the dynamic database. In MTT post-rebase, this maps to MORK transactions on the type-fact space; `get-type` is an MM2 query yielding all bindings of `Type`.

### 8.13.2 `get-type` semantics (post-rebase)

```
get-type(t) ≡ multi-set { Type | (: t Type) ∈ type-fact space }
```

Implementation: an MM2 query of the form `match('&type-space, [':', t, $T], $T, _)` against the canonical type-fact atomspace.

If no type fact matches, `get-type` returns the empty multi-set per PHE-008. Per `metta-specification/spec/E.9.2 (P)`, HE has a known bug where it returns the symbol `Empty` instead; canonical (post-rebase) MTT MUST return the empty list.

### 8.13.3 Smart dispatch

Per `petta-specification/spec/07.4`, smart dispatch determines candidate clause heads by querying the type-fact space:

```
smart-dispatch(f, args) ≡
  candidates ← get-type-of-fn(f)
  for each candidate clause head h:
    if Forall2 (compatible-type) (arg-types args) (param-types h):
      yield h
```

The dispatch is **non-deterministic**: multiple candidates may match, and the SECK kontinuation `K-MM2-Query-Branch` enumerates them.

### 8.13.4 `%Undefined%` post-rebase

Per `petta-specification/spec/07.2`, `%Undefined%` becomes the **variable-candidate-success type**: a variable not yet bound to a concrete type is `%Undefined%` and matches any candidate during smart dispatch. This differs from HE's `%Undefined%` which is the canonical-top type.

```
match-types(%Undefined%, T) = success with no constraint
match-types(T, %Undefined%) = success with no constraint
match-types(T1, T2) where T1 ≠ %Undefined% ≠ T2 = HE-bidirectional matching (retained from §8.6)
```

The third clause is the only place HE-bidirectional matching is preserved canonically; the variable-candidate-success behavior is the new normative variant.

### 8.13.5 Type-fixpoint (MTT-HE-017) moves to HE-compat

The post-eval type-fixpoint pass from §8.7 (MTT-HE-017) is **removed from canonical** and retained only under `--feature he-compat`. Per App I §I.10.1, this row reclassifies from `C_mettatron_semantic_extension` (pre-rebase) to `C_feature_gated` (post-rebase).

### 8.13.6 Bidirectional rules retained as feature

The `SYNTH-*`, `CHECK-*`, `TMATCH-*` rule families from §8.2, §8.5, §8.6 are retained under `--feature he-compat`. The canonical profile uses smart-dispatch instead.

### 8.13.7 Mechanization handoff

- `mechanization/PeTTaDivergences.v::PHE_008_post_pt_mtt` — classifies PHE-008 (Prolog-predicate types) as `C_same` post-rebase.
- `mechanization/HEDivergences.v::MTT_HE_T1_class` — classifies MTT-HE-T1 (assertion-based types) as `C_mettatron_semantic_restriction`.
- `mechanization/HEDivergences.v::MTT_HE_017_post` — classifies type-fixpoint as `C_feature_gated` post-rebase.

## 8.11 Cross-references

- §03 Atoms.
- §07 Interpreter (type-check hooks).
- §13 Stdlib atoms (`get-type`, `get-metatype`).
- §18 FFI (grounded atom type contract).
- §06.12 Post-rebase SECK reinterpretation.
- §05.9a MM2 substrate.
- App I §I.10 (post-rebase reclassifications).
- App I MTT-HE-T1 (narrower than HE), MTT-HE-001 (Ext-1), MTT-HE-002 (Ext-2),
  MTT-HE-017 (type fixpoint).

## 8.12 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/types.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/type_fixpoint.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/reference/METTA_TYPE_SYSTEM_REFERENCE.md`
