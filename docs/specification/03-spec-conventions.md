# Spec Conventions

A quick reference for the conventions defined in `§00`.

## Annotations

- `[N]` — Normative; required for conformance.
- `[I]` — Informative; rationale or cross-reference.
- Unmarked text in §01–§25 + App A,B,C,I = normative.
- Unmarked text in App D,E,F,G,H = informative.

## RFC-2119 keywords

In ALL-CAPS within normative paragraphs:

- `MUST`, `MUST NOT`, `SHALL`, `SHALL NOT`
- `SHOULD`, `SHOULD NOT`
- `MAY`

## Section numbering

- `§NN` for spec chapters, two-digit zero-padded (`§00`–`§25`).
- Letters `A`–`I` for appendices.
- Decimal sub-sections `§NN.M.K`.
- Conformance tests `MNN-topic/nnn-test-name`.

## Rule families

| Prefix | Domain |
|--------|--------|
| `E-` | Evaluation |
| `M-` | Matching |
| `T-` | Typing |
| `OBS-` | Observation |
| `SECK-` | SECK transitions |
| `TIER-` | Tier-equivalence |
| `MORK-` | MORK forms |
| `RHO-` | Rholang bridge |

## Cross-reference forms

- `§NN.M` — internal section reference.
- `App X` — appendix.
- `MTT-{HE,PT,TI,RH}-NNN` — divergence ledger row.
- `metta-specification/spec/19-bisimilarity.md` — sister spec file.
- `MeTTa-Compiler/src/...` — implementation source.
