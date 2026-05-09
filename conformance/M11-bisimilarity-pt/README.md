# M11-bisimilarity-pt — PeTTa-axis Bisim Conformance Suite

This directory holds the conformance suite that an implementation claiming
**PeTTa-semantics conformance** can run to demonstrate bisimilarity with
PeTTa per `petta-specification/spec/10-bisimilarity.md`.

It is the PT-axis counterpart to `M11-bisimilarity-he/` (HE-axis).

## Bucket layout

| Bucket | Criterion (per `petta-specification/spec/10.3`) |
|---|---|
| `0xx-parser-display/` | parser/display ↔ `sread`/`swrite` |
| `1xx-spaces-dyndb/` | spaces ↔ dynamic facts |
| `2xx-funregistry/` | function registry ↔ `fun/1` + `arity/2` |
| `3xx-translator-forms/` | translation of every special form (24 forms + 5 stream-rewrites + 1 fall-through) + 13 PHE backfills |
| `4xx-control/` | branch failure / cut / disjunction / `findall` / transactions |
| `5xx-effects/` | side effects ↔ `petta-specification/spec/16` event semantics |
| `9xx-classification-canary/` | one representative per `petta-specification/spec/10.2` class |

## Fixture format

Each fixture is a pair: `<NNN>-<name>.metta` + `<NNN>-<name>.expected.yaml`.
The YAML schema lives in `mettatron-specification/spec/21-conformance.md
§21.3` and includes a `petta_observation:` block with the PeTTa
observation tuple per `petta-specification/spec/09.1`.

Minimal template:

```yaml
description: "..."
profile: kernel | core | full
results:
  - atoms: ["..."]
classification: same | petta-semantic-difference | he-compat-library-gap | feature-gated | host-dependent | host-scheduler-dependent | text-cosmetic
post_rebase_classification:
  he_mtt: same | mettatron-semantic-extension | mettatron-semantic-restriction | feature-gated
  pt_mtt: same | mettatron-semantic-extension | mettatron-semantic-restriction | feature-gated
ledger_id: PHE-NNN | MTT-PT-NNN | MTT-HE-NNN     # optional
petta_observation:
  results: [["..."]]
  stdout: "..."
  stderr: "..."
  exit_code: 0
  timed_out: false
  exceptions: []
  side_effects: []
  alpha_equivalent: true
  effect_order_significant: false
  observation_boundary: cli
```

## Authoring a new fixture

1. Write `NNN-<name>.metta` with the program.
2. Run both implementations:
   - `mettatron NNN-<name>.metta` — record the MTT side as the top-level `results:`/`stdout:`/`errors:` fields.
   - `bash $PETTA_BIN NNN-<name>.metta silent` — record the PT side as the `petta_observation:` block.
3. Classify per `petta-specification/spec/10.2` decision rules (see the project plan).
4. Cite the relevant App I row (`ledger_id:`) if applicable.

## Coverage gates

Three soft gates in `verification/fixture-coverage.sh` enforce structural
exhaustiveness against this directory:

- **G_PHE** — every PHE row in `petta-specification/spec/C-he-differences.md`
  cited by ≥1 fixture.
- **G_TRANS** — every form in `verification/petta-translator-forms.txt` covered
  by ≥1 fixture under `3xx-translator-forms/`.
- **G_CLASS** — each of the six §10.2 classes has ≥1 representative under
  `9xx-classification-canary/`.

See `mettatron-specification/spec/21-conformance.md §21.8` rows G13/G14/G15.

## Phase status (per `/home/dylon/.claude/plans/derive-a-formal-semantic-partitioned-lamport.md`)

- **Phase 1 (50 fixtures, MUST land first)**: 50/50 ✓
  - 30 translator-form canaries (`3xx-translator-forms/001-030`)
  - 13 PHE backfill fixtures (`3xx-translator-forms/039-050`, leveraging the same bucket)
  - 6 classification canaries (`9xx-classification-canary/901-906`)
  - 14 control-flow canaries (`4xx-control/401-414`)
- **Phase 2 (95 fixtures, broad coverage)**: pending — parser/display, spaces-dyndb, fun-registry, effect canaries, MTT-PT ledger pinners.
- **Phase 3 (75 fixtures, host-dep + concurrency + backfills)**: pending.
