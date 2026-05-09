# §09 — Modules

## 9.1 Module concept [N]

A **module** is a named, isolated `MettaValue` evaluation context with its
own default space (`&self`) and pragma table. Modules are loaded from
files (`include`, `import!`) or from git URLs (`git-import!`).

## 9.2 `include` directive [N]

```
(include path)
```

Inline-includes the source at `path`, evaluating each top-level directive
in the **current** module context. No new module is created.

## 9.3 `import!` directive [N]

> **Post-rebase note** [N]: per PHE-010 (App I §I.10), `import!`
> errors are **caught silently** post-rebase: the import branch fails
> (drops via `SECK-EVAL-DROP`) rather than emitting an Error atom.
> If you need to surface import errors, wrap with explicit `catch`.
> The pre-rebase HE-aligned behavior (Error atom propagation) is
> retained under `--feature he-compat`.
> Cross-ref `petta-specification/spec/12.1`.

```
(import! &module-ref path)
(import! path)            ; binds to &<basename(path)>
```

Loads `path` as a new module with its own `&self`, binds the resulting
space handle to `&module-ref` in the current module's space registry.

Behaviour:

- The module's `&self` is fresh.
- The module's pragma table is initialized from the parent's pragma table
  (parent fallback is preserved per metta-spec §09.6).
- Cross-module imports are tracked; cycle detection per §09.5.

## 9.4 `git-import!` directive **(MTT)**

```
(git-import! "url")
(git-import! "url" "build_cmd")
```

Fetches the module from `url` (a git remote, shallow-cloned via
`git clone --depth 1 <url>`) and loads it. The optional second argument
is a **shell command** to run in the cloned directory (e.g., `"cargo build"`),
not a commit-sha.

There is **no commit-SHA pinning** at v1.0; `git_import.rs:136-138`
hardcodes `--depth 1` shallow clone of HEAD. There is **no `&module-ref`
first argument**; the module is bound by URL-derived name.

Errors are emitted as MTT-native 2-form `(error msg detail)` (per §C.1):
free-text `(error "git-import!: failed to clone <url>" detail)` etc.
**No `NetworkUnreachable` or `FeatureNotEnabled` code atom is emitted.**
There is **no feature gate**; `git-import!` runs unconditionally.

Earlier drafts of this section listed a 3-arg `&module-ref url commit-sha`
form with structured error codes and feature-gating. That description is
**aspirational**; the v1.0 source emits the simpler URL+build-cmd form.

Source: `src/backend/eval/git_import.rs:53-67` (handler), `:136-138`
(clone command), `:59-66, 76-79` (error emission sites).

Classification: `mettatron-semantic-extension`; App I MTT-HE-016,
MTT-PT-009.

## 9.5 Cycle detection [N]

If module `A` attempts to transitively import itself (directly or
indirectly), the import **silently returns `Unit`** (no error) — this
is HE-compatible behavior (`src/backend/modules/modules.rs:283-287`,
comment: "Cycle detected — return unit silently (HE-compatible: no error)").

Detection is implemented via a **content-hash set**, not a per-load
stack: `loader.rs:142-150` declares `loading_modules: HashSet<u64>`
keyed on the resolved-path hash; call sites at `modules.rs:283-287`
check membership before initiating a load.

Earlier drafts of this section claimed `(Error (import! A) CircularImport)`
is raised. **No such error is raised at runtime**; the `LoadError::CircularImport`
Rust enum exists at `loader.rs:53` (with docstring "informational, not
necessarily an error") but is never reified into a MeTTa Error atom.

Reference: `tests/fixtures/cycle_a.metta` ↔ `tests/fixtures/cycle_b.metta`,
plus `src/backend/modules/loader.rs:142-150, modules.rs:283-287`.

## 9.6 `mod-space!` and `print-mods!` [N]

- `(mod-space! &module-ref)` — switch the active module space (used in REPL contexts).
- `(print-mods!)` — diagnostic; prints loaded modules. Side-effect channel
  `stdout`; classified `text-cosmetic` for HE comparison.

## 9.7 `metta.toml` package manifest [N, MTT]

A package manifest at `metta.toml` declares:

```toml
[package]
name = "my-module"
version = "0.1.0"

[exports]
public = ["fac", "fib"]
```

Modules with manifests have visibility-controlled exports; only listed
symbols are accessible from importing modules. Without a manifest, all
top-level atoms are public (HE-default behaviour).

Reference: `src/backend/modules/`, `tests/fixtures/`.

## 9.8 `--strict-mode` CLI flag [N, MTT]

When `--strict-mode` is active (`main.rs:122-124, 339-341, 589-591`),
forwarded to `env.set_strict_mode(true)`:

- **Transitive imports are disabled.** `LoadOptions::strict()` at
  `loader.rs:113-115` sets `strict_mode: true`; `transitive_imports()`
  at `loader.rs:117-122` returns `false` in strict mode. **Verified
  implemented.**
- **Unpinned `git-import!` rejected** — **(future)**: since `git-import!`
  has no commit-sha pinning support at v1.0, there is nothing for
  strict-mode to check against. This part of strict-mode is unimplemented.
- **Manifest violations as errors** — **(future)**: `package.rs:184-200`
  emits `eprintln!("Warning: ...")` and continues; no `strict_mode`
  branch upgrades these to errors at v1.0.

## 9.9 Cross-references

- §05 Spaces (per-module `&self`).
- §10 Bisimilarity overview.
- §11 Runner (module-context `μ`).
- App I MTT-HE-016, MTT-PT-009 (`git-import!` divergence), MTT-HE-M1 (manifest).

## 9.10 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/modules/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/git_import.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/tests/fixtures/`
