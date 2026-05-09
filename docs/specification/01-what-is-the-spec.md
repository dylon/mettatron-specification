# What is the MeTTaTron Specification?

A formal semantic specification for the MeTTaTron compiler — a pure-Rust
4-tier MeTTa-language evaluator with deep MORK byte-trie integration and
a Rholang-host bridge.

## What it is for

1. **Bisimilarity studies** — comparing MeTTaTron's observable semantics
   to those of MeTTa HE (`hyperon-experimental`) and PeTTa (SWI-Prolog
   backend).
2. **Conformance certification** — declaring whether an alternative
   MeTTaTron implementation is conformant.
3. **Implementation reference** — answering "what should this op do for
   this input?" with normative authority.
4. **Theoretical foundations** — providing a mechanizable, peer-reviewable
   formal model.

## What it is not

1. **Not a tutorial** — readers should know MeTTa.
2. **Not an implementation guide** — see `MeTTa-Compiler/docs/` for that.
3. **Not a benchmark or performance contract** — see `MeTTa-Compiler/docs/benchmarks/`.

## Three companion specs

This spec sits alongside two siblings:

- `metta-specification/` — the canonical MeTTa-HE reference spec.
- `petta-specification/` — the PeTTa reference spec.

`mettatron-specification/` is **structurally compatible** with both,
enabling 3-way bisimilarity comparison.

## Versioning

Currently at `mettatron-spec-1.0.0-draft`. See §00.4.
