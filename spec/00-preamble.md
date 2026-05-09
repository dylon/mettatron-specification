# §00 — Preamble

**Spec version:** mettatron-spec-1.0.0-draft (released 2026-05-07).
**Reference implementation:** MeTTaTron at `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/` (Rust crate `mettatron`).
**Comparison-side specs:**
- `metta-specification` (MeTTa HE, version `MeTTa-spec-3.0.7`, pinned to HE commit `3f76dc46`).
- `petta-specification` (PeTTa, pinned to `16e92b4ed44be144148de1c810155b9d03e57427`).

## 0.1 Scope and audience [I]

This document specifies the MeTTa programming language as implemented by the
**MeTTaTron** compiler — a pure-Rust 4-tier (tree-walker → bytecode VM → JIT
stage 1 → JIT stage 2) evaluator with MORK/PathMap byte-trie integration and a
Rholang-host bridge. The specification is designed for **3-way bisimilarity
comparison** between MeTTaTron, MeTTa HE (`hyperon-experimental`), and PeTTa
(SWI-Prolog backend).

Three intended audiences:

- **Language theorists** — the kernel SECK semantics (§06), the typing
  judgments (§08), the bisimilarity framework (§10 entry / §20 canonical),
  and the Rocq mechanization (`mechanization/`) are the primary content.
- **Bisimilarity-checker implementers** — §06 kernel, §10 / §20 bisimilarity,
  §21 conformance, and Appendix I (HE/PeTTa/tier-internal divergence ledger)
  are central.
- **MeTTaTron implementation engineers** — the stdlib catalogue (§12–§19),
  the FFI contract (§19), the MORK forms (§23), the tiered execution model
  (§24), and the Rholang integration contract (§25) are central.

## 0.2 Normative vs informative [N]

Each paragraph, figure, rule, and table in this document carries an implicit
or explicit label:

- **[N] Normative** — a conforming MeTTaTron implementation MUST exhibit the
  specified behaviour.
- **[I] Informative** — provided for understanding, rationale, historical
  context, or cross-reference. Not binding on implementations.

Unlabelled text in **semantic content sections** (§01–§25, Appendix A, B, C, I)
is normative by default; unlabelled text in **rationale/appendix sections**
(Appendix D, E, F, G, H) is informative by default.

Examples, unless explicitly labelled "Normative example", are informative.

The keywords **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, **MAY**,
**SHALL**, and **SHALL NOT** in this document are to be interpreted per
[RFC 2119](https://datatracker.ietf.org/doc/html/rfc2119) when in
ALL-CAPS within normative paragraphs.

## 0.3 Conformance classes [N]

Three primary profiles are defined, plus several feature gates orthogonal to
profile.

### 0.3.1 Primary profiles

- **Kernel.** Full parser, atom model, matching, spaces, kernel SECK semantics,
  type system, runner, and module system. Required sections: §00–§11,
  Appendix A, B, C. Required conformance categories: `M00`–`M07`, `M09a`,
  `M11` (Ext pinning subset), `M16` (kernel subset).

- **Core.** Kernel plus the complete standard library (§12–§17), plus
  builtin modules (§18) and grounded FFI (§19). Required conformance
  categories: Kernel + `M08`, `M09a`–`M09h`, `M10`, `M11`, `M12`, `M16`.

- **Full.** Core plus concurrency (§22), and the bisimilarity-conformance
  reporting tied to App I. Required conformance categories: Core + `M13`,
  optionally any feature-gated categories below.

An implementation MUST declare its profile. It SHALL NOT claim conformance to a
profile it does not fully support.

### 0.3.2 Concurrency sub-profile [N]

Orthogonal to Kernel/Core/Full, an implementation declares a concurrency
sub-profile per §22:

- **ST** (single-threaded, default).
- **MT-Shared** (concurrent threads with shared spaces under per-space
  linearization; MeTTaTron's default Tokio + Arc-RwLock setup).
- **MT-Snapshot** (MT-Shared with conjunctive-query atomicity per §22.4).
- **MT-Partitioned** (one-thread-owns-one-space discipline).

ST-only implementations satisfy §22 trivially and need not pass `M13-concurrency`
tests.

### 0.3.3 Feature gates [N]

The spec distinguishes two kinds of optional features:

**Cargo features (real, in `Cargo.toml`):**

| Feature | Status | Cargo.toml |
|---------|--------|------------|
| `default = ["interning", "async", "symbol-interning"]` | implicit | `Cargo.toml:236` |
| `async = ["tokio"]` | enables Tokio-async runtime for §22 MT-Shared | `Cargo.toml:237` |
| `interning = []` | path/symbol interning | `Cargo.toml:238` |
| `rholang = ["dep:models"]` | Rholang integration (§25): `compile_safe` JSON API, ISpace bridge, MTTS/MTTL serialization | `Cargo.toml:241` |
| `symbol-interning = ["lasso"]` | symbol interning via lasso | `Cargo.toml:244` |
| `trace = ["dep:postcard", "dep:trace-format"]` | binary trace recording | `Cargo.toml:251` |
| `track-stats = []` | gates `--gc-stats`/`--tier-stats`/`--pool-stats` and the `memo-stats` op | `Cargo.toml:256` |

**Aspirational profile flags (referenced in this spec but NOT yet wired as Cargo features):**

These names appear throughout the spec to organize the conformance suite
and divergence ledger but do **not** correspond to gates in `Cargo.toml`.
At v1.0 the underlying functionality is either always-on (e.g., MORK
forms, memoization, `git-import!`) or unimplemented (e.g., DAS, file-io,
JSON, multi-RNG).

| Aspirational flag | Underlying functionality | Current implementation status |
|-------------------|--------------------------|-------------------------------|
| `mork` | MORK byte-trie forms (§23) | always-on (mork crate is a hard dependency at `Cargo.toml:106-113`) |
| `tier-2-jit` | Cranelift JIT stages 2 and 3 (§24) | always-on (cranelift unconditional at `Cargo.toml:174-186`) |
| `memo` | `new-memo`/`memo`/`memo-first`/`clear-memo!` (§18.6) | always-on (no gate) |
| `git-import` | `git-import!` directive (§09.4) | always-on (no gate) |
| `das` | Distributed Atom Space (per metta-spec §17.4) | not implemented |
| `fileio` | File I/O module (per metta-spec §17.2) | not implemented |
| `random` | RNG module (per metta-spec §17.1) | not implemented (single `random` op exists in `native_registry.rs:319` but no module) |
| `json` | JSON encode/decode module (per metta-spec §17.3) | not implemented |
| `he-compat` | Pre-rebase HE-aligned semantics: gates Ext-3 (Empty annihilation) / Ext-6 (Cartesian) / type-fixpoint / HE 3-or-4-element error shapes / Error-atom propagation for failed imports back into the canonical evaluator. Referenced in `mettatron-he-compat.yaml` profile (`required_invocation_flags: [--feature he-compat]`) and §I.10.1 dispositions. | **not implemented** at v1.0 (no Cargo feature, no `main.rs` flag); the `mettatron-he-compat.yaml` profile is currently aspirational |

Future spec/source revisions MAY promote these aspirational flags to real
Cargo features. Until then, conformance tests targeting an aspirational
flag SHOULD be marked XFAIL when the corresponding functionality is
unimplemented, and SHOULD pass unconditionally when it's always-on.

**`FeatureNotEnabled` error code [I, future].** The spec previously
described `(Error <call> (FeatureNotEnabled <feature>))` as the response
to invoking an op whose gate is off. **No source path emits this code at
v1.0** (per App C.7k); the op either always works (always-on gates) or
returns a generic free-text error (unimplemented gates). The
`FeatureNotEnabled` code is reserved for future use.

## 0.4 Versioning [N]

- The spec version is independent of any MeTTaTron version.
- The spec is **pinned** to a specific MeTTaTron commit; breaking changes to
  MeTTaTron after that commit do not automatically change the spec.
- Semantic versioning applies: `MAJOR.MINOR.PATCH`.
  - `MAJOR` bump: any change that could cause a previously-conforming
    implementation to no longer conform.
  - `MINOR` bump: strictly additive changes (new stdlib op specs, new tests,
    new profiles, new feature gates).
  - `PATCH` bump: clarifications, typo fixes, notation adjustments that do
    not change the set of conforming implementations.

## 0.5 Notation conventions

### 0.5.1 Metavariables [N]

The following metavariable conventions are used throughout the document
unless explicitly overridden locally. Conventions inherited from
`metta-specification/spec/00-preamble.md` §0.5.1 are kept compatible;
MeTTaTron-specific additions are marked **(MTT)**.

| Metavariable | Ranges over |
|--------------|-------------|
| `a, b, c, t, u` | atoms |
| `s, s₁, s₂` | symbol atoms |
| `x, y, z` | variable atoms |
| `e` | expression atoms |
| `g` | grounded atoms |
| `P` | programs (sequences of top-level directives) |
| `D` | top-level directives |
| `T, U, V` | types (which are themselves atoms) |
| `Γ` | type context (a space restricted to typing atoms) |
| `Σ` | space (atomspace) of the running program |
| `θ, σ, ρ` | bindings (finite partial maps from variables to atoms + var-var equalities) |
| `Θ` | bindings-set (multiset of bindings) |
| `μ` | module context (current module, pragmas) |
| `φ` | stack frames |
| `κ` | continuation / return handler |
| `S` **(MTT)** | operand stack of the SECK machine (§06) |
| `E` **(MTT)** | environment of the SECK machine (variable bindings + scope info) |
| `K` **(MTT)** | kontinuation stack of the SECK machine |
| `C` **(MTT)** | control work-stack of the SECK machine; in this spec the unified configuration is `⟨S, E, C, K, Σ⟩` |
| `Λ` **(MTT)** | tier identifier in `{T0, T1, T2, T3}` (§24) |
| `MORK_b` **(MTT)** | byte string in MORK PathMap encoding (§05, §23) |
| `ζ` **(MTT)** | zipper cursor into a MORK byte trie |
| `O` **(MTT)** | observation tuple `⟨results, errors, side_effects, terminates?, mork_trie_quotient, rholang_events⟩` (§20) |

### 0.5.2 Inference rules [N]

Inference rules take the standard horizontal-bar form:

```
       premise₁     premise₂     …     premiseₙ
      ────────────────────────────────────────── (RULE-NAME)  [side condition]
                       conclusion
```

All rules are named in `SMALL-CAPS-WITH-HYPHENS`. Rule names are unique across
the entire spec and are used in proofs, Rocq mechanizations, and conformance
test references.

Rule families used in this spec:

| Prefix | Domain |
|--------|--------|
| `E-` | Evaluation rules (§07, §11–§19) |
| `M-` | Matching rules (§04) |
| `T-` | Type rules (§08) |
| `OBS-` | Observation rules (§20) |
| `SECK-` | SECK machine transitions (§06) — **MeTTaTron-specific** |
| `TIER-` | Tier-equivalence transitions (§24) — **MeTTaTron-specific** |
| `MORK-` | MORK form rules (§23) — **MeTTaTron-specific** |
| `RHO-` | Rholang-bridge rules (§25) — **MeTTaTron-specific** |

### 0.5.3 Judgments [N]

Judgments have fixed shapes. The main judgments of this spec are:

| Judgment | Meaning | Defined in |
|----------|---------|------------|
| `a ≈ b ⊣ θ` | Atom `a` matches atom `b`, producing bindings `θ` | §04 |
| `a ≡α b` | Atom `a` is α-equivalent to atom `b` | §04.8.2 |
| `θ₁ ⊕ θ₂ ⇒ Θ` | Merging `θ₁` with `θ₂` yields bindings-set `Θ` | §04.4.3 |
| `θ ∈ (θ₁ ⊕ θ₂)` | `θ` is some element of the merge-result BindingsSet | §04.3 |
| `Σ ⊢ a ⇒ T` | In space `Σ`, atom `a` synthesizes type `T` | §08 |
| `Σ ⊢ a ⇐ T` | In space `Σ`, atom `a` checks against type `T` | §08 |
| `Σ ⊢ T₁ <: T₂` | Subtype relation | §08 |
| `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ` | Type-matching judgment | §08 |
| `⟨S, E, C, K, Σ⟩ → ⟨S', E', C', K', Σ'⟩` | One-step SECK transition | §06 |
| `⟨S₀, E₀, C₀, K₀, Σ₀⟩ ⇒* O` | Multi-step SECK reaching observation `O` | §06 / §20 |
| `obs(I, P) = O` | Implementation `I` running program `P` produces observation `O` | §20 |
| `O₁ ≈_obs O₂` | Observational equivalence (§20.4) | §20 |
| `r₁ ≈_HE r₂` | HE-axis bisimilarity | §20.5 |
| `r₁ ≈_PT r₂` | PeTTa-axis bisimilarity | §20.5 |
| `r₁ ≈_tier r₂` | Tier-internal bisimilarity (intra-MeTTaTron) | §20.5 |

**Failure-rule convention [N].** A rule whose conclusion denotes the *absence*
of a derivation is marked with the `[failure]` annotation immediately after
the rule name. Such rules are proof-system stubs: in a mechanization, they
correspond to negation-as-absence rather than to a distinct constructor.

### 0.5.4 Set and list notation [N]

- `{ e₁, …, eₙ }` — a set.
- `⟨ e₁, …, eₙ ⟩` — an ordered tuple or sequence.
- `⟦ e₁, …, eₙ ⟧` — a multiset (a.k.a. bag).
- `ε` — the empty sequence / empty multiset / empty set (context-dependent).
- `a :: 𝓛` — cons of `a` onto list `𝓛`.
- `𝓛 ++ 𝓛'` — concatenation of lists / multisets.
- `a ∈ S`, `a ∉ S` — membership.
- `fv(a)` — the set of free variable atoms occurring in atom `a`.
- `a[b/x]` — capture-avoiding substitution of `b` for `x` in `a`.
- `θ · a` — application of bindings `θ` to atom `a`.
- `dom(θ)` — domain of `θ`.

### 0.5.5 Special-purpose notation [N]

- `⟨S, E, C, K, Σ⟩` — a configuration of the SECK kernel machine (§06).
- `⟦atom | bindings | handler⟧` — an SECK kontinuation frame.
- `★` in a section title — indicates a core section. Informative decoration.
- **(MTT)** — flags MeTTaTron-specific notation/rules.
- **(HE-Δ)** — flags a deviation from `metta-specification`'s corresponding
  paragraph; cross-referenced in App I.
- **(PT-Δ)** — flags a deviation from `petta-specification`'s corresponding
  paragraph; cross-referenced in App I.

### 0.5.6 Pseudocode [N]

Pseudocode fragments appear in `monospace block` style and use Rust-like
syntax where it aids readability. Pseudocode is **informative** unless the
enclosing section explicitly declares otherwise: pseudocode inside §12–§19
per-op semantics **is normative**, and serves as the algorithmic specification
alongside any inference rules.

## 0.6 Relationship to MeTTa HE specification [I]

The canonical reference for MeTTa HE semantics is:

- `metta-specification/` (version `MeTTa-spec-3.0.7`, pinned to HE commit
  `3f76dc46`) at `/home/dylon/Workspace/f1r3fly.io/metta-specification/`.

This MeTTaTron spec is **structurally compatible** with `metta-specification/`
but adapted in three categories:

- **Kernel machine.** MeTTaTron uses a **SECK machine** (`⟨S, E, C, K, Σ⟩`)
  rather than HE's plan-stack `⟨P, F, Σ⟩`. The SECK machine is observationally
  adequate to HE's plan-stack (Theorem D.1, mechanized in
  `mechanization/SeckAdequacy.v`).
- **Type system.** MeTTaTron implements a narrower assertion-based type
  system (§08) — multi-type per atom, arrow types with fixpoint, but
  **not** bidirectional, **not** dependent. This is a strict subset of
  metta-spec §08; see App I row `MTT-HE-T1`.
- **Documented extensions.** MeTTaTron has 7 documented intentional
  extensions (Ext-1..Ext-7) over HE behavior, plus several MeTTaTron-only
  features (MORK forms, Rholang bridge, tiered execution). These are
  catalogued in Appendix I.

Where this MeTTaTron spec disagrees with metta-spec:

- The disagreement is normative if classified as `mettatron-semantic-extension`,
  `mettatron-semantic-restriction`, or any tier/MORK/Rholang-only class
  (§20.12). Listed in App I `MTT-HE-NNN`.
- The disagreement is a **spec bug** in this document if not so classified;
  filed as App I row pending and addressed by a `MAJOR` or `MINOR` version bump.

## 0.7 Relationship to PeTTa specification [I]

The PeTTa reference spec at
`/home/dylon/Workspace/f1r3fly.io/petta-specification/` is structured around
PeTTa's source-to-Prolog translation model (`spec/04-translation-semantics.md`),
which is **architecturally distinct** from MeTTaTron's direct evaluator. The
specs are nonetheless comparable observationally.

Key cross-references:

- `petta-specification/spec/10-bisimilarity.md` — PeTTa's bisim chapter,
  mirrored at MeTTaTron-spec §10 (overview) with canonical content at §20.
- `petta-specification/spec/C-he-differences.md` — PeTTa's HE-difference
  ledger (PHE-001..PHE-013), mirrored at MeTTaTron-spec App I as a unified
  ledger covering MTT-HE-NNN, MTT-PT-NNN, and MTT-TI-NNN entries.

PeTTa's classification taxonomy (`same` / `petta-semantic-difference` /
`he-compat-library-gap` / `feature-gated` / `host-dependent` /
`host-scheduler-dependent`) is **adopted and extended** in §20.12 with
MeTTaTron-specific classes: `mettatron-semantic-extension`,
`mettatron-semantic-restriction`, `tier-divergent`, `mork-form-only`,
`rholang-only`, `text-cosmetic`.

## 0.8 Reading order of normative sections [I]

Normative sections SHOULD be read in numerical order (§01 → §25). Appendix A
(BNF grammar) is a normative condensation of §01 and §02; Appendix B (reserved
symbols) is a normative catalogue; Appendix C (error taxonomy) is a normative
catalogue of every `Error` atom pattern; Appendix I (divergence ledger) is
normative.

Appendices D (metamathematics), E (source map), F (glossary), G (denotational
semantics), and H (stdlib `.metta` verbatim) are informative.

**§10 / §20 dual bisimilarity layout.** §10 is a short navigation chapter
mirroring `petta-specification/spec/10-bisimilarity.md`'s placement; the
canonical formal framework lives at §20, mirroring
`metta-specification/spec/19-bisimilarity.md`'s content. Readers familiar
with petta-spec land at §10 and follow the cross-reference to §20; readers
familiar with metta-spec read §20 directly. Both paths converge.

## 0.9 Character encoding of the spec itself [N]

All spec files are UTF-8. Mathematical notation uses Unicode characters listed
in the Rocq standard library (`≈ ⊣ ⊢ ⟨ ⟩ ⟦ ⟧ Σ Γ θ σ ρ μ κ φ ★ ⇒ → ∈ ∉ ⊕ ∅ Λ`).
Any other non-ASCII character is display-only and is defined in Appendix F.

## 0.10 Document conventions summary [I]

- Sections numbered `§NN` with zero-padded double-digit IDs (`§00`–`§25`).
- Appendices lettered `A`–`I`.
- Rule names in `SMALL-CAPS-WITH-HYPHENS`.
- Conformance tests referenced as `MNN-topic/nnn-test-name` (e.g., `M14-mork-forms/001-exec-trivial`).
- Cross-references to MeTTaTron source: absolute path + line range, in tables
  labelled "Source reference". Always informative.
- Per-operation specs in §12–§19 (and §23 MORK forms, §25 Rholang ops) use
  the fixed template described in §0.11.

## 0.11 Per-operation template [N]

Every stdlib operation in §12–§19, every MORK form in §23, every Rholang-bridge
operation in §25, and every grounded operation registered in §19 is specified
using this template. The first 12 fields are inherited from
`metta-specification/spec/00-preamble.md` §0.11 verbatim. Fields 13–19 are
**MeTTaTron-specific** extensions.

```
### Operation name  (e.g. `+` or `cons-atom` or `exec`)

  1. **Signature.** (-> ArgType₁ ArgType₂ … ArgTypeₙ ResultType)
  2. **Arity.** n
  3. **Meta-type classification.** Pure | Stateful | Non-deterministic | Partial
  4. **Evaluation order.** Applicative | Normal | Mixed
  5. **Kernel elaboration.**
       (if the op is defined as MeTTa in stdlib.metta, quote it verbatim;
        if the op is grounded in Rust, give algorithmic pseudocode.)
  6. **Semantics rule(s).**
       (formal SOS rules for grounded ops, or reference to kernel rules for
        MeTTa-defined ops.)
  7. **Non-determinism.**
       (What multi-set of outputs is produced for each input class?
        If deterministic, state so.)
  8. **Side effects.** (List. If none: "None".)
  9. **Errors.**
       (List every Error atom pattern this op may produce; cross-reference Appendix C.)
 10. **Example.** (Normative example: input → output, side effects.)
 11. **Conformance tests.** Mnn-topic/nnn-test-name, …
 12. **Source reference.** /abs/path/to/MeTTa-Compiler/source.rs §function_name (informative).

  --- MeTTaTron-specific extensions ---

 13. **Tier behavior.** [Λ ∈ {T0, T1, T2, T3}: full | partial | falls-back]
       For each tier, declare:
         - `full`: tier executes the op natively.
         - `partial`: tier handles a subset; falls back to lower tier on listed conditions.
         - `falls-back`: tier always demotes to a lower tier for this op.
       Required: every divergence is reported in §20 classification + pinned to an M16 test.
 14. **HE-bisim class.** same | mettatron-semantic-extension | mettatron-semantic-restriction
                       | tier-divergent | mork-form-only | rholang-only | feature-gated
                       | host-dependent | host-scheduler-dependent | text-cosmetic
                       | he-compat-library-gap
       Cross-ref: spec/I-divergences.md MTT-HE-NNN.
 15. **PeTTa-bisim class.** (Same enumeration; cross-ref MTT-PT-NNN.)
 16. **MORK encoding.** {byte-trie path / conjunction wire format / opaque-grounded-handle / N/A}
       For ops that interact with the byte trie, document how arguments and results
       map to MORK byte sequences.
 17. **Memoization eligibility.** Pure | Impure-excluded | User-controlled (`memo-call`)
       Plus: invalidation triggers (state mutation, space mutation, etc.).
 18. **Effect channel.** none | stdout | stderr | space-mutation | state-mutation
                       | mork-mutation | filesystem | network | rspace-event
       (For JSON-observation fixtures, §21.)
 19. **Concurrency profile.** ST-only | MT-Shared-safe | MT-Snapshot-safe | MT-Partitioned-required
       Cross-ref: §22.
```

Any operation whose template entries are missing from §12–§19, §23, or §25 is
considered **unspecified**, and conformance test harnesses MUST treat
differences between implementations for unspecified operations as non-conforming
only if the operation's name is listed in Appendix B (reserved symbols).

## 0.12 Coverage gate metric [N]

The verification harness `verification/verify-all.sh` enforces a 12-gate
coverage checklist over every operator in the union (special-forms ∪
grounded-ops ∪ list-ops ∪ set-ops ∪ space-ops ∪ state-ops ∪ memo-ops ∪
nondet-ops ∪ type-ops ∪ mork-forms ∪ io-ops ∪ module-ops ∪ testing-ops).

The full coverage gate is specified in §21.x. Aggregate target: 100% gates
green for tagging a release.

## 0.13 Three-axis bisimilarity at a glance [I]

A MeTTaTron implementation `I` running program `P` produces an observation
tuple

```
obs(I, P) = ⟨ result_directives, error_multi_set,
              side_effect_stream, terminates?,
              mork_trie_quotient, rholang_event_stream ⟩
```

Three bisimilarity relations are defined on this tuple in §20.5:

- **`≈_HE`** — observational equivalence with MeTTa HE running the same program.
- **`≈_PT`** — observational equivalence with PeTTa running the same program
  (directly or via the `lib_he.metta` HE-compatibility shim).
- **`≈_tier`** — intra-MeTTaTron observational equivalence across tiers
  `{T0, T1, T2, T3}`.

The first two are governed by R.1–R.4 simulation obligations adapted from
metta-spec §19; the third adds **R.5 tier-transparency**: JIT tiers MAY bail
to lower tiers, but MUST do so transparently (the user-visible run tuple
remains identical).

## 0.14 Conventions specific to this spec [I]

- All file paths in cross-references are absolute (e.g.,
  `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/cesk/state.rs`).
- Where a section quotes MeTTaTron source code, the quotation is shown
  verbatim with line numbers; the spec is pinned to a specific commit
  recorded in §0 of this preamble.
- Where a SOS rule has a tier-divergent implementation (T2/T3 differs from
  T0/T1), the rule is given in T0-canonical form and the §13 (Tier behavior)
  template field documents the divergence.

---

*Next: §01 Lexical syntax.*
