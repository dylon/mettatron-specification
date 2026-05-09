# MeTTa-HE → PeTTa migration guide for MeTTaTron users

If you have been using MeTTaTron with its HE-aligned canonical semantics
(v1.0 and earlier), this guide explains what changes when canonical
semantics shift to PeTTa-aligned (post-rebase). The HE-compat behavior is
retained behind `--feature he-compat`.

## Quickest-fix: enable HE-compat

If your code currently works on MTT v1.0 and you want the smallest
disruption, enable HE-compat:

```sh
mettatron --feature he-compat your-program.metta
```

This restores Ext-3 (Empty annihilation), Ext-6 (Cartesian over nondet),
type-fixpoint, and HE 3/4-element error shapes. Most v1.0 code continues
to work.

## Per-feature migration

### Failure semantics: Ext-3 → Prolog drop

**Before (HE-aligned canonical):**
```metta
! (+ Empty 5)        ;; → ()  (Ext-3 annihilation)
! (chain (+ Empty 5) $x (* $x 2))  ;; → ()  (chain propagates)
```

**After (PT canonical):**
```metta
! (+ Empty 5)        ;; → branch fails; nothing emitted
! (chain (+ Empty 5) $x (* $x 2))  ;; → branch fails
```

**Migration:**
- If you produced `()` results and consumed them, your code now produces
  no result on the failing branch. Either:
  - Use `(if-empty <expr> <default>)` to inject a default explicitly.
  - Use `(case <expr> ((Empty <default>)))` per the post-rebase case
    semantics (PHE-007).
  - Add `--feature he-compat` to keep the old behavior.

### Cartesian over nondeterminism: Ext-6

**Before:**
```metta
(= (xs) 1)
(= (xs) 2)
! (+ (xs) 10)        ;; → (11 12)  (Cartesian outer fold)
```

**After:**
```metta
(= (xs) 1)
(= (xs) 2)
! (+ (xs) 10)        ;; → (11 12)  via disjunction translation
```

Behaviorally the same in this case, but the *mechanism* differs:
post-rebase emerges via disjunction translation, not Cartesian outer
fold. Edge cases with nested arithmetic may differ; consult test
fixtures in `M11/006-ext6-cartesian` and `P05-nondeterminism/007`.

### Error shape: PHE-009

**Before (HE-aligned):**
- 2-element: `(Error <expr> <message>)`
- 3-element: `(Error <expr> <code> <message>)` — when code exists
- 4-element: `(Error <expr> <code> <message> <details>)` — DAS

**After (PT-aligned):**
- `(Error Type Ctx)` for SWI-Prolog-style `error(Type, Ctx)`
- `(Error Exception)` for arbitrary thrown values

**Migration:**
- If you pattern-match on the error shape, update your match patterns.
- Use `--feature he-compat` to retain HE-shape errors.

### Type system: PHE-008 / MTT-HE-T1

**Before (HE-aligned):**
- Bidirectional `⇒/⇐` type checking with `%Undefined%` top type.
- Type-fixpoint pass after eval (MTT-HE-017).

**After (PT-aligned):**
- Prolog-predicate types: type facts as `(:, T, Type)` space atoms.
- Smart dispatch per `petta-specification/spec/07.4`.
- No type-fixpoint pass (moved to HE-compat).

**Migration:**
- If you use bidirectional type assertions explicitly, refactor to
  predicate-style or enable HE-compat.

### `eval` re-translation: PHE-005

**Before:** `eval` is a kernel form with direct stepping semantics.

**After:** `eval` re-translates per PT `spec/04`; the result undergoes
fresh translation before execution.

**Migration:** Most uses unchanged. Edge cases with `eval` of
already-translated forms may differ.

### `chain` / `let` Prolog unification: PHE-006

**Before:** `chain` and `let` are kernel forms with bespoke binding
semantics.

**After:** Both translate to Prolog unification + body goals. Variable
binding is via SECK environment, but the semantics align with Prolog
unification (occurs-check policy, var-renaming) per
`spec/04-matching.md`.

**Migration:** Most uses unchanged. Edge cases involving cyclic
substitutions may behave differently; consult `spec/04-matching.md` for
the occurs-check policy.

### Imports: PHE-010

**Before:** `import!` errors propagate as `(Error <module> <reason>)`
atoms.

**After:** `import!` errors are caught silently; the import branch
fails (drops). Import errors no longer surface as atoms.

**Migration:**
- If you rely on import errors as atoms, wrap with `(catch ... ...)` to
  surface them explicitly.
- `--feature he-compat` retains atom-shape import errors.

### MORK / Rholang features

**Unchanged.** MORK forms (`exec`, `coalg`, `lookup`, `rulify`) and
Rholang RSpace integration retain the `mork-form-only` and
`rholang-only` classifications. No migration needed.

## Conformance profile changes

| Profile | Pre-rebase role | Post-rebase role |
|---|---|---|
| `mettatron-petta-compat.yaml` | Optional | **Canonical** |
| `mettatron-he-compat.yaml` | Optional | **Feature-gated HE-compat** |
| `mettatron-kernel/core/full.yaml` | HE-aligned | PT-aligned |

If your CI runs the kernel/core/full profiles, the test inventory
changes — Ext-3/6 fixtures move to XFAIL on canonical, pass under
he-compat. Update CI:

```yaml
# Before
- run: mettatron --profile core ./tests/

# After (canonical)
- run: mettatron --profile core ./tests/

# After (HE-compat fallback)
- run: mettatron --profile he-compat --feature he-compat ./tests/
```

## Tier behavior

Tier-internal divergences (App I §I.3) are unchanged in classification.
The `tier_observe_eq` theorem in `mechanization/TierEquiv.v` ensures
T0/T1/T2/T3 agree observationally on canonical programs.

## When in doubt: enable HE-compat and migrate incrementally

```sh
mettatron --feature he-compat ./your-code.metta
```

This is the safest first step. Migrate per-feature using this guide as
your code uses each feature.

## Cross-references

- `spec/I-divergences.md §I.10` — post-rebase classifications (full
  reclassification of all ~46 entries).
- `docs/specification/05-rebase-rationale.md` — why the rebase happened.
- `docs/specification/06-pt-semantic-mapping.md` — PT-primitive →
  MM2-on-MORK mapping.
- `docs/conformance/02-petta-compat-as-canonical.md` — profile workflow.
- `petta-specification/spec/C-he-differences.md` — PHE-001..013 ledger.
