# §06 — Kernel Semantics: SECK Small-Step SOS ★

This chapter is the formal heart of the MeTTaTron specification. It defines
the **SECK abstract machine** — MeTTaTron's structural operational semantics
for the kernel evaluator — and gives the per-rule small-step transitions.

The SECK machine differs from `metta-specification/spec/06-kernel-semantics.md`'s
HE plan-machine (`⟨P, F, Σ⟩`) but is observationally adequate (Theorem D.1,
mechanized in `mechanization/SeckAdequacy.v`). This chapter provides the
canonical MeTTaTron kernel; bisim with HE is established at §20.

## 6.1 SECK configuration [N]

A SECK configuration is logically a tuple `⟨S, E, C, K, Σ⟩`:

| Component | Meaning | Source representation |
|-----------|---------|------------------------|
| `S` | Operand stack — a LIFO sequence of intermediate `MettaValue`s | top-level field `operand_stack` (`cesk/state.rs:67-100`) |
| `E` | Environment — variable bindings with scope-frame metadata | **distributed**: each `WorkItem::Eval` (`eval/trampoline/types.rs:124`) and `Continuation::*` carries an `env: SharedEnv` (CoW via `Arc`); there is no top-level `E` field |
| `C` | Control work-stack — pending atoms to evaluate (LIFO) | top-level field `work_stack: Vec<WorkItem>` |
| `K` | Kontinuation stack — saved return-frame contexts (LIFO) | top-level field `continuations: Vec<Continuation>` |
| `Σ` | Atomspace — the active space registry, including `&self` | **NOT a state field**: lives in the external `EvalContext` / `Store` parameter passed to step functions |

The actual `SeckState` struct (`cesk/state.rs:67-100`) also carries
**five fields not mentioned in the logical tuple**, all internal /
non-observable per §20.2:

- `root_set: RootSet<MettaValue>` — GC root set.
- `gc_counter: u16` — GC safepoint counter (every 4096 steps).
- `eval_count: u64` — diagnostics counter.
- `final_result: Option<EvalResult>` — termination signal.

The initial configuration for evaluating atom `a` in space `Σ₀` is:

```
⟨ ε, E₀, [a], [Done], Σ₀ ⟩
```

where `E₀` is the empty environment and `Done` is the bottom kontinuation
(actual variant name is `Continuation::Done`, `types.rs:189`; pushed at
`state.rs:123`).

A configuration is **terminal** iff `C = ε` and `K = [Done]`. The
**finished list** at termination is `S` (the operand stack), reversed if
necessary to recover insertion order.

Reference: `src/backend/eval/cesk/state.rs:67-100` (struct definition;
note the comment at `:62-64` explaining E's distribution).

## 6.2 SECK transition relation [N]

The transition relation `→` is a small-step relation on configurations:

```
⟨S, E, C, K, Σ⟩  →  ⟨S', E', C', K', Σ'⟩
```

Multi-step transition `⇒*` is the reflexive transitive closure. The
**observation function** `obs : Conf → O` extracts the observation tuple
(§20.1) at termination.

## 6.3 Kontinuation frames [N]

A kontinuation frame `κ ∈ K` is a variant of the `Continuation` enum
(`eval/trampoline/types.rs:185-1745`). The enum has **66 variants**
(`Done` + 65 `Process*`/`Collect*`/`Memoize*`/`Complete*`; counted via
`grep -cE '^    [A-Z][a-zA-Z]+' over the enum body) as of source
revision `mettatron-spec-1.0.0-draft`. The notation `⟦…⟧` used in this
spec is a **logical abstraction** over groups of related variants;
several spec frames map to multiple source variants:

| Spec frame | Source variant(s) | Notes |
|------------|---------------------|-------|
| `⟦halt⟧` (terminal sentinel) | `Done` | bottom kontinuation |
| `⟦atom \| bindings \| handler⟧` (generic) | (logical only) | catch-all framing for §06 prose |
| `⟦chain-cont($v, body, E')⟧` | `ProcessChainExpr`, `ProcessChainBody` (2 variants) | source splits initiator and resumer |
| `⟦unify-cont(b, ok, fail, E')⟧` | `ProcessUnifyPattern1`, `ProcessUnifyPattern1Iter`, `ProcessUnifyPattern2`, `ProcessUnifyBodies` (4 variants) | source handles nondet unification with binding propagation |
| `⟦function-cont(E')⟧` | `ProcessFunction` | also tracks `iteration_count` for fixpoint loops |
| `⟦collapse-cont(acc)⟧` | `ProcessCollapse`, `ProcessCollapseBind`, `ProcessCollapseEvalResults` (3 variants) | source splits the collection pipeline |
| (no dedicated `⟦superpose-cont⟧`) | superposition is realized via Cartesian iterators `ProcessCombinations` (`types.rs:328`) and `ProcessCombinationsBound` (`:344`); not a separate frame | the spec's `⟦superpose-cont⟧` notation is a logical abstraction only |
| `⟦match-cont(template, results, E')⟧` | `ProcessMatchSpace`, `ProcessMatchTemplates` (2 variants) | |
| `⟦case-cont(branches, E')⟧` | `ProcessCaseAtom`, `ProcessCaseMultiResults`, `ProcessCaseEvalScrutineeResults` (3 variants) | |
| (no dedicated `⟦cons-cont⟧`) | cons-atom / decons-atom are handled inline by `set_ops.rs` / `list_ops/ops.rs` via standard S-expr evaluation; no dedicated continuation | the spec's `⟦cons-cont⟧` notation is a logical abstraction only |

The kontinuation stack is the SECK analogue of HE's plan stack. The
adequacy theorem (D.1) maps SECK kontinuation frames to HE plan elements.

For the full enumeration of all 66 variants, see
`eval/trampoline/types.rs:185-1745` (grep `^    [A-Z]` over the
`Continuation` enum span).

## 6.4 SECK rules: atom-kind dispatch [N]

```
                                                    s ∈ Symbol
                                          ─────────────────────────────── (SECK-EVAL-SYM)
                                          ⟨S, E, [s | C], K, Σ⟩
                                            → ⟨s :: S, E, C, K, Σ⟩

                                                    x ∈ Variable, x ∈ dom(E)
                                          ─────────────────────────────── (SECK-EVAL-VAR-BOUND)
                                          ⟨S, E, [x | C], K, Σ⟩
                                            → ⟨E(x) :: S, E, C, K, Σ⟩

                                                    x ∈ Variable, x ∉ dom(E)
                                          ─────────────────────────────── (SECK-EVAL-VAR-FREE)
                                          ⟨S, E, [x | C], K, Σ⟩
                                            → ⟨x :: S, E, C, K, Σ⟩

                                                    g ∈ Grounded
                                          ─────────────────────────────── (SECK-EVAL-GROUNDED)
                                          ⟨S, E, [g | C], K, Σ⟩
                                            → ⟨g :: S, E, C, K, Σ⟩
```

Symbols, free variables, and grounded values are **values** that move
directly to the operand stack. Bound variables resolve via the environment.

### 6.4.1 Expression dispatch

```
                                                    (h c₁ … cₙ) is an expression atom
                                          ─────────────────────────────── (SECK-EVAL-EXPR)
                                          ⟨S, E, [(h c₁ … cₙ) | C], K, Σ⟩
                                            → dispatch_head(h, c₁, …, cₙ, S, E, C, K, Σ)
```

`dispatch_head` is defined per-head in §6.5 (kernel forms) and §07 (extended
kernel + interpreter elaboration).

## 6.5 Kernel forms — formal SOS [N]

The kernel recognizes the same form set as HE: `eval`, `evalc`, `chain`,
`unify`, `cons-atom`, `decons-atom`, `function`, `return`, `collapse-bind`,
`superpose-bind`, `metta`, `call-native`, `context-space`. This section
gives the SOS rules for each.

### 6.5.1 `eval` — single-step reduction

```
                                          (head, args) ∈ matchable rules in Σ
                                      ────────────────────────────────────────── (SECK-EVAL-MATCH)
                                      ⟨S, E, [(eval (head args)) | C], K, Σ⟩
                                        → ⟨S, E, [θ · body | C], K, Σ⟩

                                          (head, args) ∉ matchable rules in Σ
                                      ────────────────────────────────────────── (SECK-EVAL-NORED)
                                      ⟨S, E, [(eval (head args)) | C], K, Σ⟩
                                        → ⟨NotReducible :: S, E, C, K, Σ⟩
```

Where `θ · body` is the body of a matching `=`-rule with bindings `θ` from
the head match, and the lookup is non-deterministic over the matchable rule
set (multiple matches yield multiple branches; see §06.6 for the
non-determinism handling).

### 6.5.2 `chain`

```
                                                    fresh $v not in fv(body)
                                          ──────────────────────────────────────── (SECK-CHAIN-START)
                                          ⟨S, E, [(chain expr $v body) | C], K, Σ⟩
                                            → ⟨S, E, [expr | C], ⟦chain-cont($v, body, E)⟧ :: K, Σ⟩

                                                    K = ⟦chain-cont($v, body, E')⟧ :: K'
                                          ──────────────────────────────────────── (SECK-CHAIN-RESUME)
                                          ⟨v :: S, E, C, ⟦chain-cont($v, body, E')⟧ :: K', Σ⟩
                                            → ⟨S, E'[$v ↦ v], [body | C], K', Σ⟩
```

### 6.5.3 `unify`

```
                                                    a ≈ b ⊣ θ
                                          ──────────────────────────────────────── (SECK-UNIFY-MATCH)
                                          ⟨S, E, [(unify a b ok fail) | C], K, Σ⟩
                                            → ⟨S, E ⊕ θ, [ok | C], K, Σ⟩

                                                    a ≉ b
                                          ──────────────────────────────────────── (SECK-UNIFY-NOMATCH)
                                          ⟨S, E, [(unify a b ok fail) | C], K, Σ⟩
                                            → ⟨S, E, [fail | C], K, Σ⟩
```

### 6.5.4 `cons-atom` / `decons-atom`

```
                                          ──────────────────────────────────────── (SECK-CONS)
                                          ⟨S, E, [(cons-atom h tail) | C], K, Σ⟩
                                            → ⟨S, E, [eval h | eval tail | … emit (cons …) ], K, Σ⟩

                                          (Pseudo-rule: actual implementation chains
                                           the evaluation of h and tail, then constructs
                                           the cons. See cesk/reductions.rs.)

                                          ──────────────────────────────────────── (SECK-DECONS)
                                          ⟨S, E, [(decons-atom (h c₁ … cₙ)) | C], K, Σ⟩
                                            → ⟨(h, (c₁ … cₙ)) :: S, E, C, K, Σ⟩
```

### 6.5.5 `function` / `return`

```
                                          ──────────────────────────────────────── (SECK-FUNCTION)
                                          ⟨S, E, [(function body) | C], K, Σ⟩
                                            → ⟨S, E, [body | C], ⟦function-cont(E)⟧ :: K, Σ⟩

                                          K = ⟦function-cont(E')⟧ :: K'
                                          ──────────────────────────────────────── (SECK-RETURN)
                                          ⟨S, E, [(return v) | C], ⟦function-cont(E')⟧ :: K', Σ⟩
                                            → ⟨v :: S, E', C, K', Σ⟩

                                          (Body evaluates without producing (return v):
                                          stuck ⇒ NoReturn error. See SECK-FUNCTION-NO-RETURN.)
```

### 6.5.6 `collapse-bind` / `superpose-bind`

These rules implement non-determinism collection; see §06.6.

### 6.5.7 `metta`

```
                                          ──────────────────────────────────────── (SECK-METTA)
                                          ⟨S, E, [(metta atom T Σ_arg) | C], K, Σ⟩
                                            → spawn-top-level-eval(atom, T, Σ_arg, S, E, C, K, Σ)
```

The `metta` form is the top-level interpreter entry; see §07 for the
elaboration into the per-form rules above.

## 6.6 Non-determinism [N]

Non-determinism in MeTTaTron arises from:

1. Multiple matching rules (§06.5.1 SECK-EVAL-MATCH may yield k results).
2. The `superpose` form (§11.x).
3. `chain`-of-non-deterministic (which produces the Cartesian product over
   the work-list).

The kernel's non-determinism is captured as a **set of result configurations**:
a single SECK transition step `→` may produce `{C₁', C₂', …, Cₖ'}`. The
implementation flattens this via the operand stack and the
`collapse-bind` / `superpose-bind` continuation pair:

```
                                          eval (head, args) yields BindingsSet Θ = { θ₁, …, θₖ }
                                          bodies = { θᵢ · body \mid θᵢ ∈ Θ }
                                          ──────────────────────────────────────── (SECK-EVAL-MATCH-MULTI)
                                          ⟨S, E, [(eval (head args)) | C], K, Σ⟩
                                            → ⟨S, E, [(superpose-bind bodies) | C], K, Σ⟩
```

`(superpose-bind bodies)` then iterates the alternatives via the
continuation stack, producing one result per alternative onto `S`.

### 6.6.1 Empty-sentinel branch annihilation **(MTT-Δ Ext-3)**

```
                                          op ∈ {+, -, *, /, %, <, <=, >, >=, ==, !=, min, max, /safe, clamp}
                                          some aᵢ = Empty
                                          ──────────────────────────────────────── (SECK-EVAL-EMPTY-ARITH)
                                          ⟨S, E, [(op a₁ … aₙ) | C], K, Σ⟩
                                            → ⟨Empty :: S, E, C, K, Σ⟩
```

This rule **annihilates the branch**: any grounded arithmetic/comparison op
with an `Empty` argument produces `Empty`. HE has no equivalent rule and
raises `IncorrectArgument`. See App I MTT-HE-003.

### 6.6.2 Cartesian-product over non-deterministic args **(MTT-Δ Ext-6)**

```
                                          op ∈ arithmetic/comparison ops
                                          aᵢ are evaluated to BindingsSet Θᵢ ≠ ε
                                          (Θ₁ × … × Θₙ) is the Cartesian product
                                          ──────────────────────────────────────── (SECK-EVAL-CARTESIAN)
                                          ⟨S, E, [(op a₁ … aₙ) | C], K, Σ⟩
                                            → ⟨S, E, [(superpose-bind {(op θ₁(a₁) … θₙ(aₙ)) \mid (θ₁,…,θₙ) ∈ Θ₁×…×Θₙ}) | C], K, Σ⟩
```

This rule **deduplicates work** by unfolding non-deterministic args into
a flat superpose at the SECK level. HE leaves Cartesian unfolding as
caller responsibility (via `chain`). See App I MTT-HE-006.

## 6.7 Tier-equivalence preservation [N]

For every rule above, the rule MUST hold at every tier `Λ ∈ {T0, T1, T2, T3}`
in the sense that user-visible observation is identical:

```
∀ rule R, ∀ Λ ∈ {T0, T1, T2, T3}.
  apply_at_tier(R, Λ) yields config C' such that
  obs(C') = obs(apply_at_T0(R))
```

Tier-divergent partial JIT support (Ext-3/5/6 not yet ported to T2/T3) is
permitted ONLY because tiers transparently demote to T0 (§24.5). This is the
**R.5 obligation** of the bisim framework (§20).

## 6.8 Kontinuation overflow [N]

If `|K|` grows beyond a configured `max-stack-depth` pragma, the rule
SECK-OVERFLOW fires:

```
                                          |K| > max_stack_depth
                                          ──────────────────────────────────────── (SECK-OVERFLOW)
                                          ⟨S, E, [a | C], K, Σ⟩
                                            → ⟨(Error a StackOverflow) :: S, E, ε, [⟦halt⟧], Σ⟩
```

The error is observable per §07.x; the run-tuple's `error_multi_set`
contains the overflow.

## 6.9 Adequacy with HE plan-machine [N]

**Theorem D.1 (SECK adequacy).** For every program `P`, the SECK run yields
the same observation tuple as the HE plan-machine run:

```
seck_run(P) ≅_obs he_plan_run(P)
```

Proof sketch: by simulation between SECK kontinuations and HE plan elements
(`mechanization/SeckAdequacy.v`). The simulation map `τ_HE` is given in
§20.6.5; it lifts SECK frames to HE plan tails, projecting `S` onto HE's
finished list `F`.

The full proof is mechanized in Rocq parametric over a `respecting_run` predicate (no axioms; the host-side HE-plan well-foundedness is carried as a hypothesis, discharged constructively for the worked example in `Examples/MettaTronMini.v`).

## 6.12 Post-rebase SECK reinterpretation **(canonical)** [N]

After the MeTTaTron-on-PeTTa re-base (App I §I.10, `docs/specification/05-rebase-rationale.md`), the SECK abstract machine is preserved as the small-step reduction substrate, but the **meaning** of several primitives shifts to align with PeTTa's translation-rule semantics. This section enumerates the post-rebase changes; the historical (HE-aligned) semantics is retained as the `he-compat` profile (App I §I.10.1).

### 6.12.1 New kontinuation variants

The post-rebase SECK kontinuation enum gains the following variants:

| Variant | Purpose | PT source |
|---|---|---|
| `K-Drop` | Replaces HE `Empty`/`NotReducible` injection on branch failure (PHE-003). Pops to nearest `K-Superpose`/`K-Case`/type-dispatch frame. | `petta-specification/spec/04`, `spec/15.3` |
| `K-Cut-Barrier` | Defines cut scope per WAM choice-point semantics; bounded to the syntactically containing goal/clause. Cut commits choice points within barrier. | `petta-specification/spec/15.3` (cut goal/clause-context table) |
| `K-NegAsFailure` | Realizes `\+ G` Prolog negation-as-failure: succeeds iff inner MM2 query has no solution. | `petta-specification/spec/15.3` |
| `K-Catch-PT` | Realizes `catch/throw` with `(Error Type Ctx)` shape per PHE-009. Captures catcher pattern + recovery; `throw` triggers kontinuation pop. | `petta-specification/spec/12.9`, PHE-009 |
| `K-MM2-Query-Branch` | Replaces SLD branching: enumerates MM2 query result set, pushing one branch per solution. Backtracking on `K-Drop` triggers the next solution. | `spec/05-spaces.md §5.9a` |

Per App I §I.10, several pre-rebase HE-only kontinuation variants move to feature-gated under `--feature he-compat`:

| Pre-rebase variant | Disposition |
|---|---|
| `K-Empty-Propagate` (Ext-3 Empty annihilation) | Feature-gated (HE-compat) |
| `K-Cartesian-Outer` (Ext-6 Cartesian over nondet) | Feature-gated (HE-compat); canonical uses disjunction translation |
| `K-Type-Fixpoint` (post-eval fixpoint per MTT-HE-017) | Feature-gated (HE-compat) |

### 6.12.2 New SECK rules

The post-rebase SECK rules are added in this section; HE-aligned rules in §6.6.1, §6.6.2 remain valid under HE-compat.

**SECK-EVAL-DROP** — branch failure on Empty (PHE-003):

```
                                                    σ.S = (EmptyAtom :: _)
                                          ─────────────────────────────────────────── (SECK-EVAL-DROP)
                                          ⟨S, E, C, K, Σ⟩ → drop_to_branch(K, Σ)
```

Where `drop_to_branch(K, Σ)` pops the kontinuation stack until reaching the nearest `K-Superpose`/`K-Case`/`K-MM2-Query-Branch` frame, where it pops once more (consuming this branch). If no such frame exists, the configuration becomes `⟨[], E, [], halt, Σ⟩` (no result, drops the whole computation).

**SECK-EVAL-MM2-QUERY** — MM2 query branching:

```
                                          query_target(c) = (pat, space)
                                          MM2.query(space, pat) = [θ_1, ..., θ_n]
                                          ──────────────────────────────────────────── (SECK-EVAL-MM2-QUERY)
                                          ⟨S, E, c::C, K, Σ⟩ →
                                          ⟨S, E ⊕ θ_1, body(c)::C,
                                            K-MM2-Query-Branch([θ_2, ..., θ_n])::K, Σ⟩
```

The kontinuation `K-MM2-Query-Branch([θ_2, ..., θ_n])` carries the remaining solutions. On `SECK-EVAL-DROP` reaching this frame, the next solution `θ_2` is consumed and execution restarts from `body(c)` with `E ⊕ θ_2`.

**SECK-EVAL-CUT-BARRIER** — cut scope:

```
                                          c = (cut)
                                          ─────────────────────────────────────────── (SECK-EVAL-CUT-BARRIER)
                                          ⟨S, E, c::C, K, Σ⟩ →
                                          ⟨S, E, C, commit_to_barrier(K), Σ⟩
```

Where `commit_to_barrier(K)` pops the kontinuation stack until reaching the nearest `K-Cut-Barrier` frame, discarding all `K-MM2-Query-Branch` and `K-Superpose` frames in between. This realizes Prolog `!` per `petta-specification/spec/15.3`.

**Important**: cut commits across `superpose`, `case`, and type-dispatch disjunctions. The cut-free fragment is the canonical bisim domain in v1.0; cut-bisim is a follow-up theorem. See `mechanization/PeTTaDivergences.v` and plan §C.13.

**SECK-EVAL-NEG-AS-FAILURE** — `\+ G`:

```
                                          c = (\+ G)
                                          ⟨S, E, [G], K-NegAsFailure(C, K)::K, Σ⟩ → ⟨S', E', [], _, Σ'⟩
                                          ──────────────────────────────────────────── (SECK-EVAL-NEG-AS-FAILURE)
                                          if S' = []: ⟨S, E, C, K, Σ⟩  (G failed: \+G succeeds)
                                          else:       drop_to_branch(K-NegAsFailure-fail, Σ')
```

**SECK-EVAL-CATCH** — `(catch G C R)`:

```
                                          c = (catch G C R)
                                          ─────────────────────────────────────────── (SECK-EVAL-CATCH)
                                          ⟨S, E, c::C', K, Σ⟩ →
                                          ⟨S, E, [G],
                                            K-Catch-PT(catcher=C, recovery=R, rest=C', E)::K, Σ⟩
```

On `throw(E)` from within `G`, the kontinuation `K-Catch-PT` is found and the recovery branch is taken with `θ` from unifying `E` against `catcher`. Per PHE-009, the error shape is `(Error Type Ctx)` for `error(Type, Ctx)` shape and `(Error Exception)` otherwise.

### 6.12.3 Removed from canonical

The following SECK rules are **removed** from canonical (post-rebase) but retained under `--feature he-compat`:

- **SECK-EVAL-EMPTY-ARITH** (§06.6.1) — Empty-sentinel branch annihilation. Replaced by `SECK-EVAL-DROP` for canonical.
- **SECK-EVAL-CARTESIAN** (§06.6.2) — Cartesian-product over non-deterministic args. Replaced by translation to `(superpose ...)` followed by `SECK-EVAL-MM2-QUERY` for canonical.

Both retain their pre-rebase normative force under `--feature he-compat`. The HE-compat profile MUST exhibit them; the canonical profile MUST NOT (App I §I.10 row reclassification).

### 6.12.4 Cross-reference to Atom semantics

The `EmptyAtom` value remains in the atom domain (`Atoms.v::atom::EmptyAtom`) for HE-compat use and for residual HE-style stdlib code. Under canonical, the atom is **inert**: it has no special evaluation semantics. SECK rules that previously matched `EmptyAtom` and triggered `SECK-EVAL-EMPTY-ARITH` now fall through to standard application, where the operator's grounded function (e.g., `+`) treats `EmptyAtom` as a value and produces a Prolog-style branch failure via `SECK-EVAL-DROP`.

### 6.12.5 Mechanization handoff

The post-rebase SECK rules connect to the mechanization at:

- `mechanization/Bisimilarity.v` — `bisim_PT` is parametric on a `run` function; the post-rebase SECK realization supplies that `run`.
- `mechanization/PeTTaDivergences.v::bisim_PT_kernel_holds` — the central positive theorem that this section's rules satisfy for the cut-free fragment.
- `mechanization/HEDivergences.v::bisim_HE_under_he_compat` — the HE-compat retention claim.

## 6.10 Cross-references

- §03 Atoms (the values the SECK machine manipulates).
- §04 Matching (used by SECK-EVAL-MATCH and SECK-UNIFY-MATCH).
- §07 Interpreter (per-form elaboration of SECK rules).
- §08 Type system (typing constraints on grounded ops).
- §11–§19 Stdlib (per-op SECK rules).
- §20 Bisimilarity (SECK adequacy + tier-equivalence).
- §24 Tiered execution (R.5 transparency obligation).
- App I MTT-HE-003, MTT-HE-006 (Ext-3, Ext-6 SECK divergences).

## 6.11 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/cesk/state.rs` — SECK state record (`SeckState` at lines 67-100)
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/trampoline/types.rs` — `WorkItem` enum (`:124-`) and `Continuation` enum (`:185-1745`, 66 variants)
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/cesk/reductions.rs` — **BEAM-style fair-scheduler / reduction-counter** module; implements `EvalOutcome::Yielded` after the budget runs out. NOT the per-rule transition table (per-form transitions live in `step/sexpr.rs` and `eval_loop.rs`).
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/cesk/operand_stack.rs` — operand stack
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/cesk/store.rs` — store
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/trampoline/eval_loop.rs` — driver loop and continuation processors
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/step/sexpr.rs:171-2233` — special-form dispatch
