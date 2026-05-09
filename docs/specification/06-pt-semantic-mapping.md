# PeTTa-primitive → MM2-on-MORK mapping reference

This document is the developer-facing companion to `spec/05-spaces.md
§5.9a.2`, the normative mapping table. It explains each row in detail
with examples and implementation pointers.

## Reading this document

Each section addresses one PeTTa primitive (column 1 of the §5.9a.2
table). For each, we give:

1. **The PeTTa form** (with PHE/source citations).
2. **The MM2-on-MORK realization** (the canonical post-rebase MTT shape).
3. **A worked example** showing the substrate-level execution.
4. **Implementation pointers** to `MeTTa-Compiler-JIT/src/`.

## Atomspace mutation

### `assertz/1` — assert a clause

PeTTa: `assertz(Goal)` adds `Goal` to the dynamic database; available for
later `clause/2` lookup. Per `petta-specification/spec/16.1`, `assertz`
emits a `dynamic-db` effect (PHE-012).

MTT: An MM2 `add` to the designated atomspace path. The path is determined
by the goal's principal symbol per the translator-rule mapping
(`petta-specification/spec/04.4`). Effect emission per `spec/22-concurrency.md`
treats this as a MORK transaction.

Example:
```metta
;; PeTTa source (from PT user perspective)
(assertz (fact 1))
(assertz (fact 2))

;; MTT post-rebase realization
;; The translator emits: add to space-path "fact" the atom (fact 1).
;; MM2 query later: find solutions to (fact $X) -> {(fact 1), (fact 2)}.
```

Implementation: `MeTTa-Compiler-JIT/src/backend/eval/space/state.rs`
(MORK transaction emission), `MeTTa-Compiler-JIT/src/backend/grounded/atoms.rs`
(`add-atom` lowering).

### `retract/1` — remove a clause

PeTTa: `retract(Goal)` removes the first matching clause. Honors
SWI-Prolog clause-order semantics.

MTT: An MM2 `remove` honoring PathMap insertion-order (App I MTT-HE-008).
The `remove` matches the first clause in insertion order, consistent with
PeTTa's behavior on the same dynamic-DB.

## Lookup and unification

### `clause/2` — clause lookup

PeTTa: `clause(Head, Body)` enumerates clauses whose head unifies with
`Head`. Backtracking yields each clause in clause-order.

MTT: An MM2 query yielding solutions. The query pattern is constructed
from `Head`; iteration order follows PathMap insertion order. The MM2
query's solution set is structurally equivalent to SLD's enumeration.

### Prolog unification on goal

PeTTa: WAM unification with optional occurs-check (default off).
Variable bindings are recorded on the trail; backtracking unbinds.

MTT: MM2 unification on the PathMap-stored atom plus MeTTa pattern
matching. Variable bindings are SECK environment cells. Backtracking is
SECK kontinuation `K`-pop with environment rollback.

The occurs-check policy follows SWI-Prolog default: no occurs-check at
unify, but `cyclic_term` rejects post-hoc per `spec/04-matching.md`.

## Branching and failure

### SLD branch failure

PeTTa: A goal that fails to unify causes the current SLD branch to drop;
backtracking moves to the next choice point.

MTT: SECK kontinuation `K-Drop` (replaces HE `Empty`/`NotReducible`
sentinels — see PHE-003 / MTT-HE-003). The kontinuation pops back to the
nearest superpose / case / type-dispatch frame.

### `;` disjunction

PeTTa: `(G1 ; G2)` tries `G1` and on failure tries `G2`. Multiple
solutions enumerate via backtracking.

MTT: SECK `K-Superpose` over MM2 query result set. The kontinuation
encodes the disjunction structure; result enumeration follows MM2
result iteration order.

### `->` if-then

PeTTa: `(Cond -> Then ; Else)` commits to `Then` on first `Cond` success.

MTT: SECK `K-Case` with first-success commit. The MM2 query for `Cond`
is run; first solution triggers `Then`; failure triggers `Else`.

### `*->` soft-cut

PeTTa: `(Cond *-> Then ; Else)` enumerates all `Cond` successes; if none,
`Else`.

MTT: `K-Case` with all-success enumeration. The MM2 query enumerates;
each solution triggers `Then`; if no solutions, `Else`.

### `!` cut

PeTTa: `!` commits choice points up to the parent goal/clause boundary,
discarding alternatives. Cut-scope per `petta-specification/spec/15.3`.

MTT: SECK kontinuation `K-Cut-Barrier` defining cut scope per WAM
choice-point semantics. The cut-barrier is bounded to the syntactically
containing goal/clause.

**Important**: cut commits across `superpose`/`case`/type-dispatch
disjunctions. The cut-free fragment of MTT-Mini is canonical in v1.0;
cut-bisim is a follow-up theorem (see `mechanization/PeTTaDivergences.v`
and plan §C.13).

### `\+ G` negation-as-failure

PeTTa: `\+ G` succeeds iff `G` has no solution.

MTT: SECK `K-NegAsFailure` checking MM2 query produces no solution. Same
observable behavior; substrate-internal implementation differs.

## Exception handling

### `catch(G, C, R)` / `throw(E)`

PeTTa: `catch(Goal, Catcher, Recovery)` runs `Goal`; on `throw(E)`
unifying with `Catcher`, runs `Recovery` per `petta-specification/spec/12.9`.
Per PHE-009, exception-shape is `(Error Type Ctx)` for `error(Type, Ctx)`
shape, `(Error Exception)` otherwise.

MTT: SECK kontinuation `K-Catch-PT` shaping `(Error Type Ctx)`. The
kontinuation captures the catcher pattern and recovery; `throw` triggers
the kontinuation pop.

## Side effects

### Dynamic-DB updates as effects (PHE-012)

PeTTa: `assertz`, `retract`, `nb_setval` are first-class effects per
`petta-specification/spec/16.1`. Each emits a typed effect event.

MTT post-rebase: MORK transactions for atomspace mutations; PathMap cell
mutations for `nb_setval` analog. Each emits an effect event in the
side_effect stream (§20.1.3).

### `swrite` printing

PeTTa: `swrite` prints lists and variables in PeTTa-specific syntax.

MTT: matches PeTTa post-rebase per PHE-013. The text-cosmetic class in
§20.12 covers the shape difference; both produce equivalent stdout
modulo display normalization.

## Cross-references

- `spec/05-spaces.md §5.9a.2` — normative mapping table (one row per
  primitive).
- `spec/06-kernel-semantics.md` — SECK kontinuation enum (post-rebase
  variants).
- `spec/22-concurrency.md` — effect ordering and transaction semantics.
- `petta-specification/spec/04-translation-semantics.md` — PT translator
  rules (source).
- `petta-specification/spec/15-swi-host-semantics.md` — PT WAM host rules.
- `petta-specification/spec/16-effects-isolation-concurrency.md` — PT
  effect taxonomy.
- `MeTTa-Compiler-JIT/src/backend/eval/trampoline/types.rs` — SECK
  kontinuation enum (implementation).
- `MeTTa-Compiler-JIT/src/backend/eval/space/state.rs` — MORK transaction
  emission.
