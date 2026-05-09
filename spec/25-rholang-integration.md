# §25 — Rholang Integration ★ (MTT-only)

This chapter is **MeTTaTron-specific**. It specifies the contract between
MeTTaTron and the f1r3node Rholang runtime. Gated on the `rholang` feature.

## 25.1 Two integration paths [N]

MeTTaTron supports two integration paths with Rholang:

1. **JSON sync/async API** (current, stable) — Rholang `@"rho:metta:compile"`
   and `@"rho:metta:compile:sync"` system processes invoke MeTTaTron via JSON.
2. **Reified ISpace bridge** (planned, via `f1r3node-reified-rspaces`) —
   MORK Environment becomes a first-class Rholang `ISpace<C, P, A, K>`.

Both paths satisfy the same observational contract; the choice is
implementation-defined.

## 25.2 JSON API (path 1) [N]

### 25.2.1 `compile_safe` contract

```rust
fn compile_safe(source: &str) -> MettaState
```

The function **never panics**. On parse failure, it returns a `MettaState`
containing a single error directive `(error msg)`. This is the
MeTTaTron-side guarantee for Rholang callers.

App I MTT-RH-CS1.

### 25.2.2 `state_to_json`

Serializes a `MettaState` to JSON. The actual schema is **two top-level
fields** (`rholang_integration.rs:293-311`):

```json
{
  "source": [...],
  "output": [...]
}
```

where `source` is the array of compiled atoms (the directive list as
parsed) and `output` is the array of result atoms produced by evaluation.

Earlier drafts of this spec listed a 5-field schema (`version`, `results`,
`errors`, `stdout`, `stderr`, `side_effects`); those fields **do not
exist** in the current `state_to_json` output. Separate APIs (e.g.
`run_state` returning a fresh state) are used to obtain the post-eval
output array.

### 25.2.3 `run_state` and `run_state_async`

Actual signatures (`rholang_integration.rs:331-371` and `:396-467`):

```rust
pub fn run_state(
    accumulated_state: MettaState,
    compiled_state: &MettaState,
) -> Result<MettaState, String>

pub async fn run_state_async(
    accumulated_state: MettaState,
    compiled_state: &MettaState,
) -> Result<MettaState, String>
```

Both take **two `MettaState` arguments** (the accumulated session state
plus the new compiled state) and return `Result<MettaState, String>`. The
async variant requires the `tokio-rt` feature gate.

Earlier drafts listed `fn run_state(state) -> MettaState` (single arg, no
Result). That signature is incorrect. The two-state form supports
incremental REPL-style evaluation where `accumulated_state` carries
session-persistent rules and `compiled_state` carries the new directive
to evaluate.

## 25.3 ISpace bridge (path 2, planned) [N]

MeTTaTron's MORK environment implements the `ISpace<C, P, A, K>` interface
from `f1r3node-reified-rspaces`:

| Generic | Concrete in MeTTaTron |
|---------|------------------------|
| `C` (Channels) | `MettaValue` (the channel's MeTTa-encoded name) |
| `P` (Patterns) | `MettaValue` (the consume's pattern) |
| `A` (Arguments) | `MettaValue` (the produce's data) |
| `K` (Continuations) | `MettaValue` (the consume's continuation) |

### 25.3.1 RSpace operations

```
produce(channel, data, persistent: bool) -> ProduceResult
consume(channels, patterns, continuation, persistent: bool) -> ConsumeResult
install(channels, patterns, continuation) -> InstallResult
```

Mapping rules:

- `(add-atom &mork data)` → `produce(synthetic-channel, data, persistent=true)`
- `(match &mork pattern continuation)` → `consume(channel, pattern, continuation, persistent=false)`
- `(rulify head body)` → `install(synthetic-channel, head, body)`

### 25.3.2 Per-channel linearization

Per §22.3, each channel has a total order on its produce/consume events.

### 25.3.3 Cross-channel ordering

Cross-channel events are unordered (per §22.7 happens-before).

## 25.4 EList round-trip rule [N]

Rholang's EList is the canonical list type. MeTTaTron's
`MettaValueInner::SExpr` round-trips:

```
EList<v₁, v₂, …, vₙ>  ≡  SExpr([v₁, v₂, …, vₙ])
```

**ETuple is NOT used.** Rholang ETuple has a different evaluation semantics
(parallel composition); MeTTaTron's `SExpr` is structurally similar to
EList. The round-trip rule is enforced at the bridge boundary.

App I MTT-RH-EL1.

## 25.5 MTTS / MTTL byte serialization [N]

When values pass between MeTTaTron and Rholang via the bridge, they are
serialized using two magic-prefixed formats defined at
`src/pathmap_par_integration.rs:33-34`:

- **MTTS** = `b"MTTS"` ("**M**e**T**ta **S**pace") — paired symbol-table
  + paths byte stream, used to encode an entire space's atom contents in
  a flat byte serialization.
- **MTTL** = `b"MTTL"` ("**M**e**T**ta **L**arge expressions") — encoding
  for arity ≥ 64 expressions, which fall outside MORK's normal byte-trie
  packing.

Round-trip property:

```
∀ v ∈ MettaValue. deserialize(serialize(v, MTTS)) ≡α v
∀ v ∈ MettaValue. deserialize(serialize(v, MTTL)) ≡α v
```

Earlier drafts of this spec gave fabricated expansions ("MeTTaTron Serial
Standard", "MeTTaTron Serial Lex") with claims about lexicographic-
friendliness. The actual formats encode (1) a paired symbol-table + paths
stream for ordinary spaces and (2) a wide-arity escape for expressions
that exceed MORK's normal trie. Lexicographic ordering is a property of
the underlying MORK byte trie, not of the serialization formats.

## 25.6 Epoch counter for caches [N]

Cross-language operations carry a `mettatron_epoch_counter` that is
incremented on:

- `change-state!` (state mutation).
- `clear-memo!` (memo invalidation).
- `add-atom` / `remove-atom` to the MORK environment (when the rule cache
  is invalidated).

Cached subgoal results from outside the bridge are dropped on epoch mismatch.

## 25.7 Side-effect channel: `rspace-event` [N]

Every produce/consume/install event is emitted to the side-effect stream
under sub-class `rspace-event`. Test fixtures in
`conformance/observations/M15-*.expected.json` capture these events.

## 25.8 Failure modes [N]

| Failure | MeTTaTron response |
|---------|--------------------|
| Network partition | `(Error <call> NetworkUnreachable)` |
| Deserialization error | `(Error <call> (BadType Rholang-Par <actual>))` |
| Channel name collision | (impl-defined; observability is `host-dependent`) |
| `consume` timeout | (impl-defined; classified `host-scheduler-dependent`) |

## 25.9 Out of scope [I]

The Rholang process-calculus semantics is **out of scope** for this spec;
MeTTaTron specifies only its bridge contract. See:

- `f1r3node` Rholang runtime documentation.
- `MeTTa-Compiler/integration/RHOLANG_INTEGRATION.md`.

## 25.10 Cross-references

- §11.4 `compile_safe` contract.
- §15 Stdlib space (RSpace mapping target).
- §20.1.10 Rholang RSpace continuations observation.
- §22 Concurrency (per-channel linearization).
- §23 MORK forms (interact with RSpace bridge).
- App I MTT-HE-021, MTT-PT-011, MTT-RH-CS1, MTT-RH-EL1.

## 25.11 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/rholang_integration.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/pathmap_par_integration.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/design/reified-mettatron-rspace.md`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/docs/design/PATHMAP_PAR_INTEGRATION.md`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/integration/RHOLANG_INTEGRATION.md`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/integration/PATHMAP_PAR_USAGE.md`
