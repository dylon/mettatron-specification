# Appendix K — Tier-Alignment Bug Ledger and Fix Specifications ★

This appendix is **normative**. It catalogues every observed divergence among the four MeTTaTron tiers — T0 (tree-walker), T1 (bytecode VM), T2 (JIT base), T3 (JIT optimized) — and specifies the bug-fixed normative behavior. Per the user-mandate, the tree-walker is the **gold standard**; where T0 has bugs, the bug-fixed T0 becomes normative and T1/T2/T3 must align.

The audit was conducted against `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler-JIT/` source tree (the active implementation). Findings are organized into three groups: T0 internal bugs (§K.1), T0↔T1 divergences (§K.2), and T0↔T2/T3 divergences (§K.3). Each entry identifies the divergence, specifies the bug-fixed normative behavior, and enumerates which tiers must change.

## K.0 Audit summary

- **T0 bugs**: 15 entries (5 critical, 7 major, 3 minor).
- **T0↔T1 divergences**: 13 entries (6 verify existing MTT-TI rows; 7 new).
- **T0↔T2/T3 divergences**: 15 entries (6 verify existing rows; 9 new).
- **Total**: 43 divergences. New ledger entries needed in App I §I.3: 22 (15 T0-fixes + 7 new T1-only divergences). The 9 T2/T3 entries land as MTT-TI-NNN extensions to the existing 6.

The audit also revealed that the JIT-fork codebase (`MeTTa-Compiler-JIT/`) is materially behind the canonical `MeTTa-Compiler/` codebase: many forms cited in the spec (set ops, full coalg, working lookup, the 66-variant continuation enum) are absent or stub-implemented. This is documented as **K.1 T0 spec-gap status** below.

## K.1 T0 (tree-walker) bug ledger

### K.1.1 BUG-T0-001: Ext-3 (Empty annihilation) entirely unimplemented in arithmetic [N, critical]

| Field | Value |
|---|---|
| Area | Arithmetic edge cases |
| File:line | `src/backend/grounded/arithmetic.rs:71-82, 144-156, 217-229, 296-308, 354-360`; `arithmetic_tco.rs:82-95, 169-182, 256-269, 357-370, 441-449` |
| Reproduction | `!(+ Empty 5)`, `!(- Empty 5)`, `!(* 5 Empty)`, `!(/ Empty 1)`, `!(% Empty 2)` |
| Expected (spec §14.1.1 Ext-3) | `(+ Empty 5) → Empty` (branch annihilated; zero results) |
| Actual | Returns `(Error "Cannot perform '+': expected Number, got Empty" TypeError)` |
| Severity | Critical — divergence operator named in spec (MTT-HE-003); breaks conformance test `M11-bisimilarity-he/003-ext3-plus-empty` |
| **Bug-fix specification** | Before the inner Cartesian Long/Float match arms, add: `if matches!(a, MettaValue::Empty) \|\| matches!(b, MettaValue::Empty) { /* skip; Ext-3 annihilates */ continue; }` for each of `+`, `-`, `*`, `/`, `%`. Apply to **both** non-TCO (`arithmetic.rs`) and TCO (`arithmetic_tco.rs`) paths. Applies under `--feature he-compat`; canonical (post-rebase) uses Prolog branch failure via `SECK-EVAL-DROP`. |
| Tier impact | T1, T2, T3 — must all adopt Empty annihilation under HE-compat; canonical drops the branch via `K-Drop` |

### K.1.2 BUG-T0-002: Ext-3 unimplemented in comparison ops [N, critical]

| Field | Value |
|---|---|
| Area | Comparison ops |
| File:line | `comparison.rs:159-185`; `comparison_tco.rs:127-156`; equality at `comparison.rs:209-217` and `comparison_tco.rs:197-205` |
| Reproduction | `!(< Empty 5)`, `!(== Empty 5)` |
| Expected (spec §14.2.1 Ext-3) | `(< Empty 5) → Empty` (branch annihilated) |
| Actual | Returns `(Error "Cannot compare: type mismatch between Empty and Number")` for ordering, `Bool(false)` for equality |
| Severity | Critical |
| **Bug-fix specification** | Same pattern as BUG-T0-001 in `eval_comparison` and `eval_equality` (and TCO twins). For `==`/`!=`, an Empty operand causes Ext-3 annihilation (return Empty), not structural inequality. |
| Tier impact | T1, T2, T3 |

### K.1.3 BUG-T0-003: Float equality uses EPSILON, not IEEE-754 bare `==` [N, major]

| Field | Value |
|---|---|
| Area | Comparison ops (NaN handling) |
| File:line | `comparison.rs:222-224` (`(MettaValue::Float(x), MettaValue::Float(y)) => (x - y).abs() < f64::EPSILON`) |
| Reproduction | `!(== nan nan)` returns True (incorrectly); `!(== 1.0 1.000_000_000_000_000_2)` returns True for bit-distinct values |
| Expected (spec §14.2.2:218-219) | "NaN: `(== NaN NaN)` is `False` per IEEE 754. Bare `f64 == f64`; no explicit NaN check." |
| Actual | EPSILON-based fuzzy equality |
| Severity | Major — observable IEEE-754 violation |
| **Bug-fix specification** | Replace `(x - y).abs() < f64::EPSILON` with `x == y`. The pattern `Float(_)` literal matching in `pattern.rs:88` already uses derived `PartialEq` (which is bit-equality); only `comparison.rs:224` needs change. |
| Tier impact | T1, T2, T3 — bare `==` |

### K.1.4 BUG-T0-005: Modulo missing Float and mixed-type handling [N, major]

| Field | Value |
|---|---|
| Area | Arithmetic |
| File:line | `arithmetic.rs:343-360` (ModOp); `arithmetic_tco.rs:425-449` (ModOpTCO) |
| Reproduction | `!(% 5.0 2.0)`, `!(% 5 2.5)` |
| Expected (spec §14.1.3) | Standard binary arithmetic with Long/Float/mixed promotion identical to `+`/`-`/`*` |
| Actual | Only Long×Long accepted; Float operands return Error |
| Severity | Major |
| **Bug-fix specification** | Add Float and mixed-type arms using `f64::rem_euclid` or `%` operator on `f64`. |
| Tier impact | T1, T2, T3 |

### K.1.5 BUG-T0-006: Pattern matcher repeated-variable check uses PartialEq, not unification [N, major]

| Field | Value |
|---|---|
| Area | Pattern matching |
| File:line | `eval/pattern.rs:75-77` |
| Reproduction | Pattern `(foo (g $a) (g $a))` against value `(foo (g 1) (g 1))` — should succeed via threaded unification on second occurrence; current impl requires byte-identity with first binding |
| Expected (spec §04.1) | Repeated occurrences must unify, not fall back to PartialEq |
| Actual | Rebind attempt does `existing == v` (PartialEq); accepts/rejects black-box |
| Severity | Major |
| **Bug-fix specification** | When `existing != v` literally, attempt `pattern_match_impl(existing, v, bindings)` recursively; only fail if that also fails. |
| Tier impact | T1, T2, T3 |

### K.1.6 BUG-T0-007: `sealed` does not freshen `&` or `'` variables [N, major]

| Field | Value |
|---|---|
| Area | Bindings / freshening |
| File:line | `eval/bindings/unify.rs:282-283` and `:297` (gates on `name.starts_with('$')` only) |
| Reproduction | `!(sealed ($x) (foo $x &y 'z))` — `&y` and `'z` are also variables (per `pattern.rs:62-73`) but pass through unchanged |
| Expected (consistency with §3.4) | All three sigils `$`, `&` (except standalone), `'` are freshened |
| Actual | Only `$`-prefixed variables are freshened |
| Severity | Major — directly causes capture bugs |
| **Bug-fix specification** | Extend predicate in `collect_variables_impl` and `seal_variables` to `(name.starts_with('$') \|\| name.starts_with('\'') \|\| (name.starts_with('&') && name != "&"))`. |
| Tier impact | T1, T2, T3 |

### K.1.7 BUG-T0-009: `if` only inspects first nondeterministic condition result [N, major]

| Field | Value |
|---|---|
| Area | Concurrency / nondeterminism |
| File:line | `eval/control_flow.rs:38-61` (`eval_if`); `:94-113` (`eval_if_step`) |
| Reproduction | `!(if (superpose (True False)) yes no)` — should fork to `[yes, no]`; current impl picks first |
| Expected (spec §06.6, §12) | Nondet condition forks; produces multiple results |
| Actual | `cond_results.first()` is taken; remaining results discarded |
| Severity | Major — silently drops nondeterministic branches |
| **Bug-fix specification** | Iterate over `cond_results`; for each result evaluate the chosen branch (with forked env if mutations may diverge); concatenate results. |
| Tier impact | T1, T2, T3 |

### K.1.8 BUG-T0-010: `lookup` (MORK form) uses syntactic-only "is variable" heuristic [N, critical]

| Field | Value |
|---|---|
| Area | MORK forms |
| File:line | `eval/mork_forms.rs:488-506` |
| Reproduction | `!(lookup foo (, T) (, F))` — should query space; `!(lookup $x (, T) (, F))` — should match any fact |
| Expected (spec §23.5) | Must actually query `Σ` |
| Actual | `let pattern_found = !matches!(pattern, MettaValue::Atom(s) if s.starts_with('$'));` — backwards heuristic |
| Severity | Critical — form is non-functional |
| **Bug-fix specification** | Replace heuristic with `env.match_space(&pattern, &pattern)` (or `match_space_exists`) actual query. |
| Tier impact | T1, T2, T3 |

### K.1.9 BUG-T0-011: `coalg` is a no-op placeholder [N, critical]

| Field | Value |
|---|---|
| Area | MORK forms |
| File:line | `eval/mork_forms.rs:430-438` |
| Reproduction | `!(coalg (tree $t) (, (ctx $t nil)))` |
| Expected (spec §23.4) | Take input, match against pattern, substitute into each template, return all instantiated templates |
| Actual | Returns the `coalg` expression as-is (placeholder admitted in code comments) |
| Severity | Critical — feature missing |
| **Bug-fix specification** | Implement per spec §23.4: pattern-match input, substitute bindings into templates, return list of instantiated templates. |
| Tier impact | T1, T2, T3 |

### K.1.10 BUG-T0-012: Set ops entirely missing [N, critical]

| Field | Value |
|---|---|
| Area | Set operations |
| File:line | nowhere — `set_ops.rs` doesn't exist; not dispatched in `step/sexpr_step.rs:36-126` |
| Reproduction | `!(unique-atom ($x $x))`, `!(struct-unique-atom ($x $y))`, `!(union-atom (1 2) (2 3))`, etc. |
| Expected (spec §13.8) | All set ops present per §13.8.1–§13.8.5 |
| Actual | None dispatched; fall through to ADD-mode (atom added to space, returned as-is) |
| Severity | Critical |
| **Bug-fix specification** | Add `set_ops.rs` per spec §13.8; wire into `step/sexpr_step.rs` dispatch. The Ext-7 byte-id `struct-unique-atom` (MTT-HE-007) is canonical post-rebase. |
| Tier impact | T1, T2, T3 |

### K.1.11 BUG-T0-013: `exec` consequent's "use first match only" loses nondeterminism [N, major]

| Field | Value |
|---|---|
| Area | MORK forms (concurrency / nondet) |
| File:line | `eval/mork_forms.rs:266-278` (`break; // Use first match`) |
| Reproduction | An `exec` rule whose consequent pattern-matches multiple facts |
| Expected (spec §23.2) | All binding sets thread through consequent; iterate matches |
| Actual | `break` after first match in consequent |
| Severity | Major |
| **Bug-fix specification** | Collect all matches and propagate as fork (parallel to antecedent treatment at lines 166-228). |
| Tier impact | T1, T2, T3 |

### K.1.12 BUG-T0-014: `max-atom`/`min-atom` reject Float [N, major]

| Field | Value |
|---|---|
| Area | List ops |
| File:line | `eval/list_ops/basic.rs:241-267` (Long-only match) |
| Reproduction | `!(max-atom (1.5 2.0 0.5))` |
| Expected (spec §13.4) | `(-> List(Number) Number)` where Number = Long ∪ Float |
| Actual | Returns `(Error "max-atom: found non-numeric value 1.5")` |
| Severity | Major |
| **Bug-fix specification** | Convert all elements to f64 (or unify Long/Float in fold); return Long iff all inputs were Long. |
| Tier impact | T1, T2, T3 |

### K.1.13 Other findings: minor severity

- **BUG-T0-004** (NaN ordering): accidentally correct by IEEE semantics; documentation cleanup only.
- **BUG-T0-008** (Trampoline `is_tail_call` flag dead): code-smell; remove dead code.
- **BUG-T0-015** (`exec` returns `Atom("ok")` sentinel): observable in introspection only.

### K.1.14 T0 spec-gap status (informative)

The audit revealed that the JIT-fork codebase is **materially behind** the canonical spec:

- The 66-variant `Continuation` enum referenced in spec §06.3 is only **6 variants** in the JIT fork.
- `eval_loop.rs`, `step/sexpr.rs`, `set_ops.rs`, `freshening.rs`, `space_match.rs`, `git_import.rs`, `eval/type_fixpoint.rs`, `cesk/state.rs`, `cesk/reductions.rs` — **all referenced by spec but absent in the JIT fork**.
- Files referenced in the spec (with line numbers like `eval_loop.rs:12365-12410`, `set_ops.rs:191-236`) come from the canonical `MeTTa-Compiler/` codebase, not the JIT fork.

**Disposition**: the JIT fork is a v1.0-draft work-in-progress whose T0 implementation is incomplete relative to the spec. Bug-fix specifications above target the **bug-fixed canonical T0** that satisfies the spec; the JIT-fork T0 must catch up to the canonical T0 before tier-alignment can be claimed.

## K.2 T0↔T1 (tree-walker vs bytecode VM) divergence ledger

### K.2.1 DIVERGENCE-T0-T1-001: T1 raises VmError on division-by-zero instead of Error atom [N, critical]

| Field | Value |
|---|---|
| Area | Arithmetic / error model |
| T0 file:line | `eval/builtin/arithmetic.rs:62-66, 94-99` (returns `MettaValue::Error("Division by zero", Atom("ArithmeticError"))`) |
| T1 file:line | `bytecode/vm/arithmetic.rs:50, 67, 110` (returns `Err(VmError::DivisionByZero)`) |
| Symptom | `(catch (/ 1 0) 99)` returns 99 in T0 but aborts entire VM in T1 |
| Severity | Critical |
| **Fix specification (T1)** | Every arithmetic `VmError` must instead push a `MettaValue::Error(...)` and continue. Errors are first-class atoms post-rebase per PHE-009; T1 must adopt the same shape. |

### K.2.2 DIVERGENCE-T0-T1-002: T1 arithmetic does not promote Long→Float; rejects mixed/Float [N, major]

| Field | Value |
|---|---|
| Area | Arithmetic / type promotion |
| T0 file:line | `eval/builtin/arithmetic.rs:26-34` |
| T1 file:line | `bytecode/vm/arithmetic.rs:13-44` (Long+Long only) |
| Symptom | `(+ 1.5 2)` aborts in T1; T0 returns Error atom. `(^ 2 64)` panics in T1 (`pow` uses unchecked); T0 returns Error overflow. |
| Severity | Major (overflow case critical) |
| **Fix specification (T1)** | Replace `x.pow(*y as u32)` with `checked_pow`. Convert all `VmError::*` arithmetic errors to `MettaValue::Error` atoms. Add Long↔Float promotion. |

### K.2.3 DIVERGENCE-T0-T1-003: T1 lacks Empty annihilation [N, major]

| Field | Value |
|---|---|
| Area | Arithmetic + nondeterminism |
| T0 file:line | After fix BUG-T0-001 above |
| T1 file:line | `bytecode/vm/arithmetic.rs:13-89` — never inspects `MettaValue::Empty` |
| Symptom | `(+ (collapse (empty)) 1)` in T0 (post-fix) produces 0 results; in T1 raises `VmError::TypeError` |
| Severity | Major |
| Existing ledger ref | MTT-TI-001 (ledger row needs spec-update; says "T0/T1 canonical" but T1 also lacks this) |
| **Fix specification (T1)** | Add Empty handling to T1 arithmetic ops; bail to T0 if not implementable in bytecode VM. Update MTT-TI-001 ledger row. |

### K.2.4 DIVERGENCE-T0-T1-004: T1 comparison is integer-only [N, major]

| Field | Value |
|---|---|
| T0 file:line | `eval/builtin/comparison.rs:16-33` (Long-only with Error on mismatch) |
| T1 file:line | `bytecode/vm/comparison.rs:13-55` |
| Symptom | `(< 1.5 2.5)`, `(< "a" "b")` abort in T1; T0 returns Error |
| Severity | Major |
| Existing ledger ref | MTT-TI-002 |
| **Fix specification (T1)** | Match T0 error-atom shape rather than `VmError`. Update MTT-TI-002 ledger row. |

### K.2.5 DIVERGENCE-T0-T1-005: T1 has no compilation path for MORK forms [N, critical]

| Field | Value |
|---|---|
| T0 file:line | `eval/mork_forms.rs:32-586` (T0 partial impl: `exec` works; `coalg`/`lookup`/`rulify` are stubs per K.1.8/K.1.9/K.1.10) |
| T1 file:line | `bytecode/compiler/mod.rs` — zero matches for `exec`/`coalg`/`lookup`/`rulify` |
| Symptom | `(exec P0 (,) (, 42))` returns `42` in T0; produces irreducible S-expression in T1 |
| Severity | Critical |
| Existing ledger ref | MTT-TI-004 |
| **Fix specification (T1)** | Add `compile_special_form` bail-to-T0 path for MORK forms. The bail is observation-preserving when T0 produces the canonical result. |

### K.2.6 DIVERGENCE-T0-T1-006: T1 compiler emits literal S-expression for `(= LHS RHS)`; never emits DefineRule [N, critical]

| Field | Value |
|---|---|
| T0 file:line | Rule definitions handled by environment via `add_rule` |
| T1 file:line | `bytecode/compiler/mod.rs:749-758` (compiles `=` as literal three-element S-expression); `Opcode::DefineRule` exists at `bytecode/vm/environment_ops.rs:27-46` but never emitted |
| Symptom | `(= (double $x) (+ $x $x))` doesn't register with environment when run via T1; `(double 5)` produces no result |
| Severity | Critical |
| **Fix specification (T1)** | Compiler must emit `DefineRule` for `=` forms at top level; or pre-evaluate `(= ...)` against env before compilation. |

### K.2.7 DIVERGENCE-T0-T1-007: T1 op_dispatch_rules does not filter by pattern specificity [N, major]

| Field | Value |
|---|---|
| T0 file:line | `bytecode/mork_bridge.rs:200-209` (specificity filter) |
| T1 file:line | `bytecode/vm/environment_ops.rs:142-189` (collects ALL matching rules without filter) |
| Symptom | `(= (foo 0) "zero") (= (foo $x) "any")` then `(foo 0)` — T0 yields `["zero"]`, T1 yields `["zero", "any"]` |
| Severity | Major |
| **Fix specification (T1)** | Add specificity filtering in `op_dispatch_rules` matching `MorkBridge::find_matching_rules`. |

### K.2.8 DIVERGENCE-T0-T1-008: T1 op_tail_call drops nondeterminism [N, major]

| Field | Value |
|---|---|
| T1 file:line | `bytecode/vm/control_flow.rs:217-220` (TODO: "execute first matching rule with TCO") |
| Symptom | Tail call to function with multiple matching rules silently picks first; T0 returns all results |
| Severity | Major |
| **Fix specification (T1)** | Handle multiple matches via Fork choice points in tail-call path. |

### K.2.9 DIVERGENCE-T0-T1-009: T1 pattern matcher omits sigils + cases [N, critical]

| Field | Value |
|---|---|
| T0 file:line | `eval/pattern.rs:35-155` |
| T1 file:line | `bytecode/vm/pattern.rs:24-84` |
| Symptom | Pattern `($x $x)` matches `(1 2)` in T1 (no consistency check); `&y`/`'z` sigils don't bind; Float pattern values fail to match |
| Severity | Critical |
| **Fix specification (T1)** | Replace `bytecode/vm/pattern.rs` matcher with full T0 algorithm or call `eval::pattern_match` directly. Must support `$`, `&`, `'` sigils, repeated-variable consistency check, all atom kinds (Float, Conjunction, Error, Nil/Unit/Empty equivalences). |

### K.2.10 DIVERGENCE-T0-T1-010: T1 unify lacks occurs check, allows inconsistent bindings [N, major]

| Field | Value |
|---|---|
| T1 file:line | `bytecode/vm/pattern.rs:87-124` |
| Symptom | Unifying `$x` with `(f $x)` succeeds in T1 (infinite term); should fail with occurs check (HE-compat) or succeed with cyclic (PT-canonical). T1 currently allows inconsistent bindings. |
| Severity | Major |
| **Fix specification (T1)** | Implement proper unification: occurs-check policy per `--feature he-compat` (strict-reject) or canonical (no-occurs-check); transitive lookup; consistency check on already-bound vars. |

### K.2.11 DIVERGENCE-T0-T1-011: T1 errors do not propagate as values [N, critical]

| Field | Value |
|---|---|
| T1 file:line | every arithmetic/comparison/type op returns `Err(VmError::*)` |
| Symptom | `(if (is-error (/ 1 0)) "ok" "bad")` aborts before `is-error` runs |
| Severity | Critical |
| **Fix specification (T1)** | Introduce error-as-value model. Every runtime failure produces a `MettaValue::Error` atom; `JumpIfError` opcode tests for error atoms on stack. |

### K.2.12 DIVERGENCE-T0-T1-012: T1 JIT runtime returns NaN/0 sentinels on type errors [N, major]

| Field | Value |
|---|---|
| T1 file:line | `bytecode/jit/runtime/arithmetic.rs:101-307` (returns `Float(f64::NAN)` or `Long(0)` instead of bailout) |
| Symptom | After JIT compilation, `(* (i64::MAX) 2)` returns wrapped negative integer; T0 returns Error overflow |
| Severity | Major |
| **Fix specification (T1 JIT)** | Use `signal_error` / bailout, not silent NaN/wrap. |

## K.3 T0↔T2/T3 (tree-walker vs JIT) divergence ledger

### K.3.1 DIVERGENCE-T0-T2-001: JIT arithmetic codegen rejects Float entirely [N, major]

| Field | Value |
|---|---|
| T0 file:line | `eval/builtin/arithmetic.rs:20-46` |
| T2/T3 file:line | `bytecode/jit/handlers/arithmetic.rs:31-112` (`Add/Sub/Mul/Div/Mod` all `guard_long`) |
| Symptom | `(+ 1 2.0)` — T0 yields TypeError. JIT bails — but only via `guard_long` trap path, not typed bailout (see K.3.2) |
| Severity | Major (depends on bail correctness) |
| **Fix specification (T2/T3)** | `guard_long` must trigger `JitBailoutReason::TypeError` cleanly to lower tier; bail-down semantics must match T0's typed Error. |

### K.3.2 DIVERGENCE-T0-T2-002: `emit_type_error_bailout` is a trap stub [N, critical]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/codegen.rs:317-318` ("just trap - in full implementation would call runtime") |
| Symptom | All `guard_long`/`guard_bool`/`guard_nonzero` paths terminate at trap stub; resume mechanism may not fire. SIGTRAP risk on type-error paths. |
| Severity | Critical — violates §24.4 R.5 transparency |
| **Fix specification (T2/T3)** | Port `signal_jit_type_error` flag mechanism from canonical `MeTTa-Compiler/.../arithmetic.rs:20-33`. Set `ctx.bailout_reason = TypeError` from JIT-emitted IR. |

### K.3.3 DIVERGENCE-T0-T2-003: JIT `Opcode::Eq` uses bit-equality, not numeric/structural [N, critical]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/handlers/comparison.rs:155-165` (`Opcode::Eq` → raw `icmp Equal a b`) |
| Symptom | `(== 2 2.0)` — T0 True; JIT False (different NaN-box bit patterns). For SExpr, two structurally-equal but differently-allocated heap pointers compare unequal. |
| Severity | Critical |
| **Fix specification (T2/T3)** | Call runtime helper that invokes `numeric_equal` + structural recursion. Bit-equality is incorrect for cross-type and reference-different cases. |

### K.3.4 DIVERGENCE-T0-T2-004: JIT `StructEq` is reference-compare, not deep [N, major]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/handlers/comparison.rs:177-188` |
| Symptom | Two SExpr values constructed independently compare unequal under JIT |
| Severity | Major |
| **Fix specification (T2/T3)** | Call runtime helper for deep comparison. |

### K.3.5 DIVERGENCE-T0-T2-005: JIT comparison rejects Float operands [N, major]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/handlers/comparison.rs:87-152` (`Lt/Le/Gt/Ge` all `guard_long` → trap on Float and String) |
| Severity | Major |
| Existing ledger ref | MTT-TI-002 (verified, with caveat T0 also lacks Ext-5 in JIT fork) |
| **Fix specification (T2/T3)** | Add Float promotion paths; bail correctly for strings (Ext-5). |

### K.3.6 DIVERGENCE-T0-T3-006: NaN-boxing has no Float tag; Floats always heap-allocated [N, minor]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/types/value.rs:265-283` |
| Severity | Minor on its own; Major when combined with K.3.3 (Eq bug) |
| Existing ledger ref | MTT-TI-005 |
| **Fix specification (T3)** | Add TAG_FLOAT to NaN-boxing layout for performance + interaction with deep equality. |

### K.3.7 DIVERGENCE-T0-T3-007: Long values outside ±2^47 silently truncate [N, major]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/types/value.rs:51-56` (`PAYLOAD_MASK` truncation); codegen emits `iconst(types::I64, ...)` directly |
| Symptom | `(+ 1152921504606846976 0)` (1<<60) — T0 returns 1152921504606846976; JIT may return truncated value |
| Severity | Major (observation-divergent) |
| **Fix specification (T2/T3)** | Check 48-bit range at constant-emission; force heap path for out-of-range Longs. |

### K.3.8 DIVERGENCE-T0-T2-008: `jit_runtime_eval_if` does not propagate Error condition [N, critical]

| Field | Value |
|---|---|
| T0 file:line | `eval/control_flow.rs:38-41` (Error in condition propagates) |
| T2/T3 file:line | `bytecode/jit/runtime/special_forms.rs:55-77` (only checks Bool/Nil; falls through to `then_val` for Error) |
| Symptom | `(if (Error msg detail) t e)` — T0 returns Error; JIT returns `t` |
| Severity | Critical |
| **Fix specification (T2/T3)** | Check `tag(condition) == TAG_ERROR` first; return condition as Error result. |

### K.3.9 DIVERGENCE-T0-T2-009: JIT pattern matching missing breadth [N, critical]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/runtime/space_ops.rs:432-465` |
| Symptom | Missing Float, Conjunction, Error, Nil/Unit/Empty equivalences, `&y`/`'z` sigils. Space-match against `(foo $x &z)` silently fails for `(foo 1 SpaceRef)` |
| Severity | Critical |
| **Fix specification (T2/T3)** | Match T0 pattern.rs algorithm breadth. Bail to T0 if not implementable in JIT runtime. |

### K.3.10 DIVERGENCE-T0-T3-010: JIT binding-name encoding uses lossy 32-bit hash [N, major]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/runtime/space_ops.rs:404-412` (DJB-31 hash truncated to u32) |
| Symptom | Hash collisions cause silent variable corruption |
| Severity | Major |
| **Fix specification (T3)** | Use string-id intern table or full hash + verify-on-collision. |

### K.3.11 DIVERGENCE-T0-T2-011: MORK §23 forms have no JIT codegen [N, minor]

| Field | Value |
|---|---|
| T2/T3 file:line | No `exec`/`coalg`/`rulify` symbol in `bytecode/jit/` |
| Symptom | All §23 forms must bail to T0 for execution |
| Severity | Minor (ledgered bail) |
| Existing ledger ref | MTT-TI-004 |
| **Fix specification** | Bail-correctly assuming generic-opcode fallback fires. Document explicitly. |

### K.3.12 DIVERGENCE-T0-T3-012: `jit_runtime_eval_memo` is a no-op stub [N, minor]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/runtime/special_forms.rs:553-562, 575-584` (TODO comments) |
| Severity | Minor (host-dependent per spec) |
| Existing ledger ref | MTT-TI-006 |
| **Fix specification (T3)** | Stub status documented; full memoization is a follow-up. Per §20.1 host-dependent quotient, side-effect counts may not be observable for pure programs. |

### K.3.13 DIVERGENCE-T0-T2-013: `jit_runtime_space_add`/`space_remove` swallow type errors [N, major]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/runtime/space_ops.rs:54-63, 91-100` |
| Symptom | `(add-atom 5 foo)` — T0 returns Error; JIT returns Unit silently |
| Severity | Major |
| **Fix specification (T2/T3)** | Set bailout_reason or build Error atom on non-space receiver. |

### K.3.14 DIVERGENCE-T0-T2-014: Choice-point exhaustion bail may pre-yield first match [N, major]

| Field | Value |
|---|---|
| T2/T3 file:line | `bytecode/jit/runtime/space_ops.rs:283, 288-294, 298-303` |
| Symptom | When `match_count > MAX_ALTERNATIVES_INLINE`, JIT returns first match plus signals bailout. Resume must skip the already-yielded match — non-trivial state. |
| Severity | Major |
| **Fix specification (T2/T3)** | Verify `BytecodeVM::resume_from_bailout` skips already-yielded result, or change bail to yield-no-results-and-bail. |

### K.3.15 DIVERGENCE-T0-T3-015: Cartesian bail in `nondeterminism.rs:498` [N, major]

Same shape as K.3.14 for Cartesian alternation; ledger row MTT-TI-003 verified with partial-yield caveat.

## K.4 New ledger entries for App I §I.3

The audit produces 22 new MTT-TI-NNN entries to add to App I §I.3:

| New ID | Description | Fix-tier |
|---|---|---|
| `MTT-TI-007` | Empty annihilation missing in T0 itself (BUG-T0-001/002 + DIVERGENCE-T0-T1-003 verify) | T0, T1, T2, T3 |
| `MTT-TI-008` | Float EPSILON-equality violates IEEE-754 (BUG-T0-003) | T0, T1, T2, T3 |
| `MTT-TI-009` | Modulo missing Float promotion (BUG-T0-005) | T0, T1, T2, T3 |
| `MTT-TI-010` | Pattern-match repeated-var uses PartialEq not unification (BUG-T0-006 + T1-009) | T0, T1, T2, T3 |
| `MTT-TI-011` | `sealed` doesn't freshen `&` or `'` vars (BUG-T0-007) | T0, T1, T2, T3 |
| `MTT-TI-012` | `if` drops nondet condition results (BUG-T0-009) | T0, T1, T2, T3 |
| `MTT-TI-013` | `lookup` syntactic heuristic not actual query (BUG-T0-010) | T0, T1, T2, T3 |
| `MTT-TI-014` | `coalg` no-op placeholder (BUG-T0-011) | T0, T1, T2, T3 |
| `MTT-TI-015` | Set ops entirely missing in T0 (BUG-T0-012) | T0, T1, T2, T3 |
| `MTT-TI-016` | `exec` consequent first-match-only (BUG-T0-013) | T0, T1, T2, T3 |
| `MTT-TI-017` | `max-atom`/`min-atom` reject Float (BUG-T0-014) | T0, T1, T2, T3 |
| `MTT-TI-018` | T1 raises VmError on div-by-zero (T0-T1-001) | T1 |
| `MTT-TI-019` | T1 no Float promotion (T0-T1-002) | T1 |
| `MTT-TI-020` | T1 has no MORK form compilation (T0-T1-005) | T1 |
| `MTT-TI-021` | T1 compiler doesn't emit DefineRule (T0-T1-006) | T1 |
| `MTT-TI-022` | T1 no specificity filter in dispatch (T0-T1-007) | T1 |
| `MTT-TI-023` | T1 op_tail_call drops nondet (T0-T1-008) | T1 |
| `MTT-TI-024` | T1 errors not first-class values (T0-T1-011) | T1 |
| `MTT-TI-025` | JIT `Eq` is bit-equality (T0-T2-003) | T2, T3 |
| `MTT-TI-026` | JIT `if` doesn't propagate Error (T0-T2-008) | T2, T3 |
| `MTT-TI-027` | JIT pattern-match breadth gap (T0-T2-009) | T2, T3 |
| `MTT-TI-028` | JIT binding hash collision (T0-T3-010) | T3 |

## K.5 Tier alignment requirement

After all bug fixes land, the tier-equivalence claim becomes:

```
forall (P : list atom),
  obs_equiv (run_T0_fixed P) (run_T1_fixed P) /\
  obs_equiv (run_T0_fixed P) (run_T2_fixed P) /\
  obs_equiv (run_T0_fixed P) (run_T3_fixed P).
```

This is mechanized as `tier_observe_eq` in `mechanization/TierEquiv.v`, parametric on a per-tier observation-preservation hypothesis. The hypothesis is discharged when each `run_TX_fixed` matches the gold-standard T0 behavior.

## K.6 Fix sequencing

Fixes must land in dependency order:

1. **T0 fixes first** (BUG-T0-001..015): T0 is the gold standard; until it matches the spec, T1/T2/T3 can't align.
2. **T1 fixes next** (DIVERGENCE-T0-T1-001..013): bytecode VM aligns with bug-fixed T0.
3. **T2/T3 fixes last** (DIVERGENCE-T0-T2/T3-001..015): JIT aligns with T1's already-aligned semantics.

Within each tier, criticals are blocking; majors are required for canonical conformance; minors can land as follow-ups.

## K.6a Impl-side deferral [N, V9]

Per V9 verification update (2026-05-08), all 43 entries in §K.1, §K.2, §K.3 are **deferred to Workstream C11** (the MeTTa-Compiler-JIT impl rebase). No code changes to `MeTTa-Compiler-JIT/` are made by the verification workstream. The bug-fix specifications above are the normative target; C11 will commit the fixes when the canonical impl rebase lands.

Verification artifacts that anchor these claims:
- `mechanization/Verify.v` cross-walks each row's classification to the function values in `HEDivergences.v`/`PeTTaDivergences.v` (V8). A misclassification here is a Coq build failure.
- `verification/proptest_sweep.py` runs property-tested inputs against all three impls and surfaces any classification mismatch the App J/K static taxonomy did not anticipate (V7).
- `spec/I-divergences.md §I.10.7 (Feasibility annotations per row)` records the feasibility (`extant`/`pending`/`stub`/`extant-but-buggy`) of each row, so readers know which classifications are grounded vs aspirational (V3, renumbered W2.1).

## K.7 Cross-references

- `spec/I-divergences.md §I.3` (will be augmented with MTT-TI-007..028).
- `spec/24-tiered-execution.md §24.5` (bail catalog — will reference K.3.x entries).
- `spec/J-three-way-alignment.md §J.22` (tier-internal rows — will be augmented).
- `mechanization/TierEquiv.v` (the framework that consumes the per-tier observation-preservation hypothesis).
- `MeTTa-Compiler-JIT/` (target codebase for fixes).

## K.8 Maintenance contract [N]

Every code change to `MeTTa-Compiler-JIT/` that introduces a new tier-internal divergence MUST add a row to either App I §I.3 or this appendix K. The verification harness `verification/three_way_align.py check` (extended to read App K) rejects pull requests introducing un-classified tier divergences.
