# §05 — Spaces

## 5.1 Atomspace abstract signature [N]

A **space** is a collection of atoms supporting the following operations:

| Op | Signature | Section | Status |
|----|-----------|---------|--------|
| `new-space` | `() -> Space` | §15.1 | (impl) |
| `add-atom` | `Space × Atom -> Unit` | §15.2 | (impl) |
| `remove-atom` | `Space × Atom -> Unit` | §15.3 | (impl) |
| `replace` | `Space × Atom × Atom -> Bool` | §15.3 | **(future)** |
| `match` | `Space × Pattern × Template -> BindingsSet × MettaValue` | §15.5 | (impl) |
| `subst` | `Space × Pattern × Template -> [MettaValue]` | §15.6 | **(future)** |
| `get-atoms` | `Space -> [Atom]` | §15.7 | (impl) |
| `atom_count` | `SpaceHandle -> u64` (Rust API only; not exposed as a MeTTa op) | §15.7 | (Rust-only) |

`atom_count()` exists as a Rust method (`SpaceHandle::atom_count` at
`src/backend/models/space_handle.rs:562`) but is **not exposed as a
MeTTa expression** at v1.0; there is no `(atom_count Σ)` form.

Earlier drafts of this signature claimed `add-atom` and `remove-atom`
return `Bool`. **Source returns `Unit`** (`eval_loop.rs:11749-11751,
11835-11837`); see §15.2 / §15.3.

Mutation observers ("observers" in some literature) are **not implemented
at v1.0**.

## 5.2 Space handles [N]

A space is represented at the value level by `MettaValueInner::Space(SpaceHandle)`,
with `SpaceHandle` defined at `src/backend/models/space_handle.rs:118-125`:

```rust
pub struct SpaceHandle {
    pub id: u64,
    pub name: String,
    backing: SpaceBacking,
}
```

where `SpaceBacking` is an enum carrying either `Owned { space: Arc<AtomSpace<MettaValue>> }`
or `Module { mod_id: ModId, space: Arc<RwLock<ModuleSpace>> }`. The handle's
**identity is its `id: u64`** (equality at `metta_value.rs:1706`); the rest
of the struct is non-trivial Rust state (Arc-shared backing, name string).

Earlier drafts described the handle as "opaque". From MeTTa's perspective
that is correct — only the identity is observable — but the implementation
exposes the additional fields above.

The well-known handle `&self` always refers to the **current module's
default space**. The well-known handle `&mork` (when `mork` feature gate
is enabled) refers to the **global MORK byte-trie space** shared across
the runner.

## 5.3 Underlying representation **(informative — observation-based)**

Each space uses a **multi-tier storage** (`AtomSpace<V>` at
`src/backend/environment/atom_space.rs:40-130`), regardless of size:

- `btm: RwLock<PathMap<Multiplicity>>` — ground (variable-free) atoms,
  byte-trie-encoded (`atom_space.rs:43`).
- `wide_btm: RwLock<PathMap<Multiplicity>>` — atoms with arity ≥ 64
  (`atom_space.rs:48`); needed because narrow MORK trie can't pack
  large arities.
- `variable_atoms: RwLock<Vec<(V, usize)>>` — atoms containing
  variables, stored as a Vec with multiplicity (`atom_space.rs:122`).

Plus three dedicated PathMaps for type information:
- `type_btm` — `(: atom T)` assertions (`atom_space.rs:53`).
- `subtype_btm` — `(:< Sub Super)` assertions (`atom_space.rs:58`).
- `inferred_type_btm` — type-fixpoint outputs (`atom_space.rs:64`).

Earlier drafts described a "Vec-backed vs MORK-backed" choice. There is
**no such choice** — every space uses all three tiers (ground/wide/vars)
plus the three type-trie tiers. Iteration order is therefore
**byte-trie-then-Vec** (§5.6), not pure insertion order.

The MTTS / MTTL byte serialization formats (§23.2, §25.5) operate on the
`btm` and `wide_btm` PathMaps respectively for cross-process serialization.

## 5.4 Space registry [N]

The runner maintains a **space registry** mapping names (e.g., `&self`,
`&mork`, user-bound `&my-space`) to space handles. Implemented by
`SpaceRegistry` at `src/backend/bytecode/space_registry.rs:44`, with
the global singleton `GLOBAL_SPACE_REGISTRY` at
`src/backend/bytecode/mod.rs:250-258`. The registry is populated by
`bind!` directives (§11.x) and by module loading (§09).

A `SPACE-REF` token (`&name`) is **resolved at evaluation time** by
lookup in the registry. Resolution failures emit a free-text MTT-native
2-form error `(error "..." details)`. **The structured
`(Error <name> ServiceNotRegistered)` code claimed in earlier drafts
is not emitted** — `ServiceNotRegistered` does not appear anywhere in
source.

## 5.5 Atomicity per operation [N]

Each space operation is **atomic at the operation level** under sub-profile
ST. Under MT-Shared, operations are linearized per-space (§22). Under
MT-Snapshot, conjunctive queries are atomic across spaces (§22.4).

## 5.6 Iteration order [N]

`get-atoms` returns atoms in **byte-trie-then-Vec iteration order**, NOT
pure insertion order. The actual iterator at `SpaceHandle::collapse()`
(`src/backend/models/space_handle.rs:412-483`) walks the three storage
tiers in a fixed sequence:

1. `space.btm` (ground atoms PathMap) via `rz.to_next_val()` — emits
   in **lexicographic byte-key order** of MORK-encoded values.
2. `space.wide_btm` (wide atoms PathMap) — same lexicographic order.
3. `space.variable_atoms` (Vec) — emits in **Vec push order**, which
   IS insertion order, but **only within this third tier**.

The global iteration is therefore
`[ground:lex] ++ [wide:lex] ++ [vars:insertion]`.

Earlier drafts asserted "insertion order is observable". **That claim is
incorrect** for the global iteration. Conforming MeTTaTron implementations
MUST produce the documented byte-trie-then-Vec order. Conformance tests
in `M04-spaces/` MUST pin **set equality** on `get-atoms` results unless
they specifically target the byte-trie iteration order (in which case
they MUST encode their assertions accordingly).

For bisim parity with HE, the §20.1.6 MORK-trie quotient observation is
**set-equality**, not list-equality; this allows HE's `AtomTrie` and
MeTTaTron's `AtomSpace` to agree on observation despite differing in
specific iteration order within their respective stores.

## 5.7 Sub-types [N]

Spaces have a generic type `SpaceType` (App B.2). Specialized sub-types
include:

- `DistributedSpace` (gated by `das`).
- (MTT-only) Implementation-specific sub-types are flagged but are not
  observable beyond their `SpaceType` membership.

## 5.8 Mutation observers **(future)**

The HE convention of registering observer callbacks per space is **not
implemented in MeTTaTron at v1.0** — searches for `observer|Observer|register_observer`
across `src/backend/` return zero hits.

Future MeTTaTron versions MAY add an observer mechanism. When implemented,
each observer is a callback invoked on every `add-atom`, `remove-atom`,
or `replace`, and observer events appear in the observation tuple's
`side_effect_stream` (§20.1.3) under sub-class `space-mutation`.

## 5.9 MORK byte-trie integration **(MTT)**

When the `mork` feature gate is enabled, MeTTaTron may use MORK's `PathMap`
byte trie as the storage backend for one or more spaces. The byte encoding
is specified in §23.2 (MTTS / MTTL formats).

The MORK form set (`exec`, `coalg`, `lookup`, `rulify`) operates over
MORK-backed spaces and is fully specified in §23.

The R.3-MORK obligation (§20.6.3) requires that `get-atoms`-equivalent
observation of a MORK-backed space agrees with HE's `AtomTrie` observation
modulo insertion-order quotient.

## 5.9a MM2 query language — PeTTa-substrate role **(MTT, post-rebase)** [N]

After the MeTTaTron-on-PeTTa re-base (App I §I.10), MTT's matching, space
queries, and dynamic-DB operations are mediated by **MORK's MM2 query
language**. MM2 replaces the role that SLD-on-WAM plays in PeTTa: it is the
substrate over which the post-rebase semantic primitives execute.

### 5.9a.1 MM2 expressivity contract [N]

For every PeTTa translation-rule output goal `G` (per `petta-specification/spec/04-translation-semantics.md`), there exists an MM2 query `Q(G)` such that the multi-set of MM2 solutions of `Q(G)` is observationally equivalent (modulo §20 quotients) to the multi-set of SWI-Prolog SLD solutions of `G` against the dynamic database.

This is the **MM2 coverage proof** obligation. Implementations MUST either:

- Discharge the coverage proof for every PT primitive used by the conformance test suite (canonical conformance gate); or
- Mark the un-coverable PT primitive as `feature-gated` in App J `pair_pt_mtt_class`.

### 5.9a.2 PeTTa primitive → MM2-on-MORK realization [N]

| PeTTa primitive (WAM-shaped) | MM2-on-MORK realization |
|---|---|
| `assertz/1` | MM2 `add` to designated atomspace path |
| `retract/1` | MM2 `remove` (PathMap insertion-order semantics, App I MTT-HE-008) |
| `clause/2` lookup | MM2 query yielding solutions |
| Prolog unification on goal | MM2 unification on PathMap-stored atom + MeTTa pattern matching |
| SLD branch failure | SECK kontinuation `K-Drop` (replaces HE `Empty`/`NotReducible`) |
| `;` disjunction | SECK `K-Superpose` over MM2 query result set |
| `->` if-then | SECK `K-Case` w/ first-success commit on MM2 result |
| `*->` soft-cut | `K-Case` w/ all-success enumeration |
| `!` cut | SECK `K-Cut-Barrier` defining cut scope per WAM choice-point semantics; cut-free fragment is canonical, cut is restricted-feature |
| `\+ G` negation-as-failure | SECK `K-NegAsFailure` checking MM2 query has no solution |
| `catch(G,C,R)` / `throw(E)` | SECK `K-Catch-PT` shaping `(Error Type Ctx)` per PHE-009 |
| Trail (variable bindings) | SECK environment `E` extended with PathMap-backed variable cells |
| WAM choice points | SECK kontinuation stack `K`; choice-point restoration is `K`-pop with environment rollback |

The mapping is normative for the canonical (post-rebase) semantic profile. Each row corresponds to a kontinuation variant in MTT's SECK abstract machine (`spec/06-kernel-semantics.md`); §06 cross-references the variant per row.

### 5.9a.3 Substrate substitutability [N]

MTT's choice of MORK+MM2 as substrate is observationally equivalent to PeTTa's WAM+SLD substrate at the level of the §20 observation tuple, modulo:

- `mork_trie_quotient` (§20.1.6) — observable only when explicitly queried by stdlib introspection; otherwise hidden.
- Insertion-order semantics (§5.10) — both substrates honor insertion-order; the iteration order is `host-dependent` only when the program inspects iteration directly.
- Side effects per §22 — MORK transactions vs SWI dynamic-DB assertions; see PHE-012.

A conforming MeTTaTron implementation MAY substitute any other substrate that satisfies the §5.9a.1 expressivity contract and the §20 observation-tuple agreement. PathMap+MORK is the reference substrate for v1.0.

## 5.10 Cross-references

- §06 Kernel (`SECK-EVAL-*` rules use spaces for rule lookup).
- §15 Stdlib space ops.
- §22 Concurrency (per-space linearization).
- §23 MORK forms (`exec`/`coalg`/`lookup`/`rulify` over MORK-backed spaces).
- §25 Rholang integration (`ISpace<C, P, A, K>` produce/consume mapping).
- App I MTT-RH-MM1 (MTTS/MTTL byte serialization, where R.3-MORK obligation cross-references; no dedicated R.3-MORK row exists at v1.0), MTT-PT-S1 (PeTTa space-as-Prolog-DB
  comparison).

## 5.11 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/space_match.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/processing/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/wide_mork/`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/mork_convert.rs`
