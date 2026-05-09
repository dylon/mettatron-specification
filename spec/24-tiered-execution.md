# §24 — Tiered Execution ★ (MTT-only)

This chapter is **MeTTaTron-specific**. It specifies the 4-tier execution
model and the **tier-equivalence theorem** that underpins R.5 (§20.6.5).

## 24.1 Tier definitions [N]

MeTTaTron executes evaluation at one of four tiers:

| Tier | Name | Backend | Description |
|------|------|---------|-------------|
| T0 | Tree-walker | `src/backend/eval/trampoline/` | Direct SECK interpreter (canonical reference) |
| T1 | Bytecode VM | `src/backend/bytecode/` | Compiled bytecode interpreter |
| T2 | JIT Stage 1 | `src/backend/bytecode/jit/` | Cranelift native codegen, basic optimizations |
| T3 | JIT Stage 2 | `src/backend/bytecode/jit/` | Cranelift native codegen, full optimizations |

T2 and T3 require feature gate `tier-2-jit`. Without the gate, all execution
is at T0/T1.

## 24.2 Tier promotion thresholds [I, informative]

The canonical tier-promotion thresholds live in `bytecode/tiered_cache.rs`:

| Threshold | Promotes to | Constant | Source |
|-----------|-------------|----------|--------|
| 5 invocations | T1 | `BYTECODE_THRESHOLD = 5` | `bytecode/tiered_cache.rs:67` |
| 200 invocations | T2 | `JIT1_THRESHOLD = 200` | `bytecode/tiered_cache.rs:74` |
| 2000 invocations | T3 | `JIT2_THRESHOLD = 2_000` | `bytecode/tiered_cache.rs:81` |

These thresholds are **informative**; the spec normalizes only that some
**monotone** tier-up exists. Conformance tests MUST NOT depend on specific
threshold values.

**Note: distinct internal-to-JIT bookkeeping** — `bytecode/jit/profile.rs`
has its own thresholds (`WARM_THRESHOLD = 10`, `HOT_THRESHOLD = 200`) at
lines 21 and 27. These govern *internal JIT-eligibility state machine
transitions* (`Cold → Warming → Hot`), not user-visible tier promotion.
The internal states are a JIT implementation detail and are NOT part of
the §24 tier model. Conforming MeTTaTron implementations MUST expose
the four user-visible tiers `{T0, T1, T2, T3}`; internal substructure is
implementation-defined.

**Demotion-style transitions:** `JitState::Failed`
(`bytecode/jit/profile.rs:51-52`) marks a chunk as permanently
fallback-to-bytecode after a JIT compile failure. This is a one-way
demotion separate from the per-execution bail-and-resume mechanism in
§24.5.

## 24.3 Tier-equivalence theorem [N]

**Theorem (Tier Equivalence).** For every program `P` and tier pair
`(Λ_i, Λ_j) ∈ {T0, T1, T2, T3}²`:

```
obs(MeTTaTron@Λ_i, P) = obs(MeTTaTron@Λ_j, P)
```

modulo §20.1 quotients.

**Proof sketch.** By demotion: T2/T3 (JIT) detect unsupported cases (Ext-3/5/6,
MORK forms, …) and demote to **T1 (BytecodeVM)** via
`BytecodeVM::resume_from_bailout` (`bytecode/vm/mod.rs:586-594`); the
demotion entry point is at `bytecode/jit/hybrid/executor.rs:561-578`. T1
itself may further fall back to T0 (tree-walker) for opcodes that
bytecode does not implement (transitive demotion). The demotion path is
observation-equivalent.

Mechanized in `mechanization/TierEquiv.v::tier_observe_eq`.

## 24.4 R.5 transparency obligation [N]

For every program `P` and tier pair, the run tuple is bit-identical
(modulo §20.1 quotients). Tier-divergent extensions MUST demote rather
than diverge.

**Failure mode.** If a JIT runtime path produces an observation that
differs from T0, it is a **bisim violation** (a bug). The conformance
suite category M16-tier-consistency catches these.

## 24.5 JIT bail catalog [N]

The current set of cases where T2/T3 demote (always to **T1** —
`BytecodeVM::resume_from_bailout` — which may then transitively fall
back to T0 for unsupported opcodes). The full enumeration of
`JitBailoutReason` lives in `bytecode/jit/types/nondet.rs:22-57`.

| Bail site / trigger | Source location | App I row |
|---------------------|-----------------|-----------|
| `TypeError` — non-Long/Float in JIT arithmetic; Ext-3 (Empty) and Ext-5 (string) inputs reach this generic fallback rather than the Ext-3/5 fast-path | `bytecode/jit/runtime/arithmetic.rs:412-414, 442, 471, 508, 544, 565, 587, 612` | MTT-TI-001 (Empty), MTT-TI-002 (string) |
| String comparison fallback emit | `bytecode/jit/handlers/comparison.rs:96-161` (`emit_comparison_with_fallback`) | MTT-TI-002 |
| `Fork` — non-determinism that can't inline (`alt_count > MAX_ALTERNATIVES_INLINE`) | `bytecode/jit/runtime/nondeterminism.rs:485-490` | MTT-TI-003 (covers Cartesian unfold among other sources) |
| `DivisionByZero` | `bytecode/jit/codegen.rs:329, 371`; `bytecode/jit/runtime/arithmetic.rs:494, 530` | (transparent) |
| `StackOverflow` | `bytecode/jit/runtime/stack_ops.rs:30` (`jit_runtime_push`) | (transparent) |
| `StackUnderflow` | `bytecode/jit/runtime/stack_ops.rs:53` (`jit_runtime_pop`) | (transparent) |
| `BindingFrameOverflow` | `bytecode/jit/runtime/bindings.rs:305-306` | (transparent) |
| `InvalidBinding` | `bytecode/jit/runtime/bindings.rs:66-68` | (transparent) |
| `Space-op choice-point exhaustion` | `bytecode/jit/runtime/space_ops.rs:456-460` | (transparent) |
| `UnsupportedOperation` (e.g., MORK forms, novel op codes) | `bytecode/jit/runtime/nondeterminism.rs:237`; `bytecode/jit/runtime/higher_order.rs:161, 193, 237, 265, 313, 348` | (transparent) |
| `Pattern-matching with custom matcher` (fast-path returns `None`, falls through to runtime) | `bytecode/jit/runtime/pattern_matching.rs:32-238` (range; multiple bail sites) | (transparent) |
| `eval_if` non-Bool input — handled at codegen via `JumpIfNotBool` (intercepts before the runtime helper at `bytecode/jit/runtime/special_forms.rs:69-76`); this is a **codegen guard**, not a runtime bailout | `bytecode/jit/handlers/special_forms.rs` (codegen emit) | (transparent) |

**Complete `JitBailoutReason` enum** (17 variants, `bytecode/jit/types/nondet.rs:22-57`):
`TypeError`, `DivisionByZero`, `StackOverflow`, `StackUnderflow`,
`InvalidOpcode`, `UnsupportedOperation`, `IntegerOverflow`,
`NonDeterminism`, `Call`, `TailCall`, `Fork`, `Yield`, `Collect`,
`InvalidBinding`, `BindingFrameOverflow`, `HigherOrderOp`,
`(reserved-future)`. All are catalogued here for completeness; the
demotion mechanism is uniform across them (set `ctx.bailout`, return
to `executor.rs:561`).

**R.5 enforcement.** Every bail site MUST be paired with a
`M18-jit-fallback` conformance test that re-runs the program at T0
and asserts identical observation. Bail sites not yet pinned by tests
are CI-flagged as `tier-divergent (uncovered)`.

## 24.6 Tier-pinning CLI flag [I]

**Aspirational at v1.0** — the `--tier=N` flag described below does not exist in `main.rs:78-183` (per §11.6); conforming MeTTaTron implementations MUST eventually add it. Until then, M16 conformance tests can only exercise auto-tier-up behavior, not pinned-tier behavior.

`--tier=N` (N ∈ {0, 1, 2, 3}) pins execution to tier `N`. Used by:

- M16-tier-consistency tests (rerun with each tier).
- Debugging.
- Bisim mechanization (force T0 for canonical reference).

## 24.7 Profiling and tier-up logic [I]

`src/backend/bytecode/runtime_profile.rs` tracks per-rule invocation counts.
A background tier-promotion task may upgrade rules to higher tiers. Per
§24.2, the specific logic is informative.

## 24.8 NaN-boxing internal representation [I]

T2/T3 use a **NaN-boxed 8-byte representation** of `MettaValueInner` for
runtime efficiency. T0/T1 use the native enum. The representation is
**not observable** (§20.2); the conversion at tier boundaries is
identity-preserving.

## 24.9 GC interaction [N]

The slab allocator + snapshot-based mark-sweep GC (mechanized in
`tla/SlabGC*.tla`) operates across all tiers. Live values are preserved
across GC; the algorithm is **observation-equivalent** to a no-GC reference
(GC liveness is `host-dependent` per §20.1.8).

## 24.10 Cross-references

- §06 Kernel SECK SOS (T0 reference).
- §07 Interpreter (T0 dispatch).
- §20 Bisimilarity (R.5 transparency).
- §21 Conformance (M16 tier-consistency, M18 jit-fallback).
- App I MTT-TI-001..005 (tier-divergent bail catalog).
- `docs/architecture/TIERED_COMPILER_IMPLEMENTATION_GUIDE.md`.

## 24.11 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/jit/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/runtime_profile.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/bytecode/tiered_cache.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/tests/tiered_execution.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/architecture/TIERED_COMPILER_IMPLEMENTATION_GUIDE.md`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/tla/SlabGC*.tla`
