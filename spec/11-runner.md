# §11 — Runner

## 11.1 Top-level runner state [N]

The runner state is split across multiple structs at the source level:

- **`MettaState`** (`src/backend/models/metta_state.rs:77-83`) — two
  fields:
  - `gc_roots: Arc<MettaStateGcRoots>` — wraps `source: Vec<MettaValue>`
    (compiled program) and `output: Vec<MettaValue>` (results).
  - `environment: MettaEnvironment` — see below.
- **`GenericEnvironment`** (`src/backend/environment/core.rs:320-355`,
  re-exported as `MettaEnvironment`) — fields: `shared` (containing
  `atom_space`, `states`, `next_state_id`, `named_spaces`, `next_space_id`),
  `factory`, `shared_mapping`, `owns_data`, `modified`,
  `current_module_path`, `mork_cache_epoch`. There is **no top-level
  `pragma_table` field**, no `tier_profile` field, and no `memo_cache`
  field. (The pragma table is aspirational per §11.7; the tier profile
  and memo cache are global statics elsewhere.)
- **Tokenizer** is per-module on `MettaMod`
  (`src/backend/modules/metta_mod.rs`), not on the runner state.

Earlier drafts of this section listed a 7-field flat structure (module
context μ, active space, space registry, tokenizer table, pragma table,
tier profile, memo cache). That description is **conceptually correct**
but does not match the actual struct layout — the conceptual fields are
distributed across `MettaState` + `GenericEnvironment` + `MettaMod` +
global statics.

Reference: `src/backend/models/metta_state.rs:77-83`,
`src/backend/environment/core.rs:320-355`,
`src/backend/modules/metta_mod.rs`,
`src/repl/`, `src/main.rs`.

## 11.2 Directive dispatch loop [N]

The runner processes a stream of top-level directives:

```
for each top-level directive D in program P:
    if D is `! atom`:
        results = seck_run(atom, &self)
        emit(results)
    else (D is bare atom):
        add_atom(&self, D)
        emit_no_results()
```

`seck_run` is the SECK kernel of §06.

## 11.3 Per-directive atomicity [N]

Each top-level directive completes (including all non-deterministic results
and all type-fixpoint passes) **before** the next directive begins. This is
true at all sub-profile levels (ST and MT-*).

## 11.4 `compile_safe` never-fail contract [N, MTT]

The Rholang-bridge entry point `compile_safe(src: &str) -> MettaState`
lives at `src/rholang_integration.rs:110-128`. It returns a `MettaState`
unconditionally; on parse failure, the returned state contains a single
directive `(error "msg")` constructed via
`factory.sexpr(vec![factory.atom("error"), factory.string(&improved_msg)])`.

This contract guarantees that Rholang-side callers never panic on
malformed MeTTa source. The contract is **observable** via the
`compile_safe` JSON API and is normative when the `rholang` feature
gate is on.

App I MTT-HE-021 (Rholang JSON API), MTT-RH-CS1 (compile_safe contract).

## 11.5 REPL semantics [N]

The REPL (`src/repl/`, driven by `run_repl` at `src/main.rs:573-689`)
is built on `rustyline` with a `MettaHelper` for highlighting and
multi-line completion. It accepts:

- Single-line directives (parsed and evaluated immediately).
- Multi-line directives (when paren matching is incomplete, the REPL
  continues reading via `MettaHelper`).
- Bare exit commands `exit` and `quit` (without leading colon)
  recognized at `main.rs:602`.

Earlier drafts listed special commands `:help`, `:quit`, `:tier`, `:gc`,
`:profile` — **none of these exist** in source as of v1.0. The
colon-prefixed command surface is **future**; conforming MeTTaTron
implementations MAY add them but the spec does not require them.

REPL behaviour outside of MeTTa-source evaluation is **informative** and
not part of the conformance suite.

## 11.6 CLI entry points [I]

Actual CLI surface (parsed at `src/main.rs:96-180`):

```
mettatron [--strict-mode] [-o|--output PATH] [--sexpr] [--eval EXPR]
          [--no-gc] [--gc-stats] [--tier-stats] [--pool-stats]
          [--startup-timing] [--trace] file.metta
mettatron --repl
mettatron -v | --version
```

Flags actually implemented:
- `--strict-mode` (`main.rs:122-124`) — enables strict module mode (§09.8).
- `-o` / `--output PATH` — write output to a file.
- `--sexpr` — emit S-expression-formatted output.
- `--eval EXPR` — evaluate a single expression and exit.
- `--no-gc` — disable garbage collector.
- `--gc-stats` / `--tier-stats` / `--pool-stats` (feature-gated diagnostic flags).
- `--startup-timing` — print startup phase timings.
- `--trace` — enable verbose tracing.
- `--repl` (`main.rs:116-118`) — start REPL.
- `-v` / `--version` (`main.rs:102-105`).

Earlier drafts listed `--profile P`, `--feature F`, `--tier T` — **none
of these flags exist**. They are **future**; conforming MeTTaTron
implementations MAY add them. Tests that select profiles or features
must currently use environment variables or build-time configuration.

CLI behaviour is informative.

## 11.7 Pragma table [N, aspirational at v1.0]

Pragma values are set via `(pragma! key value)`.

> **Implementation status note [I, MTT-spec-1.0.0-draft].** As of v1.0,
> `pragma!` is a (reserved) symbol — its name is registered in
> `builtin_signatures.rs` and recognized by the scheduler / dispatch-hint
> tables, but there is **no eval-time handler** in `sexpr.rs`. The pragma
> table below describes the **target** runtime configuration surface.
> A `(pragma! key value)` directive at v1.0 falls through to user-rule
> matching → data-constructor semantics (i.e., it adds a fact to `&self`).
> Conforming MeTTaTron implementations MUST eventually wire `pragma!` to
> set runtime parameters; until then, the pragma values listed below are
> compiled-in defaults.

Standard pragmas:

| Key | Type | Default | Effect |
|-----|------|---------|--------|
| `max-stack-depth` | Long (positive) | 252 (compile-time; observed PLN Robot depth — `models/metta_value.rs:99` comment) | SECK kontinuation overflow threshold (§06.8) |
| `interpret-error` | Bool | True | Whether evaluation errors halt the run |
| `no-eval` | Bool | False | Skip evaluation of all subsequent directives |
| `memo-cache-size` | Long | 1024 | (MTT) Memo handle default cache size |
| `tier-floor` | Long ∈ {0..3} | 0 | (MTT) Minimum tier (debug/test); would be selectable via `--tier` CLI flag *[future; v1.0 has no such flag — see §11.6]* |

## 11.8 Cross-references

- §06 Kernel.
- §07 Interpreter.
- §09 Modules.
- §18 Builtin modules (memo, state).
- §24 Tiered execution.
- §25 Rholang integration.
- App I MTT-HE-021, MTT-RH-CS1.

## 11.9 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/main.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/repl/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/processing/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/rholang_integration.rs`
