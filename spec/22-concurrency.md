# §22 — Concurrency

This chapter inherits the structure of `metta-specification/spec/21-concurrency.md`,
adapted to MeTTaTron's Tokio + work-stealing + P²-priority scheduler and
Rholang RSpace integration.

## 22.1 Sub-profiles [N]

- **ST** — single-threaded, default. **(impl)**
- **MT-Shared** — concurrent threads with shared spaces under per-space
  linearization. **(impl)** when feature `tokio-rt` is built.
- **MT-Snapshot** — MT-Shared with conjunctive-query atomicity. **(future)** — no
  conjunctive-query snapshot mechanism exists in source at v1.0; the
  `snapshot` term in source refers exclusively to GC snapshots
  (`models/gc_thread.rs`), not query atomicity.
- **MT-Partitioned** — one-thread-owns-one-space discipline. **(future)** —
  no partitioned mode is implemented; all spaces share
  `Arc<RwLock<...>>` regardless of thread.

## 22.2 Happens-before [N]

The happens-before partial order is per metta-spec §21.3:

```
A ≺ B  iff  A is sequenced-before B in the same thread
       OR  A releases a synchronizing object that B acquires
       OR  A produces an event that B consumes
```

## 22.3 Per-space linearization [N]

Per metta-spec §21.4: each space has a total order on its mutation events
(`add-atom`, `remove-atom`).

MeTTaTron's implementation uses **multiple `parking_lot::RwLock` shards**
per space, not a single monolithic lock. The `AtomSpace` struct
(`environment/atom_space.rs:43-64, 77-87, 122`) wraps each storage tier
in its own `RwLock<PathMap<...>>` or `RwLock<Vec<...>>`:

- `btm` — ground atoms
- `wide_btm` — wide arity atoms
- `type_btm` — type assertions
- `subtype_btm` — subtype assertions
- `inferred_type_btm` — inferred types
- `variable_atoms` — atoms with free variables

Mutations on different tiers linearize **independently**. Earlier drafts
described a single `Arc<RwLock<MORKEnvironment>>` — that is a simplification.
The per-tier sharding allows concurrent reads/writes on disjoint tiers
without blocking, at the cost of weaker cross-tier atomicity.

## 22.4 MT-Snapshot rule [N, future]

Conjunctive queries (`(match Σ (and p₁ p₂) tmpl)`) executing against a
**single point-in-time snapshot** of `Σ` is **not implemented at v1.0**.
The `MT-Snapshot` sub-profile is reserved for future work; conforming
MeTTaTron implementations MAY add it. Until then, conjunctive queries
under `MT-Shared` may observe interleaved mutations across the AND-clause
boundaries (correctness depends on application-level discipline).

Inherits metta-spec §21.4 as the target spec.

## 22.5 Concurrency primitives [N]

`spawn!`, `await!`, `await-barrier!`, `compare-and-swap-state!` per
metta-spec §21.13.

## 22.6 EVENTUAL-L-SPACE rule [N]

Per metta-spec §21.x: eventual-consistency for distributed spaces.

## 22.7 OBS-CONC rule [N]

The MT happens-before observation rule:

```
                                     events e₁, e₂ in a single run
                                     e₁ ≺ e₂
                                     ───────────────────────────────────── (OBS-CONC)
                                     in side_effect_stream: e₁ appears before e₂
```

## 22.8 Crossbeam work-stealing + P²-priority pool **(MTT)**

MeTTaTron's scheduler is `src/backend/scheduler/` plus
`src/backend/priority_scheduler.rs`. The implementation uses:

- **Chase-Lev work-stealing deques** via the `crossbeam-deque` crate
  (`Worker::new_lifo`, see `eval/cesk/striped_queue.rs:38, 106`;
  dependency declared in `Cargo.toml:204`).
- **P² priority estimator** (Jain & Chlamtac 1985) for adaptive
  per-task runtime-cost estimation (`priority_scheduler.rs:1-67`,
  citation at `:41-42`).

Tokio integration is **optional**, gated behind the `async` feature
(`Cargo.toml:117, 238`). When `async` is enabled, async runtime
integration becomes available; the default scheduler does not require
Tokio.

The scheduler ordering is observable via side-effect stream order BUT is
**`host-scheduler-dependent`** (App I MTT-HE-CO1, MTT-PT-010); bisimilarity
tests over priority-distinct branches MUST mark `order_significant: false`.

## 22.9 Rholang RSpace integration **(MTT)**

When the host is `f1r3node` (Rholang runtime), MeTTaTron forwards space
operations to Rholang's `ISpace<C, P, A, K>`. Per-channel linearization
applies; cross-channel events are unordered. See §25.

## 22.10 Cross-references

- §05 Spaces (atomicity).
- §15 Stdlib space.
- §20 Bisimilarity (schedule-relative bisim, §20.5.4).
- §25 Rholang integration.
- App I MTT-HE-CO1, MTT-PT-010.

## 22.11 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/scheduler/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/priority_scheduler.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/THREADING_MODEL.md`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/rholang_integration.rs`
