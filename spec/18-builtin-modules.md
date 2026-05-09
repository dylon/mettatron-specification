# §18 — Builtin Modules

This chapter specifies optional gated modules. Each module is gated on a
feature flag; implementations MAY include or omit each module independently.

## 18.1 `random` (gated by `random`)

Per metta-spec §17.1; semantics match HE.

Operators: `random-int`, `random-float`, `set-random-seed`,
`new-random-generator`, `reset-random-generator`, `flip`, `&rng`.

HE-bisim class: `same` (deterministic on seed).
PeTTa-bisim class: `host-scheduler-dependent` (PeTTa uses SWI global RNG;
App I MTT-PT-006).

---

## 18.2 `fileio` (gated by `fileio`)

Per metta-spec §17.2.

Operators: `file-open!`, `file-read-to-string!`, `file-write!`, `file-seek!`,
`file-read-exact!`, `file-get-size!`.

HE-bisim class: `same`.
PeTTa-bisim class: `same`.

---

## 18.3 `json` (gated by `json`)

Per metta-spec §17.3.

Operators: `json-encode`, `json-decode`, `dict-space`, `get-keys`,
`get-value`.

HE-bisim class: `same`.
PeTTa-bisim class: `same`.

---

## 18.4 `das` (gated by `das`)

Per metta-spec §17.4. MeTTaTron forwards to a HE-compatible DAS
implementation when available; the conformance status at v1.0 is
**informative only**.

---

## 18.5 `catalog` (gated by `catalog`)

Per metta-spec §17.5. Operators: `catalog-list!`, `catalog-update!`,
`catalog-clear!`.

---

## 18.6 Memoization **(MTT, always-on at v1.0)**

The `memo` "gate" listed in some earlier drafts is **aspirational, not a
real Cargo feature** — see §00.3.3. At v1.0, all memo operators
(`new-memo`, `memo`, `memo-first`, `clear-memo!`, `memo-stats`) are
unconditionally compiled in.

### 18.6.1 `new-memo`

1. **Signature.** `(-> Atom MemoHandle)` (with name) or `(-> Atom Long MemoHandle)` (with name + capacity).
2. **Arity.** 1 or 2 (verified at `sexpr.rs:2057-2079`: errors with "new-memo requires 1-2 arguments, got 0" or ">2"). Earlier drafts said arity 0; that was incorrect.
3. **Meta-type classification.** Stateful.
4. **Semantics rule(s).** Allocate a fresh memo handle with the given name and an empty cache; capacity defaults if not specified.
5-19. (See §18.6 below; effect channel: memo-allocation event; concurrency: MT-Shared-safe.)

### 18.6.2 `memo`

1. **Signature.** `(-> MemoHandle Atom Atom)` — `(memo handle expr)`.
2. **Arity.** 2 (verified empirically: binary errors with "memo requires exactly 2 arguments, got 3" when called with 3 args). Earlier drafts said arity 2 OR 3 — that was incorrect.
3. **Meta-type classification.** Stateful (caching).
4. **Evaluation order.** `expr` is the body to be memoized; the cache key is derived from `expr`'s structural form. The body is evaluated lazily on cache miss only.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** The cache key is derived from the structural form of `expr` (no separate key argument):
   ```
                                     key = struct_hash(expr)
                                     key ∈ dom(handle.cache)
                                     ───────────────────────────────────── (E-MEMO-HIT)
                                     ⟨S, E, [(memo handle expr) | C], K, Σ⟩
                                       → ⟨handle.cache[key] :: S, E, C, K, Σ⟩

                                     key = struct_hash(expr)
                                     key ∉ dom(handle.cache)
                                     expr →* v
                                     ───────────────────────────────────── (E-MEMO-MISS)
                                     ⟨S, E, [(memo handle expr) | C], K, Σ⟩
                                       → ⟨v :: S, E, C, K, Σ'⟩
                                     where Σ' = Σ with handle.cache[key] := v
   ```
   (Earlier drafts wrote the rule with an explicit `key` argument as in `(memo handle key body)`; that 3-arg form is **not** what the v1.0 source accepts. The arity is strictly 2.)

**Important note on epoch invalidation [N].** Earlier drafts of this rule
included a `handle.epoch = current_state_epoch` premise on E-MEMO-HIT.
**That premise is wrong** at v1.0 — user `MemoHandle` does NOT carry an
epoch (`memo_handle.rs:41-227`); only the **internal compiler** EVAL_MEMO
cache (`eval_loop.rs:12828-12860`) and `SubgoalTable` (`tabling.rs`)
consult the thread-local `MUTATION_EPOCH` counter
(`dispatch_hints.rs:388`).

**Concretely:** user `(memo handle key body)` caches **persist across
state mutations** until `clear-memo!` is called explicitly. If the
program's `body` reads from a state cell and the cell is mutated between
two `memo` invocations, the second call returns the **stale cached
value**, not a re-evaluated body. Programs that need cache invalidation
on state changes MUST call `clear-memo!` manually. Future MeTTaTron
versions MAY connect user MemoHandles to the global epoch counter; until
then, cache lifetime is purely manual.
7. **Non-determinism.** Cached at multi-set granularity (preserves nondet results).
8. **Side effects.** memo-cache mutation.
9. **Errors.** `(Error <call> (FeatureNotEnabled memo))` *[I, future, never emitted at v1.0 — `memo` is always-on per §00.3.3; the `FeatureNotEnabled` code is reserved for future use, see App C.7k]*.
10. **Example.** `(let $h (new-memo) (memo $h 5 (fac 5)))`.
11. **Conformance tests.** `M17-memo/001-cold-cache`, `…-002-warm-cache`, `…-003-state-mut-invalidation`.
12. **Source reference.** `src/backend/bytecode/memo_cache.rs`, `src/backend/eval/monad_registry.rs`.
13. **Tier behavior.** All tiers full (memo cache shared across tiers).
14. **HE-bisim class.** `mettatron-semantic-extension` (HE has no `memo`); App I MTT-HE-020.
15. **PeTTa-bisim class.** `mettatron-semantic-extension`.
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** `memo` is the memoization op itself; not subject to outer memoization.
18. **Effect channel.** none observable beyond the cached body's effects (those are captured by the memo and replayed).
19. **Concurrency profile.** MT-Shared-safe; cache uses interior mutability with epoch checks.

### 18.6.3 `memo-first`

Like `memo` but caches only the first non-deterministic result.

### 18.6.4 `clear-memo!`

`(clear-memo! handle)` — empties the handle's cache HashMap and LRU
vector (`memo_handle.rs:197-202`). **Does NOT bump any epoch counter.**
Earlier drafts claimed an epoch bump; that's incorrect. Errors with
"clear-memo!: argument must be a memo table, got <repr>" if the arg
is not a memo handle (`eval_loop.rs:12813-12819`).

### 18.6.5 `memo-stats`

`(memo-stats handle)` — returns the SExpr
`(hits <long> misses <long> size <long>)` (per `eval_loop.rs:12779-12805`).

**Feature gate [N].** This op is only available when MeTTaTron is
compiled with `--features track-stats` (real Cargo feature at
`Cargo.toml:256`). Without the feature, `memo-stats` returns
`(Error <handle> "memo-stats requires track-stats feature" "Rebuild with: cargo build --features track-stats")`
(`eval_loop.rs:12796-12803`).

**Note:** the `MemoHandle::stats()` Rust API (`memo_handle.rs:208-213`)
returns `(hits, misses, current_size, max_size)` — four values — but
the MeTTa-level `memo-stats` op only exposes the first three.

**Classification (host-dependent + feature-gated).** This op leaks
implementation details; two MeTTaTron implementations need not produce
identical stats. App I MTT-HE-020.

---

## 18.7 State (kernel built-in, no gate) **(MTT-Δ extends HE)**

### 18.7.1 `new-state`

1. **Signature.** `(-> Atom (StateMonad T))`
2. **Arity.** 1.
3. **Meta-type classification.** Stateful.
4. **Evaluation order.** Strict.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Allocates a fresh state cell with the argument as initial value; returns the state handle.
7-19. (Effect channel: state-allocation; concurrency: MT-Shared-safe.)

### 18.7.2 `get-state`

1. **Signature.** `(-> (StateMonad T) T)`
2. **Arity.** 1.
3. **Meta-type classification.** Stateful (read state).
6. **Semantics rule(s).** Reads the current value of the state cell.

### 18.7.3 `change-state!`

1. **Signature.** `(-> (StateMonad T) T (StateMonad T))`
2. **Arity.** 2.
3. **Meta-type classification.** Stateful.
6. **Semantics rule(s).** Updates the state cell via `Arc::make_mut` +
   `Environment::change_state` at `eval_loop.rs:12025-12029`. Calls
   `increment_mutation_epoch()` (a **thread-local** counter at
   `dispatch_hints.rs:388, 444`), invalidating internal-only caches:
   - `EVAL_MEMO` (the compiler's per-rule memoization, `eval_loop.rs:12828-12860`).
   - `SubgoalTable` (`tabling.rs:121,168,197`).
   - Thunk caches (`thunk.rs:80,184-211`).

   **NOT invalidated:** user-level `MemoHandle` caches created by
   `(new-memo)`. Those are manual-invalidation only via `clear-memo!`
   (see §18.6.4 above).

   Earlier drafts described `change-state!` as bumping a "global state
   epoch invalidating dependent memo caches" — that's misleading. The
   epoch is thread-local and only invalidates the compiler's internal
   caches, not user memo handles.

   **Atomicity:** the update is linearized through `Arc::make_mut`; under
   sub-profile MT-Shared, this is mediated by the env's RwLock. There
   is no per-state-cell lock independent of the env-level lock.

### 18.7.4 `bind!`

`(bind! &name value)` — register a runtime binding from name to value
(token substitution in subsequent parsing).

### 18.7.5 `compare-and-swap-state!` (sub-profile MT-* only)

CAS-style update for concurrent settings. See §22.

---

## 18.8 Cross-references

- §11.7 Pragma table.
- §17 Stdlib strings.
- §22 Concurrency.
- §C App Errors (FeatureNotEnabled).
- App I MTT-HE-020 (memo-stats), MTT-HE-G1 (FeatureNotEnabled).

## 18.9 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/memo_cache.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/monad_registry.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/grounded/registry.rs`
