# Appendix I — HE / PeTTa / Tier Divergence Ledger ★

This appendix is **normative**. It catalogues every observable divergence
between MeTTaTron, MeTTa HE, and PeTTa. Pattern borrowed from
`petta-specification/spec/C-he-differences.md` (PHE-001..PHE-013).

## I.1.0 Source-citation provenance [N]

The "Source code" column of each row in §I.1 cites file:line locations in **two parallel codebases**:

- **`MeTTa-Compiler/`** (canonical impl) — the primary, feature-complete MeTTaTron implementation. Most rows in §I.1 below cite this codebase.
- **`MeTTa-Compiler-JIT/`** (JIT-fork) — the work-in-progress JIT-tier impl. The JIT-fork is materially smaller than canonical (e.g. its trampoline `Continuation` enum has ~7 variants vs. canonical's 66; `set_ops.rs` and `eval/type_fixpoint.rs` do not exist in JIT-fork).

Where a row's "Source code" cites a path that exists only in canonical and not in JIT-fork, the row is annotated **(canonical impl; JIT-fork pending — see App K Workstream C11)**. The classification (`Class` column) describes the *canonical* behavior; the JIT-fork is expected to converge with the bug fixes specified in App K.

**Per §K.6a (V9), the JIT-fork rebase is deferred to Workstream C11; rows in §I.1 below describe the canonical target. JIT-fork pending rows are annotated explicitly.**

Verification audit (2026-05-08, V1) corrected the following rows whose original citations referenced JIT-fork paths that don't exist:

- `MTT-HE-001`, `MTT-HE-002` — `eval/trampoline/eval_loop.rs:12365-12410` is a canonical-impl path; JIT-fork lacks `eval_loop.rs`.
- `MTT-HE-007` — `set_ops.rs:191-236` is canonical-impl; JIT-fork has no `set_ops.rs` (App K BUG-T0-012).
- `MTT-HE-017` — `eval/type_fixpoint.rs` is canonical-impl; JIT-fork lacks the file.
- `MTT-HE-CJ1` — `models/metta_value.rs:374-410` cites JSON serialization, not the variant definition; the `Conjunction` constructor is at the enum body.
- `MTT-HE-010..013` — MORK form citations include partial-stub forms (`coalg`/`lookup`) per App K BUG-T0-010/011; the JIT-fork's `mork_forms.rs` is partial.

Each entry has the schema:

| Column | Meaning |
|--------|---------|
| ID | `MTT-HE-NNN` (vs HE), `MTT-PT-NNN` (vs PeTTa), `MTT-TI-NNN` (intra-tier), `MTT-RH-NNN` (Rholang-bridge) |
| Area | Free-text category |
| MeTTaTron behavior | What MeTTaTron does |
| Comparison-side behavior | What HE / PeTTa / lower-tier does |
| Source section | Spec section in mettatron-spec |
| Test/status | Conformance test ID + regression test name |
| Source code | `src/...:line` location |
| Class | One of §20.12 |

## I.1 MeTTaTron-vs-HE divergences (`MTT-HE-NNN`)

### Documented intentional extensions (Ext-1 .. Ext-7)

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-001 | get-metatype | `(get-metatype ())` and any zero-result inner-eval → `Undefined` | undef | §03.6, §13.6 | M11/001 (`ext1_*` regression deferred per `tests/mettatron_extensions_regression.rs:40-42`) | canonical `MeTTa-Compiler/eval/trampoline/eval_loop.rs:12365-12410`; Ext-1 path is `:12238-12241` (JIT-fork pending — see App K Workstream C11) | `mettatron-semantic-extension` |
| MTT-HE-002 | get-metatype | `(get-metatype (Error _ _)) → Error` | `Expression` | §03.6, §13.6 | M11/002 (`ext2_*` regression deferred per `:40-42`) | canonical `MeTTa-Compiler/eval_loop.rs:12252` (canonical entry), `:12264` (Spanned-stripped redispatch) (JIT-fork pending — see App K Workstream C11) | `mettatron-semantic-extension` |
| MTT-HE-003 | Arithmetic | `(+ Empty x) → ()` (zero-result branch annihilation) | error (`(Error (+ Empty x) IncorrectArgument)`) | §06.6.1, §14.1.1 | M11/003 + `ext3_*` (`tests/mettatron_extensions_regression.rs:48-59`) | `grounded/arithmetic.rs:94-97, 162-165`; sites at lines 94, 163, 209, 289, 380, 470, 553, 636, 715 | `mettatron-semantic-extension` |
| MTT-HE-004 | Arithmetic | `(- v) → -v` (unary) | `IncorrectNumberOfArguments` | §14.1.2 | M11/004 + `ext4_*` (`tests/mettatron_extensions_regression.rs:65-84`) | `arithmetic.rs:24` (`AddOp`/`SubOp`); unary path at `:124-169` (the `state.step == 0 → 1 args → step = 10` arm and the `step = 10` evaluation block) | `mettatron-semantic-extension` |
| MTT-HE-005 | Comparison | `(< "a" "b") → True` | `IncorrectArgument` | §14.2.1 | M11/005 + `ext5_*` (`tests/mettatron_extensions_regression.rs:90-116`) | `comparison.rs:191-200` (the `if let (Some(x), Some(y)) = (a.as_string(), b.as_string())` block) | `mettatron-semantic-extension` |
| MTT-HE-006 | Arithmetic | With rule-defined nondet: `(= (xs) 1) (= (xs) 2) ⊢ (+ (xs) 10) → (11 12)`. **Important:** literal `(superpose (1 2))` does NOT trigger Cartesian — see M11/006 fixture annotation. Only rule-defined nondeterminism feeds Cartesian unfolding to `+`. | not Cartesian-folded | §06.6.2, §14.1.1 | M11/006 (`ext6_*` regression deferred per `tests/mettatron_extensions_regression.rs:122-124`) | `arithmetic.rs:73-103` (AddOp Cartesian outer loop), recurring in SubOp/MulOp/DivOp/ModOp/Min/Max; `comparison.rs:174-209,263-275` | `mettatron-semantic-extension` |
| MTT-HE-007 | Set-ops | `struct-unique-atom` byte-id dedup | only `unique-atom` (alpha) | §13.8.3 | M11/007 + `ext7_*` (`tests/mettatron_extensions_regression.rs:136-183`) | canonical `MeTTa-Compiler/set_ops.rs:191-236` (`eval_struct_unique_atom_generic`); byte-identity predicate at `:228` (JIT-fork pending — see App K BUG-T0-012, Workstream C11) | `mettatron-semantic-extension` |

### Surface / parser

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-008 | Surface | `!` REQUIRED at top-level eval | implicit | §02.1, §A.3 | M11/008 | `parser/mod.rs` | `text-cosmetic` |
| MTT-HE-009 | Surface | `'expr` reader macro | not present | §A.2, §1.4.7 | M11/009 | `parser/mod.rs` | `text-cosmetic` |
| MTT-HE-V1 | Variables | `&y` space-ref sigil | `$`-only | §1.4.3 | M01/V1 | `parser/mod.rs` | `mettatron-semantic-extension` |
| MTT-HE-V2 | Variables | `_` wildcard sigil | not present | §1.4.4 | M01/V2 | `parser/mod.rs` | `mettatron-semantic-extension` |
| MTT-HE-V3 | Variables | `'name` quote sigil | not present | §1.4.7 | M01/V3 | `parser/mod.rs` | `text-cosmetic` |
| MTT-HE-V4 | Variables | Anonymous wildcard `_` | not present | §1.4.4 | M01/V4 | `parser/mod.rs` | `mettatron-semantic-extension` |
| MTT-HE-S1 | Diagnostics | "Did you mean?" levenshtein suggestion in error text | bare error text | §C.1, §A.9 | M11/019 | `fuzzy_match/` | `text-cosmetic` |

### MORK forms

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-010 | MORK | `(exec p A C)` — fire rule | n/a | §23.3 | M14/001 | `eval/mork_forms.rs` (JIT-fork: `exec` partial impl; see App K K.1.11) | `mork-form-only` |
| MTT-HE-011 | MORK | `(coalg pat templates)` | n/a | §23.4 | M14/010 | `eval/mork_forms.rs:430-438` (JIT-fork: stub placeholder per App K K.1.9 BUG-T0-011) | `mork-form-only` |
| MTT-HE-012 | MORK | `(lookup cond yes no)` | n/a | §23.5 | M14/020 | `eval/mork_forms.rs:488-506` (JIT-fork: syntactic heuristic per App K K.1.8 BUG-T0-010) | `mork-form-only` |
| MTT-HE-013 | MORK | `(rulify head body)` | n/a | §23.6 | M14/030 | `eval/mork_forms.rs` | `mork-form-only` |
| MTT-HE-CJ1 | Atoms | `Conjunction` value variant | n/a | §03.4.2 | M02/CJ1 | `models/metta_value.rs` (enum body); referenced for serialization at `:374-410` | `mettatron-semantic-extension` |

### PeTTa-compat shims

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-014 | Surface | `reduce` desugars to `(eval ...)` | not present | §12.11.2 | M11/014 | `parser/desugar.rs` | `he-compat-library-gap` |
| MTT-HE-015 | Surface | `progn` desugars to nested `let $_` | not present | §12.11.3 | M11/015 | `parser/desugar.rs` | `he-compat-library-gap` |
| MTT-HE-NA1 | Arithmetic | n-ary `+` left-assoc fold (Float ULP differences) | strict 2-ary (HE may behave similarly with Cartesian) | §14.6.1 | M09c/NA1 | `arithmetic.rs` | `text-cosmetic` |

### Modules / imports

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-016 | Modules | `git-import!` from git URL | not present | §09.4 | M11/016 | `eval/git_import.rs` | `mettatron-semantic-extension` (gated) |
| MTT-HE-M1 | Modules | `metta.toml` package manifest with `[exports]` | not present | §09.7 | M08/M1 | `modules/` | `mettatron-semantic-extension` |
| MTT-HE-M2 | Modules | `--strict-mode` CLI flag | n/a | §09.8 | M11/M2 | `main.rs` | `feature-gated` |

### Type system

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-T1 | Types | Narrower assertion-based system | bidirectional + dependent | §08 | M07/T1 | `eval/types.rs` | `mettatron-semantic-restriction` |
| MTT-HE-017 | Types | Type-fixpoint after eval | not present | §07.7, §08.7 | M11/017 | canonical `MeTTa-Compiler/eval/type_fixpoint.rs` (file does not exist in JIT-fork; pending Workstream C11) | `mettatron-semantic-extension` |

### Pattern matching

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| ~~MTT-HE-018~~ | ~~Matching~~ | **Reclassified `same`.** Earlier draft claimed MeTTaTron filters by specificity; source explicitly does not. Both implementations fire all matching rules nondeterministically. See `rule_management.rs:240-244` ("MeTTa HE has NO specificity filter") and `lib.rs:845`. Entry retained as deprecation marker. | (no divergence) | §07.8 | n/a | `rule_management.rs:240-244` | ~~`mettatron-semantic-restriction`~~ → `same` |
| MTT-HE-019 | Matching | Lazy binding-aware bidirectional matching (`space_match_bidirectional_generic`) | substitution-style | §04.5 | M03/SG1 | `eval/space_match.rs`, `eval/pattern.rs` | `same` (observation-equivalent) |

### Memo / state

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-020 | Memo | `(memo-stats h)` introspection | not present | §18.6.5 | M17/stats | `bytecode/memo_cache.rs` | `host-dependent` |
| MTT-HE-G1 | Features | `(FeatureNotEnabled gate)` error code | not present | §C.7k | M11/G1 | various | `feature-gated` |
| MTT-HE-CO1 | Concurrency | P²-priority pool ordering | (HE has its own scheduler) | §22.8 | M13/CO1 | `priority_scheduler.rs` | `host-scheduler-dependent` |

### Rholang bridge

| ID | Area | MeTTaTron | HE | Source § | Test | Source code | Class |
|----|------|-----------|-----|----------|------|-------------|-------|
| MTT-HE-021 | Rholang | RSpace produce/consume events | not present | §25 | M15/021 | `rholang_integration.rs` | `rholang-only` |
| MTT-RH-CS1 | Rholang | `compile_safe` never-fail contract | n/a | §11.4, §25.2.1 | M15/CS1 | `rholang_integration.rs:110-128` | `rholang-only` |
| MTT-RH-EL1 | Rholang | EList round-trip rule | n/a | §25.4 | M15/EL1 | `pathmap_par_integration.rs:9, 66, 81, 95, 109, 123, 140, 156, 173, 186, 208` | `rholang-only` |
| MTT-RH-MM1 | Rholang | MTTS/MTTL byte serialization | n/a | §25.5 | M15/MM1 | `pathmap_par_integration.rs:33-34, 239, 311` (magic prefixes); MTTS = "MeTTa Space", MTTL = "MeTTa Large expressions" | `rholang-only` |

## I.2 MeTTaTron-vs-PeTTa divergences (`MTT-PT-NNN`)

| ID | Area | MeTTaTron | PeTTa | Source § | Test | Source code | Class |
|----|------|-----------|--------|----------|------|-------------|-------|
| MTT-PT-001 | Architecture | Direct evaluator (SECK + JIT) | translate to Prolog goals | §06 | M11-PT/001 | `eval/cesk/` | `mettatron-semantic-extension` |
| MTT-PT-002 | Variables | `$x` pattern + `&y` space-ref sigils + `'z` quote + `_` wildcard | `$`-prefixed only; capitalized identifiers are NOT variables in PeTTa per `PeTTa/src/parser.pl:41-50` (only `$` prefix triggers `var_symbol`; capitalized identifiers fall through to `atom_symbol` arm) | §1.4 | M11-PT/002 | `parser/` (MTT) vs `PeTTa/src/parser.pl:41-50` (PeTTa) | `same` after alpha (both treat `$x` as Prolog/MeTTa variable) |
| MTT-PT-003 | Failure | `Empty` atom + branch annihilation (Ext-3) | Prolog branch failure | §06.6.1 | M11-PT/003 | (kernel) | `mettatron-semantic-extension` |
| ~~MTT-PT-V1~~ | Variables | strict sigils | **Earlier draft claim "capitalized identifiers also vars" is unsupported by PeTTa source.** `PeTTa/src/parser.pl:41-50` only recognizes `$`-prefixed symbols as variables; capitalized identifiers are treated as atoms/symbols. Reclassified `same`. | §1.4 | n/a | `parser/` (MTT) vs `PeTTa/src/parser.pl:41-50` (PeTTa) | ~~`mettatron-semantic-restriction`~~ → `same` |
| MTT-PT-004 | Type system | assertion-based + fixpoint | Prolog predicates | §08 | M07-PT/004 | `eval/types.rs` | `mettatron-semantic-extension` |
| MTT-PT-005 | Errors | `(Error ..)` first-class atom | SWI exceptions caught via `catch` | §C, §12.10.1 | M11-PT/005 | (kernel) | `mettatron-semantic-extension` |
| MTT-PT-006 | RNG | Custom RNG ops | SWI global RNG | §18.1, §20.9.4 | M11-PT/006 | `grounded/random.rs` | `host-scheduler-dependent` |
| MTT-PT-007 | MORK | MORK byte-trie special forms | partial overlap (PeTTa Prolog rules) | §23 | M11-PT/007 | `eval/mork_forms.rs` | `mork-form-only` |
| MTT-PT-008 | Set-ops | `unique-atom` (alpha) coexists with `struct-unique-atom` | structural dedup is local idiom | §13.8 | M11-PT/008 | `set_ops.rs` | `same` for `struct-unique-atom`; `mettatron-semantic-extension` for `unique-atom` |
| ~~MTT-PT-009~~ | Imports | `git-import!` from git URLs | **PeTTa HAS git-import!** at `PeTTa/lib/lib_import.pl:53-92` (full implementation with /2, /3, /4 arity); shallow-clone semantics with `process_create(path(git), ...)` and `asserta(library_path(LocalDir))`. Reclassified `same` modulo surface-syntax differences. | §09.4 | M11-PT/009 | `eval/git_import.rs` (MTT) vs `PeTTa/lib/lib_import.pl:53-92` (PeTTa) | ~~`mettatron-semantic-extension`~~ → `same` |
| MTT-PT-010 | Concurrency | Tokio + work-stealing + priority pool | SWI threads | §22 | M11-PT/010 | `priority_scheduler.rs` | `host-scheduler-dependent` |
| MTT-PT-011 | Rholang | RSpace bridge | not present | §25 | M11-PT/011 | `rholang_integration.rs` | `rholang-only` |
| MTT-PT-012 | Surface | `!` required at top-level | similar (`!(`) | §02.1 | M11-PT/012 | `parser/` | `text-cosmetic` |
| MTT-PT-013 | Surface | `'expr` reader macro | **PeTTa HAS quote/unquote** at `PeTTa/src/translator.pl:288-290` (quote pass-through) and `PeTTa/lib/lib_he.metta:60` (unquote). The `'expr` reader-macro shorthand is MTT-only; the underlying `(quote ...)` form is supported by both. | §1.4.7 | M11-PT/013 | `parser/` (MTT shorthand) vs `PeTTa/src/translator.pl:288-290` + `PeTTa/lib/lib_he.metta:60` (PeTTa underlying form) | `text-cosmetic` (only the reader-macro shorthand differs) |
| MTT-PT-S1 | Spaces | Space as MORK byte trie | Space as Prolog dynamic predicate | §05.3 | M11-PT/S1 | `wide_mork/` | `same` (modulo §5.10) |

## I.3 Tier-internal divergences (`MTT-TI-NNN`)

| ID | Area | Higher tier | Lower tier (canonical) | Source § | Test | Source code | Class |
|----|------|-------------|--------------------------|----------|------|-------------|-------|
| MTT-TI-001 | Tier | Ext-3 partial T2/T3 | T0/T1 (canonical Empty annihilation) | §24.5, §06.6.1 | M16/001-ext3-tiers | `bytecode/jit/runtime/arithmetic.rs` | `tier-divergent` |
| MTT-TI-002 | Tier | Ext-5 partial T2/T3 | T0/T1 (canonical string lex) | §24.5, §14.2.1 | M16/002-ext5-tiers | `bytecode/jit/handlers/comparison.rs:96-159` (`emit_comparison_with_fallback`); JIT runtime helper at `bytecode/jit/runtime/arithmetic.rs:606-625` (`numeric_cmp` falls into `signal_jit_type_error` for strings) — NOTE: file `bytecode/jit/runtime/comparison.rs` does NOT exist | `tier-divergent` |
| MTT-TI-003 | Tier | Ext-6 partial T2/T3 | T0/T1 (canonical Cartesian) | §24.5, §14.1.1 | M16/003-ext6-tiers | `bytecode/jit/handlers/arithmetic.rs` | `tier-divergent` |
| MTT-TI-004 | Tier | MORK forms not in T2/T3 | T0/T1 (canonical) | §24.5, §23 | M16/004-mork-tiers | `bytecode/jit/runtime/special_forms.rs` | `tier-divergent` |
| MTT-TI-005 | Tier | NaN-boxing layout (T2/T3) | enum repr (T0/T1) | §24.8 | M16/005-naa-box | `bytecode/jit/types/` | `same` (representation-only) |
| MTT-TI-006 | Tier | Memo cache state varies per-tier | (no per-tier divergence required) | §18.6.5, §24 | M16/006-memo-tiers | `bytecode/memo_cache.rs` | `host-dependent` |

### I.3.1 Tier-alignment audit additions (MTT-TI-007..028) [N]

Per `spec/K-tier-bugs-and-fixes.md`, the tier-alignment audit produced 22 additional rows. They fall into three groups: T0 internal bugs that all tiers must fix (007..017), T1-only divergences (018..024), and T2/T3-only divergences (025..028).

#### T0 internal bugs (all tiers must fix)

**Per V2 verification update**: the original "Fix tier" column conflated *bug-fix* (T0 needs change because T0 is buggy) with *first-implementation* (T1/T2/T3 don't exist yet). Split into two columns — "Bug fix needed in" lists where existing code must change; "First implementation needed in" lists where the feature doesn't exist at all and must be written.

| ID | Area | Bug | Bug fix needed in | First implementation needed in | App K ref |
|----|------|-----|-------------------|--------------------------------|-----------|
| MTT-TI-007 | Arithmetic | Empty annihilation missing in T0 itself | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.1 |
| MTT-TI-008 | Comparison | Float EPSILON-equality violates IEEE-754 | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.3 |
| MTT-TI-009 | Arithmetic | Modulo missing Float promotion | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.4 |
| MTT-TI-010 | Matching | Pattern-match repeated-var uses PartialEq, not unification | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.5 |
| MTT-TI-011 | Bindings | `sealed` doesn't freshen `&` or `'` vars | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.6 |
| MTT-TI-012 | Concurrency | `if` drops nondet condition results | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.7 |
| MTT-TI-013 | MORK | `lookup` syntactic heuristic not actual query | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.8 |
| MTT-TI-014 | MORK | `coalg` is a no-op placeholder | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.9 |
| MTT-TI-015 | Set-ops | Set ops entirely missing in JIT-fork (canonical has them) | T0 first-implementation needed (JIT-fork) | T1, T2, T3 (after T0 lands) | K.1.10 |
| MTT-TI-016 | MORK | `exec` consequent first-match-only loses nondet | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.11 |
| MTT-TI-017 | List-ops | `max-atom`/`min-atom` reject Float | T0 (gold standard) | T1, T2, T3 (after T0 fix) | K.1.12 |

#### T1-only divergences

| ID | Area | Divergence | Fix tier | App K ref |
|----|------|------------|----------|-----------|
| MTT-TI-018 | Arithmetic | T1 raises VmError on div-by-zero (not Error atom) | T1 | K.2.1 |
| MTT-TI-019 | Arithmetic | T1 no Float/mixed promotion | T1 | K.2.2 |
| MTT-TI-020 | MORK | T1 has no MORK form compilation path | T1 | K.2.5 |
| MTT-TI-021 | Compiler | T1 compiler doesn't emit DefineRule for `(= ...)` | T1 | K.2.6 |
| MTT-TI-022 | Dispatch | T1 op_dispatch_rules no specificity filter | T1 | K.2.7 |
| MTT-TI-023 | Control | T1 op_tail_call drops nondet | T1 | K.2.8 |
| MTT-TI-024 | Errors | T1 errors not first-class values | T1 | K.2.11 |

#### T2/T3 (JIT) divergences

| ID | Area | Divergence | Fix tier | App K ref |
|----|------|------------|----------|-----------|
| MTT-TI-025 | Comparison | JIT `Eq` is bit-equality, not numeric/structural | T2+T3 | K.3.3 |
| MTT-TI-026 | Control | JIT `if` doesn't propagate Error condition | T2+T3 | K.3.8 |
| MTT-TI-027 | Matching | JIT pattern-match breadth gap (no Float, no `&y`/`'z`) | T2+T3 | K.3.9 |
| MTT-TI-028 | Bindings | JIT binding-hash collision risk (DJB-31 truncated to u32) | T3 | K.3.10 |

### I.3.2 Pre-existing tier rows update note [N]

The pre-existing tier rows MTT-TI-001..006 require corrections per the audit:

- **MTT-TI-001 (Empty annihilation)**: existing row says "T0/T1 canonical Empty annihilation". Audit confirms T0 lacks this implementation entirely (BUG-T0-001). After fix, T0 has Empty annihilation under HE-compat; canonical drops via `K-Drop`. Update existing row to clarify pre-fix vs post-fix state.
- **MTT-TI-002 (Ext-5 string lex)**: existing row says T0/T1 canonical. Audit shows T1 simply aborts on string compare. Update existing row.
- **MTT-TI-003 (Ext-6 Cartesian)**: same shape as TI-001. Update.
- **MTT-TI-004 (MORK forms not in T2/T3)**: existing row says "bail to T0". T1 also lacks MORK compilation (K.2.5); update.
- **MTT-TI-005 (NaN-boxing)**: existing row says "representation only". Audit confirms; minor performance + interaction with K.3.3 Eq bug noted.
- **MTT-TI-006 (Memo cache)**: existing row says host-dependent. Audit confirms `jit_runtime_eval_memo` is no-op stub (K.3.12); spec interpretation unchanged.

## I.4 Spec-side reconciliation notes [I]

### MTT-HE-019 — `unique-atom` alpha vs structural

`metta-specification/spec/12-stdlib-atoms.md` says `unique-atom` uses
"structural equality"; HE source uses `atoms_are_equivalent` (alpha). This
is a **drift in metta-spec text vs HE source**. MeTTaTron follows HE source
behaviour (alpha), classifying as `same` for HE comparison; the metta-spec
text drift is noted in metta-spec's `E-source-map.md` §E.9.

### MTT-HE-NA1 — Float ULP differences in n-ary fold

The order of `(+ a b c)` evaluation matters by IEEE 754 ULPs only. The
comparator should accept ULP-level differences as `text-cosmetic`. The
spec defers a precise tolerance specification to v1.1.

## I.5 Initial inventory summary

- 21 HE-axis entries (MTT-HE-001..021 + named extensions)
- 15 PeTTa-axis entries (MTT-PT-001..013 + V1, S1)
- **28 tier-internal entries** (MTT-TI-001..028) — augmented from 6 by App K tier-alignment audit (2026-05-08)
- 4 Rholang-bridge entries (MTT-RH-CS1, MTT-RH-EL1, MTT-RH-MM1; MTT-HE-021)
- **Total: ~68 entries** post-audit.

### Test-status notes [I]

The regression-test column references `tests/mettatron_extensions_regression.rs::ext{N}_*` test families. As of `mettatron-spec-1.0.0-draft`:

| Ext | Test status |
|-----|-------------|
| Ext-1 | **Deferred** — no `ext1_*` tests. Per regression file lines 40-42: "syntax for invoking `(empty)` varies; deferred to follow-up." |
| Ext-2 | **Deferred** — same comment lines 40-42: "Ext-2 (get-metatype Error) likewise — needs a careful syntactic test." |
| Ext-3 | **Pinned** — `ext3_add_with_empty_returns_empty_branch`, `ext3_lt_with_empty_returns_empty_branch` (lines 48-59). |
| Ext-4 | **Pinned** — three tests at lines 65-84. |
| Ext-5 | **Pinned** — four tests at lines 90-116. |
| Ext-6 | **Deferred** — file lines 122-124: "Ext-6 cartesian-product over superpose: superpose syntax may vary ... Deferred to follow-up." |
| Ext-7 | **Pinned** — three tests at lines 136-183. |

The M11 conformance tests stand in for the deferred Ext-1, Ext-2, Ext-6 regressions until the syntactic-test issues are resolved.

## I.6 Cross-spec parity table [I]

For each `PHE-NNN` row in `petta-specification/spec/C-he-differences.md`:

| PHE row | MeTTaTron-side analog | Notes |
|---------|----------------------|-------|
| PHE-001 (Execution model) | MTT-PT-001 | Both alternative implementations of HE |
| PHE-002 (Variables) | MTT-PT-002 | Both have observation-equivalent vars after alpha |
| PHE-003 (Failure) | MTT-PT-003 | MeTTaTron uses Empty sentinel; PeTTa uses branch failure |
| PHE-004 (Symbols metatype) | MTT-HE-001, 002 | MeTTaTron's Ext-1, Ext-2 |
| PHE-005 (`eval`) | (no MTT-PT row yet) | MeTTaTron `eval` is direct kernel form (§06.5.1); PeTTa re-translates. Both observation-equivalent on result-shape. Future row may be added if conformance tests find a divergence. |
| PHE-006 (`chain` / `let`) | (no MTT-PT row yet — MTT-PT-006 is RNG, not chain/let) | MeTTaTron `chain`/`let` are direct trampoline steps (`sexpr.rs:511,635`); PeTTa elaborates via Prolog goals + bindings. Both observation-equivalent on result-shape. The MTT-PT mapping omitted PHE-006 because the chain/let semantics agree at observation level; future row may be added if a concrete divergence is identified. |
| PHE-007 (`case` default) | (no MTT-PT row yet) | MeTTaTron `case` honors `(Empty default)` per `sexpr.rs:593-633`; PeTTa's `case` is structurally similar. Future row may be added if a concrete divergence is identified. |
| PHE-008 (Type system) | MTT-PT-004, MTT-HE-T1 | All three differ |
| PHE-009 (Errors) | MTT-PT-005 | MeTTaTron is closer to HE shape than PeTTa |
| PHE-010 (Imports) | ~~MTT-PT-009 (deprecated)~~ — see `MTT-PT-009_dep` | Earlier draft claimed `git-import!` is MeTTaTron-only; PeTTa source `PeTTa/lib/lib_import.pl:53-92` confirms PeTTa also implements `git-import!`. Both implementations agree at the observation layer modulo network-availability errors; row reclassified `same`. |
| PHE-011 (Random) | MTT-PT-006 | Both depend on host RNG |
| PHE-012 (Side effects) | MTT-PT-005, MTT-HE-021 | All three have effect channels |
| PHE-013 (Printing) | MTT-HE-S1, MTT-HE-CO1 | Levenshtein suggestion is MTT-only |

## I.7 Cross-references

- §00.13 Three-axis bisimilarity at a glance.
- §10 Bisimilarity overview (navigation).
- §20 Bisimilarity canonical (R.1-R.5 framework).
- §21 Conformance test categories.
- §C App Errors.
- **§J Three-Way Alignment Matrix** — concept-keyed cross-walk of every row in this appendix to MeTTa-HE §E.9.2 and PeTTa App C, with three pair-wise classifications (`he_pt_class`, `he_mtt_class`, `pt_mtt_class`).
- `metta-specification/spec/E-source-map.md` (HE-side discrepancies).
- `petta-specification/spec/C-he-differences.md` (PeTTa-side ledger).

## I.9 Forward link to App J [I]

Every row in this appendix corresponds to one or more rows in `spec/J-three-way-alignment.md`. The mapping is by `divergence_ids` column in App J: each App J row lists the App I, PHE, and HE§E.9.2 IDs that motivated it. Coverage is asserted by `verification/three_way_align.py --check` (Phase A1 of the 3-way bisimilarity workstream); the script rejects orphan IDs.

App J is the **post-rebase** view (PT-canonical). App I rows that change classification post-rebase are noted in their `Class` column and cross-walked in App J `pair_*_class` columns.

## I.8 Maintenance contract [N]

Every code change in `MeTTa-Compiler/` that produces a new observable
divergence MUST add a row to this appendix. The verification harness
`bisim-class-check.py` rejects pull requests that introduce un-classified
divergences.

## I.11 V5/V6 spec-clarification AUDIT IDs cross-walk [N, W2.11]

The verification audit (Iteration 1, V5 + V6) introduced 9 AUDIT IDs into the PeTTa and HE spec text. These are **spec-clarifications, not behavioral divergences** — the spec was under-specified, and the audit added normative clarification. They are tracked here for cross-walk completeness so harness consumers can map an observed-classification anomaly to a known spec-clarification.

| AUDIT ID | Type | Spec location | Affected concept (App J) | Cross-walk |
|---|---|---|---|---|
| PT-AUDIT-003 | semantic-divergence | `petta-specification/spec/04-translation-semantics.md` table row `match` | `MATCH-JUDGMENT` | App J §J.4 row's `divergence_ids` should include `PT-AUDIT-003` |
| PT-AUDIT-004 | spec-over | `petta-specification/spec/12-builtin-reference.md` row `add-translator-rule!` | (no App J row; new concept) | New App J row `TRANSLATOR-RULE-VAR-HOOK` recommended |
| PT-AUDIT-016 | completeness-gap | `petta-specification/spec/06-builtins.md §6.8.1` | (no App J row; new concept) | New App J row `UNIFY-CLAUSE-ORDER-IMPORT` recommended |
| PT-AUDIT-020 | completeness-gap | `petta-specification/spec/04-translation-semantics.md` table row `transaction` | (no App J row; new concept) | New App J row `TRANSACTION-ONCE` recommended |
| PT-AUDIT-021 | completeness-gap | `petta-specification/spec/12-builtin-reference.md` rows `foldl-atom`/`map-atom` | (no App J row; new concept) | New App J row `FOLDL-ARITH-COERCION` recommended |
| HE-AUDIT-009 | spec-under | `metta-specification/spec/06-kernel-semantics.md §6.3.3` | `KERNEL-FRAME-DEPTH` (App J §J.6) | App J row's `divergence_ids` should include `HE-AUDIT-009` |
| HE-AUDIT-010 | spec-under | `metta-specification/spec/06-kernel-semantics.md §6.7.1` | `KERNEL-UNIFY` (App J §J.6) | App J row's `divergence_ids` should include `HE-AUDIT-010` |
| HE-AUDIT-012 | spec-under | `metta-specification/spec/04-matching.md §4.1.1` | `MATCH-CUSTOM-ASYM` (App J §J.4) | App J row's `divergence_ids` should include `HE-AUDIT-012` |
| HE-AUDIT-015 | completeness-gap | `metta-specification/spec/13-stdlib-arithmetic.md §13.5.1` | `ARITH-NAN-INF` (App J §J.12) | App J row's `divergence_ids` should include `HE-AUDIT-015` |

Each AUDIT ID has [N] normative status in its referenced spec section. The harness `verification/proptest_sweep.py` exercises programs touching these spec areas; observed classifications can be cross-referenced against the AUDIT ID via this table.

## I.12 Untreated under-specifications (MTT-AUDIT IDs) [N, W2.12]

The V5/V6 audits patched 9 spec sections (5 PT, 4 HE). Spot-checks of untouched chapters surfaced 16 additional "implementation-defined" passages. Each gets an `MTT-AUDIT-NNN` ID so harness consumers can correlate an observed-classification anomaly with a known spec ambiguity.

The taxonomy: each row is either:
- **Patched** — a normative bound is added (like HE-AUDIT-009 stack-overflow ≤ 32).
- **Routed-to-AUDIT** — kept as "implementation-defined" but with explicit rationale and an AUDIT ID for tracking.
- **Intentional** — "implementation-defined" is the normative end-state (e.g., insertion-order in §5.10 is intentionally implementation-defined modulo bisim quotient).

### I.12.1 metta-specification/spec/09-modules.md (8 sites)

| AUDIT ID | Spec location | Disposition | Notes |
|---|---|---|---|
| MTT-AUDIT-MOD-001 | `09-modules.md:28` (module identity hashing) | routed-to-AUDIT | Hash function is implementation-defined; bisim quotient handles it (modulo cross-impl hash agreement on common test fixtures). |
| MTT-AUDIT-MOD-002 | `09-modules.md:33` (resource directory path) | intentional | Filesystem layout is host-dependent. |
| MTT-AUDIT-MOD-003 | `09-modules.md:105` (error message text) | intentional | Exact text is non-normative; error code structure is normative (§C). |
| MTT-AUDIT-MOD-004 | `09-modules.md:127` (Module IDs) | routed-to-AUDIT | Module ID format is implementation-defined; observable identity uses §5.10 quotient. |
| MTT-AUDIT-MOD-005 | `09-modules.md:187` (`metta.toml` keys) | routed-to-AUDIT | Catalog of recognized keys is feature-gated per §17 modules. |
| MTT-AUDIT-MOD-006 | `09-modules.md:221` (custom resources) | intentional | Extension point for impls; cannot be normatively bounded. |
| MTT-AUDIT-MOD-007 | `09-modules.md:511` (module locator backend) | intentional | git/http/local locators are impl-pluggable. |
| MTT-AUDIT-MOD-008 | `09-modules.md:590` (file format support) | intentional | `.metta` is normative; other formats are impl-pluggable. |

### I.12.2 metta-specification/spec/17-builtin-modules.md (5 sites)

| AUDIT ID | Spec location | Disposition | Notes |
|---|---|---|---|
| MTT-AUDIT-BLT-001 | `17-builtin-modules.md:186` (DAS timeout) | routed-to-AUDIT | host-scheduler-dependent per §20.12; programs MUST NOT depend on exact timeout values. |
| MTT-AUDIT-BLT-002 | `17-builtin-modules.md:196` (DAS poll budget) | routed-to-AUDIT | same as -001. |
| MTT-AUDIT-BLT-003 | `17-builtin-modules.md:336` (normative tag) | patched | Normative tag MUST be one of the documented strings (`DAS-Pending`, `DAS-Completed`, `DAS-Failed`); freedom is in their order of emission. |
| MTT-AUDIT-BLT-004 | `17-builtin-modules.md:385` (DAS subset) | routed-to-AUDIT | DAS is feature-gated (§17.4); spec covers core ops, distributed semantics is host-dependent. |
| MTT-AUDIT-BLT-005 | `17-builtin-modules.md:501` (DAS service start) | routed-to-AUDIT | startup sequence is host-dependent; observable side-effect is `(DAS-Service-Started node-id)`. |

### I.12.3 petta-specification/spec/05-evaluation.md (3 sites)

| AUDIT ID | Spec location | Disposition | Notes |
|---|---|---|---|
| MTT-AUDIT-PT-EVAL-001 | `05-evaluation.md:73` (evaluation order ambiguity) | routed-to-AUDIT | Cross-walk to `KERNEL-PLAN-LIFO` (App J §J.6); host-dependent per §20.12. |
| MTT-AUDIT-PT-EVAL-002 | `05-evaluation.md:92` (impl-specific eval depth) | routed-to-AUDIT | Cross-walk to `KERNEL-FRAME-DEPTH` (App J §J.6); use HE-AUDIT-009 bound (≤32). |
| MTT-AUDIT-PT-EVAL-003 | `05-evaluation.md:102` (cycle-detection threshold) | intentional | Implementation-defined; programs MUST NOT depend on exact threshold. |

**Total: 16 MTT-AUDIT IDs catalogued** (8 MOD + 5 BLT + 3 PT-EVAL). Each is referenced by its associated App J concept row's `divergence_ids` column where applicable, or remains in this section for tracking-only purposes when no behavioral observation is exposed.

## I.10 Post-rebase reclassification [N]

After the MeTTaTron-on-PeTTa re-base completes (Workstream C of the 3-way bisimilarity workstream), every row in this appendix gets a new classification reflecting that PeTTa is now MTT's canonical semantic anchor. The pre-rebase Class column in §I.1–§I.3 retains historical and HE-compat-profile-relative meaning; the post-rebase classification below is the canonical one.

The classification triple is `(he_mtt_class, pt_mtt_class, he_pt_class)` per the App J schema. Where the original Class column tracked only MTT-vs-comparison (HE for §I.1, PeTTa for §I.2, lower-tier for §I.3), this section gives the full triple.

### I.10.0 Feasibility taxonomy [N]

Per V3 verification update (2026-05-08), every reclassified row carries a **feasibility** annotation in §I.10.7 below (renumbered from §I.10.5 in W2.1 to avoid duplicate-heading collision). The taxonomy:

- **`extant`** — the cited feature is implemented in the JIT-fork (`MeTTa-Compiler-JIT/`). The reclassification describes what code actually does. Empirically verifiable by running the impl.
- **`pending`** — the feature is documented in spec but **not implemented in JIT-fork** (canonical impl in `MeTTa-Compiler/` may have it). The reclassification describes intended canonical behavior; JIT-fork must catch up per Workstream C11.
- **`stub`** — the feature has a partial / placeholder implementation in JIT-fork (e.g., `coalg` returns its argument unchanged; `lookup` uses a syntactic heuristic). Not buggy in the "wrong-output" sense — the implementation is intentionally a no-op pending real semantics.
- **`extant-but-buggy`** — the feature is implemented but has documented divergences from spec per App K (e.g., Empty annihilation missing from arithmetic ops despite the file existing). Bug-fix path is App K K.1.x.

Feasibility is informative; it does not change the normative classification triple but flags rows where the reclassification is grounded vs. aspirational.

### I.10.1 HE-axis rows after re-base (App I §I.1 entries)

| ID | Pre-rebase Class | Post-rebase `he_mtt` | Post-rebase `pt_mtt` | Post-rebase `he_pt` | Disposition |
|---|---|---|---|---|---|
| MTT-HE-001 | mettatron-semantic-extension | feature-gated (HE-compat) | feature-gated | petta-semantic-difference→`feature-gated` | Ext-1 retained behind `--feature he-compat`; PHE-004 covers PT `Grounded` metatype |
| MTT-HE-002 | mettatron-semantic-extension | feature-gated (HE-compat) | feature-gated | feature-gated | Ext-2 same disposition as Ext-1 |
| MTT-HE-003 | mettatron-semantic-extension | feature-gated (HE-compat) | same | petta-semantic-difference→`feature-gated` | Ext-3 Empty annihilation removed from canonical; HE-compat retains; PT canonical = branch failure |
| MTT-HE-004 | mettatron-semantic-extension | mettatron-semantic-extension | same | feature-gated | Unary minus is canonical (PT-aligned); HE retains strict 2-ary |
| MTT-HE-005 | mettatron-semantic-extension | mettatron-semantic-extension | same | feature-gated | String lex compare is canonical (PT-aligned); HE retains IncorrectArgument |
| MTT-HE-006 | mettatron-semantic-extension | feature-gated (HE-compat) | same | petta-semantic-difference→`feature-gated` | Ext-6 Cartesian removed from canonical; emerges via disjunction translation |
| MTT-HE-007 | mettatron-semantic-extension | mettatron-semantic-extension | same | feature-gated | `struct-unique-atom` retained as canonical; HE has only `unique-atom` (alpha) |
| MTT-HE-008 | text-cosmetic | text-cosmetic | text-cosmetic | text-cosmetic | `!` directive cosmetic, unchanged |
| MTT-HE-009 | text-cosmetic | text-cosmetic | text-cosmetic | text-cosmetic | `'expr` reader macro cosmetic; `(quote ...)` is canonical for both |
| MTT-HE-V1 | mettatron-semantic-extension | mettatron-semantic-extension | mettatron-semantic-extension | n/a | `&y` space-ref sigil MTT-only; PT vars are `$`-only |
| MTT-HE-V2 | mettatron-semantic-extension | mettatron-semantic-extension | mettatron-semantic-extension | n/a | `_` wildcard sigil MTT-only |
| MTT-HE-V3 | text-cosmetic | text-cosmetic | text-cosmetic | n/a | `'name` quote sigil is text-cosmetic |
| MTT-HE-V4 | mettatron-semantic-extension | mettatron-semantic-extension | mettatron-semantic-extension | n/a | Anonymous wildcard MTT-only |
| MTT-HE-S1 | text-cosmetic | text-cosmetic | text-cosmetic | n/a | "Did you mean?" hint cosmetic |
| MTT-HE-010 | mork-form-only | mork-form-only | mork-form-only | n/a | `(exec p A C)` MTT-only |
| MTT-HE-011 | mork-form-only | mork-form-only | mork-form-only | n/a | `(coalg pat templates)` MTT-only |
| MTT-HE-012 | mork-form-only | mork-form-only | mork-form-only | n/a | `(lookup cond yes no)` MTT-only |
| MTT-HE-013 | mork-form-only | mork-form-only | mork-form-only | n/a | `(rulify head body)` MTT-only |
| MTT-HE-CJ1 | mettatron-semantic-extension | mettatron-semantic-extension | mettatron-semantic-extension | n/a | Conjunction value variant MTT-only |
| MTT-HE-014 | he-compat-library-gap | feature-gated (HE-compat) | same | petta-semantic-difference→`he-compat-library-gap` | `reduce` shim removed; PT-canonical `reduce` is the shape |
| MTT-HE-015 | he-compat-library-gap | feature-gated (HE-compat) | same | petta-semantic-difference→`he-compat-library-gap` | `progn` shim removed; PT-canonical `progn` is the shape |
| MTT-HE-NA1 | text-cosmetic | text-cosmetic | text-cosmetic | text-cosmetic | n-ary fold ULP differences |
| MTT-HE-016 | mettatron-semantic-extension (gated) | mettatron-semantic-extension (gated) | same (PT has `git-import!`) | feature-gated | `git-import!` retained; PT has equivalent in `lib_import.pl` |
| MTT-HE-M1 | mettatron-semantic-extension | mettatron-semantic-extension | mettatron-semantic-extension | n/a | `metta.toml` manifest MTT-only |
| MTT-HE-M2 | feature-gated | feature-gated | feature-gated | n/a | `--strict-mode` CLI flag |
| MTT-HE-T1 | mettatron-semantic-restriction | mettatron-semantic-restriction (HE-vs-MTT) | same | petta-semantic-difference→`mettatron-semantic-restriction` | Type system narrower than HE bidirectional; PT canonical predicate-style adopted |
| MTT-HE-017 | mettatron-semantic-extension | feature-gated (HE-compat) | same | feature-gated | Type-fixpoint pass moved to HE-compat |
| ~~MTT-HE-018~~ | deprecated | same | same | same | (No specificity filter; reclassified `same` pre-rebase) |
| MTT-HE-019 | same | mettatron-semantic-restriction (post-rebase) | same | petta-semantic-difference→`mettatron-semantic-restriction` | Bidirectional matching narrowed to PT unification; HE retains broader matching under HE-compat |
| MTT-HE-020 | host-dependent | host-dependent | host-dependent | n/a | `(memo-stats h)` MTT-only |
| MTT-HE-G1 | feature-gated | feature-gated | feature-gated | n/a | `(FeatureNotEnabled gate)` MTT-only |
| MTT-HE-CO1 | host-scheduler-dependent | host-scheduler-dependent | host-scheduler-dependent | host-scheduler-dependent | P²-priority pool ordering |
| MTT-HE-021 | rholang-only | rholang-only | rholang-only | n/a | RSpace events MTT-only |
| MTT-RH-CS1 | rholang-only | rholang-only | rholang-only | n/a | `compile_safe` JSON contract MTT-only |
| MTT-RH-EL1 | rholang-only | rholang-only | rholang-only | n/a | EList round-trip rule MTT-only |
| MTT-RH-MM1 | rholang-only | rholang-only | rholang-only | n/a | MTTS/MTTL byte serialization MTT-only |

### I.10.2 PT-axis rows after re-base (App I §I.2 entries)

After re-base, most MTT-PT rows flip to `same` — MTT realizes PT semantics observationally. The substrate difference (SECK + MM2-on-MORK vs WAM + dynamic-DB) is `host-dependent` where observable, `same` where unobservable.

| ID | Pre-rebase Class | Post-rebase `pt_mtt` | Post-rebase `he_mtt` | Post-rebase `he_pt` | Disposition |
|---|---|---|---|---|---|
| MTT-PT-001 | mettatron-semantic-extension | same (post-rebase) | mettatron-semantic-extension (HE differs) | petta-semantic-difference→`mettatron-semantic-extension` | Architecture: MTT SECK-with-MM2-on-MORK is observation-equivalent to PT WAM-on-SLD; substrate is `host-dependent` only when observable |
| MTT-PT-002 | same after alpha | same | same | same after α/display | Unchanged |
| MTT-PT-003 | mettatron-semantic-extension | same | feature-gated (HE-compat) | petta-semantic-difference→`feature-gated` | Branch failure adopted as canonical; HE Empty/NotReducible retained under HE-compat |
| ~~MTT-PT-V1~~ | deprecated | same | same | same | (PeTTa parser only treats `$`-prefix as var; reclassified `same`) |
| MTT-PT-004 | mettatron-semantic-extension | same | mettatron-semantic-restriction (post-rebase) | petta-semantic-difference→`mettatron-semantic-restriction` | Prolog-predicate types adopted; HE bidirectional retained under HE-compat |
| MTT-PT-005 | mettatron-semantic-extension | same | mettatron-semantic-restriction (post-rebase) | petta-semantic-difference→`mettatron-semantic-restriction` | `(Error Type Ctx)` shape adopted |
| MTT-PT-006 | host-scheduler-dependent | host-scheduler-dependent | feature-gated | host-scheduler-dependent | RNG is host-scheduler-dependent on both sides |
| MTT-PT-007 | mork-form-only | mork-form-only | mork-form-only | n/a | MORK forms unchanged |
| MTT-PT-008 | mixed | `same` (`struct-unique-atom`) / `mettatron-semantic-extension` (`unique-atom`) | mettatron-semantic-extension | feature-gated | Set-ops mixed — both forms retained |
| ~~MTT-PT-009~~ | deprecated | same | mettatron-semantic-extension (HE has no `git-import!`) | feature-gated | (PT has `git-import!`; reclassified `same`) |
| MTT-PT-010 | host-scheduler-dependent | host-scheduler-dependent | host-scheduler-dependent | host-scheduler-dependent | Concurrency: Tokio (MTT) vs SWI threads (PT) |
| MTT-PT-011 | rholang-only | rholang-only | rholang-only | n/a | Rholang bridge MTT-only |
| MTT-PT-012 | text-cosmetic | text-cosmetic | text-cosmetic | text-cosmetic | `!` directive surface |
| MTT-PT-013 | text-cosmetic | text-cosmetic | text-cosmetic | text-cosmetic | `'expr` reader macro |
| MTT-PT-S1 | same modulo §5.10 | same modulo §5.10 | same modulo §5.10 | same modulo §5.10 | Spaces: MORK-trie (MTT) vs SWI dynamic predicates (PT); insertion-order quotient |

### I.10.3 Tier-internal rows after re-base (App I §I.3 entries)

Tier rows are intra-MTT and unchanged across implementation substrate, but their relationship to "canonical" changes when the canonical kernel changes.

| ID | Pre-rebase Class | Post-rebase | Disposition |
|---|---|---|---|
| MTT-TI-001 | tier-divergent | tier-divergent (HE-compat profile only) | T2/T3 partial Empty annihilation only matters when HE-compat is on; canonical (PT) has branch failure at all tiers |
| MTT-TI-002 | tier-divergent | tier-divergent | T2/T3 string lex compare partial; canonical is string lex |
| MTT-TI-003 | tier-divergent | tier-divergent (HE-compat profile only) | T2/T3 Cartesian partial; canonical (PT) uses disjunction |
| MTT-TI-004 | tier-divergent | tier-divergent | MORK forms not implemented in T2/T3; bail to T0/T1 |
| MTT-TI-005 | same (representation only) | same | NaN-boxing unchanged |
| MTT-TI-006 | host-dependent | host-dependent | Per-tier memo cache state unchanged |
| MTT-TI-007 | tier-divergent | tier-divergent | T0 Empty annihilation bug (§I.3.1) |
| MTT-TI-008 | tier-divergent | tier-divergent | T0 Float EPSILON-equality (§I.3.1) |
| MTT-TI-009 | tier-divergent | tier-divergent | T0 modulo Float (§I.3.1) |
| MTT-TI-010 | tier-divergent | tier-divergent | T0 pattern repeated-var (§I.3.1) |
| MTT-TI-011 | tier-divergent | tier-divergent | T0 sealed sigil (§I.3.1) |
| MTT-TI-012 | tier-divergent | tier-divergent | T0 if non-det drop (§I.3.1) |
| MTT-TI-013 | tier-divergent | tier-divergent | T0 lookup heuristic (§I.3.1) |
| MTT-TI-014 | tier-divergent | tier-divergent | T0 coalg no-op (§I.3.1) |
| MTT-TI-015 | tier-divergent | tier-divergent | T0 set ops missing (§I.3.1) |
| MTT-TI-016 | tier-divergent | tier-divergent | T0 exec first-match (§I.3.1) |
| MTT-TI-017 | tier-divergent | tier-divergent | T0 max-atom Float (§I.3.1) |
| MTT-TI-018 | tier-divergent | tier-divergent | T1 div-by-zero (§I.3.1) |
| MTT-TI-019 | tier-divergent | tier-divergent | T1 no Float promotion (§I.3.1) |
| MTT-TI-020 | tier-divergent | tier-divergent | T1 no MORK compile (§I.3.1) |
| MTT-TI-021 | tier-divergent | tier-divergent | T1 no DefineRule (§I.3.1) |
| MTT-TI-022 | tier-divergent | tier-divergent | T1 no specificity (§I.3.1) |
| MTT-TI-023 | tier-divergent | tier-divergent | T1 op_tail_call drops (§I.3.1) |
| MTT-TI-024 | tier-divergent | tier-divergent | T1 errors not values (§I.3.1) |
| MTT-TI-025 | tier-divergent | tier-divergent | JIT bit-Eq (§I.3.1) |
| MTT-TI-026 | tier-divergent | tier-divergent | JIT if no Error propag (§I.3.1) |
| MTT-TI-027 | tier-divergent | tier-divergent | JIT match breadth (§I.3.1) |
| MTT-TI-028 | tier-divergent | tier-divergent | JIT bind hash (§I.3.1) |

### I.10.7 Feasibility annotations per row [N]

The feasibility of each reclassified row, against the JIT-fork (`MeTTa-Compiler-JIT/`):

#### HE-axis rows (§I.10.1)

| ID | Feasibility | Notes |
|---|---|---|
| MTT-HE-001 | pending | `eval/trampoline/eval_loop.rs:12365-12410` cited; file does not exist in JIT-fork |
| MTT-HE-002 | pending | same as -001 |
| MTT-HE-003 | extant-but-buggy | `arithmetic.rs` exists; Empty annihilation absent per App K BUG-T0-001 |
| MTT-HE-004 | extant-but-buggy | unary minus path at `arithmetic.rs:124-169`; partial per App K BUG-T0-005 |
| MTT-HE-005 | extant | `comparison.rs:191-200` Ext-5 path present |
| MTT-HE-006 | extant-but-buggy | Cartesian outer loop in `arithmetic.rs:73-103` per App K (Ext-6) |
| MTT-HE-007 | pending | `set_ops.rs` does not exist in JIT-fork (App K BUG-T0-012) |
| MTT-HE-008 | extant | parser cosmetic; `parser/mod.rs` exists |
| MTT-HE-009 | extant | parser cosmetic |
| MTT-HE-V1 | extant | `&y` sigil parser path present |
| MTT-HE-V2 | extant | `_` wildcard parser path present |
| MTT-HE-V3 | extant | `'name` quote sigil parser path |
| MTT-HE-V4 | extant | anonymous wildcard parser path |
| MTT-HE-S1 | extant | `fuzzy_match/` Levenshtein hint impl present |
| MTT-HE-010 | extant-but-buggy | `(exec p A C)` partial impl per App K K.1.11 BUG-T0-013 (consequent first-match-only) |
| MTT-HE-011 | stub | `coalg` is no-op placeholder per App K K.1.9 BUG-T0-011 |
| MTT-HE-012 | stub | `lookup` syntactic heuristic per App K K.1.8 BUG-T0-010 |
| MTT-HE-013 | extant | `rulify` is implemented |
| MTT-HE-CJ1 | extant | `Conjunction` enum variant present in `models/metta_value.rs` |
| MTT-HE-014 | extant | `parser/desugar.rs` `reduce` desugar |
| MTT-HE-015 | extant | `parser/desugar.rs` `progn` desugar |
| MTT-HE-NA1 | extant | n-ary fold in `arithmetic.rs` |
| MTT-HE-016 | extant | `eval/git_import.rs` present |
| MTT-HE-M1 | extant | `modules/` package manifest |
| MTT-HE-M2 | extant | `--strict-mode` CLI in `main.rs` |
| MTT-HE-T1 | extant-but-buggy | `eval/types.rs` exists; assertion-based system per spec |
| MTT-HE-017 | pending | `eval/type_fixpoint.rs` does not exist in JIT-fork |
| ~~MTT-HE-018~~ | extant | deprecation marker; behavior verified per `rule_management.rs:240-244` |
| MTT-HE-019 | extant | `eval/space_match.rs`, `eval/pattern.rs` |
| MTT-HE-020 | extant | `bytecode/memo_cache.rs` |
| MTT-HE-G1 | extant | `(FeatureNotEnabled gate)` error code |
| MTT-HE-CO1 | extant | `priority_scheduler.rs` |
| MTT-HE-021 | extant | `rholang_integration.rs` |
| MTT-RH-CS1 | extant | `compile_safe` JSON contract |
| MTT-RH-EL1 | extant | EList round-trip |
| MTT-RH-MM1 | extant | MTTS/MTTL byte serialization |

#### PT-axis rows (§I.10.2)

| ID | Feasibility | Notes |
|---|---|---|
| MTT-PT-001 | pending | "Direct evaluator (SECK + JIT)" — JIT-fork SECK has only ~7 kontinuation variants vs. spec's full 66; canonical SECK is in mech (`Seck.v`) but not impl |
| MTT-PT-002 | extant | parser var sigil |
| MTT-PT-003 | extant-but-buggy | `Empty` atom present; annihilation missing in arith per App K |
| ~~MTT-PT-V1~~ | extant | deprecation marker |
| MTT-PT-004 | extant-but-buggy | `eval/types.rs` partial |
| MTT-PT-005 | extant | `(Error ..)` first-class atom in `models/metta_value.rs` |
| MTT-PT-006 | extant | `grounded/random.rs` |
| MTT-PT-007 | extant-but-buggy | MORK forms partial per App K K.1.8/K.1.9/K.1.10 |
| MTT-PT-008 | pending (`struct-unique`) / extant (`unique-atom` would be in canonical only) | set ops missing in JIT-fork |
| ~~MTT-PT-009~~ | extant | git-import! present in both (chains to MTT-HE-016: `eval/git_import.rs` extant in MTT) |
| MTT-PT-010 | extant | `priority_scheduler.rs` |
| MTT-PT-011 | extant | `rholang_integration.rs` |
| MTT-PT-012 | extant | parser surface |
| MTT-PT-013 | extant | quote/unquote in both |
| MTT-PT-S1 | extant | `wide_mork/` directory |

#### Tier-internal rows (§I.10.3)

| ID | Feasibility | Notes |
|---|---|---|
| MTT-TI-001 | extant-but-buggy | T2/T3 partial in `bytecode/jit/runtime/arithmetic.rs` |
| MTT-TI-002 | extant-but-buggy | T2/T3 string-lex partial; T0/T1 also missing per audit |
| MTT-TI-003 | extant-but-buggy | T2/T3 Cartesian partial |
| MTT-TI-004 | stub | T2/T3 MORK bail; runtime helpers absent |
| MTT-TI-005 | extant | NaN-boxing in `bytecode/jit/types/` |
| MTT-TI-006 | stub | `jit_runtime_eval_memo` is no-op placeholder per App K K.3.12 |

#### Newly-added tier-internal rows (§I.3.1) — per W2.2 row-level annotations

T0 internal bugs (App K §K.1):

| ID | Feasibility | Notes |
|---|---|---|
| MTT-TI-007 | extant-but-buggy | Empty annihilation site exists at `arithmetic.rs:71-82, 144-156, 217-229`; missing the matches-Empty arm per App K BUG-T0-001 |
| MTT-TI-008 | extant-but-buggy | Float `==` uses EPSILON at `comparison.rs:222-224`; should be bare `f64==` per App K BUG-T0-003 |
| MTT-TI-009 | extant-but-buggy | Modulo at `arithmetic.rs:343-360` accepts only Long×Long; missing Float promotion |
| MTT-TI-010 | extant-but-buggy | Pattern repeated-var uses PartialEq at `eval/pattern.rs:75-77`; should unify recursively |
| MTT-TI-011 | extant-but-buggy | `sealed` checks `$`-only at `eval/bindings/unify.rs:282-283, 297` |
| MTT-TI-012 | extant-but-buggy | `if` takes `cond_results.first()` at `eval/control_flow.rs:38-61, 94-113` |
| MTT-TI-013 | stub | `lookup` syntactic heuristic at `eval/mork_forms.rs:488-506`; never queries space |
| MTT-TI-014 | stub | `coalg` no-op placeholder at `eval/mork_forms.rs:430-438` |
| MTT-TI-015 | pending | `set_ops.rs` does not exist in JIT-fork |
| MTT-TI-016 | extant-but-buggy | `exec` consequent first-match-only at `eval/mork_forms.rs:266-278` |
| MTT-TI-017 | extant-but-buggy | `max-atom` Long-only at `eval/list_ops/basic.rs:241-267` |

T1-only divergences (App K §K.2):

| ID | Feasibility | Notes |
|---|---|---|
| MTT-TI-018 | extant-but-buggy | T1 raises VmError at `bytecode/vm/arithmetic.rs:50, 67, 110` |
| MTT-TI-019 | extant-but-buggy | T1 Long-only at `bytecode/vm/arithmetic.rs:13-44`; Pow `wrapping_mul` overflow |
| MTT-TI-020 | pending | T1 `bytecode/compiler/mod.rs` has no `exec`/`coalg`/`lookup`/`rulify` matches |
| MTT-TI-021 | extant-but-buggy | T1 `bytecode/compiler/mod.rs:749-758` emits literal SExpr for `=`; never DefineRule |
| MTT-TI-022 | extant-but-buggy | T1 `bytecode/vm/environment_ops.rs:142-189` no specificity filter |
| MTT-TI-023 | extant-but-buggy | T1 `bytecode/vm/control_flow.rs:217-220` TODO: drops nondet |
| MTT-TI-024 | extant-but-buggy | T1 returns Err(VmError) instead of pushing Error atom; no opcode for runtime error→atom |

T2/T3 (JIT) divergences (App K §K.3):

| ID | Feasibility | Notes |
|---|---|---|
| MTT-TI-025 | extant-but-buggy | JIT `Eq` is bit-equality at `bytecode/jit/handlers/comparison.rs:155-165` |
| MTT-TI-026 | extant-but-buggy | JIT `if` at `bytecode/jit/runtime/special_forms.rs:55-77` no Error propagation |
| MTT-TI-027 | extant-but-buggy | JIT pattern at `bytecode/jit/runtime/space_ops.rs:432-465` missing Float/sigils |
| MTT-TI-028 | extant-but-buggy | JIT binding hash at `bytecode/jit/runtime/space_ops.rs:404-412` truncated DJB-31 |

### I.10.4 PHE → post-rebase reconciliation [reordered: now appears before §I.10.5/.6/.7 in V2-iter2/W2.1]

After re-base, the PHE rows in `petta-specification/spec/C-he-differences.md` re-classify as follows from MTT's perspective:

| PHE row | Pre-rebase MTT-vs-PT | Post-rebase MTT-vs-PT | Pre-rebase MTT-vs-HE | Post-rebase MTT-vs-HE |
|---|---|---|---|---|
| PHE-001 (Execution model) | mettatron-semantic-extension | same | n/a | mettatron-semantic-extension (HE differs) |
| PHE-002 (Variables) | same after α | same after α | same | same |
| PHE-003 (Failure) | mettatron-semantic-extension | same | n/a | feature-gated (HE-compat retains Empty) |
| PHE-004 (Symbols metatype) | covered by MTT-HE-001/002 | feature-gated | n/a | feature-gated |
| PHE-005 (`eval`) | (no MTT-PT row) | same | n/a | mettatron-semantic-extension (HE differs) |
| PHE-006 (`chain`/`let`) | (no MTT-PT row) | same | n/a | mettatron-semantic-extension (HE differs) |
| PHE-007 (`case` default) | (no MTT-PT row) | same | n/a | mettatron-semantic-extension |
| PHE-008 (Type system) | mettatron-semantic-extension | same | n/a | mettatron-semantic-restriction (HE bidirectional retained under HE-compat) |
| PHE-009 (Errors) | mettatron-semantic-extension | same | n/a | mettatron-semantic-restriction |
| PHE-010 (Imports) | covered by MTT-HE-016 | same | n/a | feature-gated (HE catalogs retained behind `--feature he-compat`; aligns with `J-three-way-alignment.md` row `MODULE-IMPORT-BASIC`) |
| PHE-011 (Random) | host-scheduler-dependent | host-scheduler-dependent | n/a | feature-gated |
| PHE-012 (Side effects) | covered by MTT-PT-005 | same | n/a | feature-gated |
| PHE-013 (Printing) | covered by MTT-HE-S1 | text-cosmetic | n/a | text-cosmetic |

### I.10.5 Inventory delta

- **Rows that flip to `same` on the PT-axis post-rebase** (MTT canonical now realizes PT semantics observationally): MTT-PT-001, MTT-PT-003, MTT-PT-004, MTT-PT-005, MTT-HE-014, MTT-HE-015. The two MTT-HE rows appear here because their `pt_mtt_class` post-rebase is `same` (PT-canonical adopted).
- **Rows that flip to `feature-gated` on the HE-axis post-rebase** (HE-aligned behavior retained behind `--feature he-compat`): MTT-HE-001, MTT-HE-002, MTT-HE-003, MTT-HE-006, MTT-HE-017, MTT-HE-014, MTT-HE-015. The two `MTT-HE-014`/`015` rows appear in **both** lists because they flip simultaneously on both axes (PT-axis to `same`, HE-axis to `feature-gated`); the dual presence is by design, not a duplication bug.
- **Rows that flip to `mettatron-semantic-restriction`** (newly narrower than HE because MTT moved with PT): MTT-HE-019, MTT-HE-T1.
- **Rows unchanged**: surface/parser cosmetics (MTT-HE-008, 009, V3, S1, NA1), MORK-only (010..013, CJ1), Rholang-only (021, RH-CS1, EL1, MM1), tier-internal (mostly), most concurrency/host rows.
- **New PT-axis classifications**: §I.10.4 backfills PHE-005, PHE-006, PHE-007 with MTT-vs-PT rows previously labeled "(no MTT-PT row yet)".

### I.10.6 Validation

`verification/three_way_align.py check` (subcommand syntax — NOT a `--check` flag) reports zero orphan ledger IDs across §I.10 and App J cross-walks. The post-rebase classification triple `(he_mtt, pt_mtt, he_pt)` matches App J's `he_pt_class` / `he_mtt_class` / `pt_mtt_class` columns row-by-row. (Earlier drafts of this section used `--check` flag-form; the actual CLI takes the subcommand `check`.)
