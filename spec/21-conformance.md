# §21 — Conformance

## 21.1 Conformance test layout [N]

Tests live under `conformance/` organized into 19 categories:

| Cat | Title | Required by profile |
|-----|-------|---------------------|
| M00 | smoke | Kernel |
| M01 | lexical | Kernel |
| M02 | parsing | Kernel |
| M03 | matching | Kernel |
| M04 | spaces | Kernel |
| M05 | kernel-semantics | Kernel |
| M06 | interpreter | Kernel |
| M07 | typing | Kernel |
| M08 | modules | Core |
| M09a-h | stdlib (control / atom / arith / compare / logical / set / debug / strings) | Core |
| M10 | grounded-ffi | Core |
| M11 | bisimilarity-HE | Core |
| M12 | conformance-meta | Core |
| M13 | concurrency | Full + sub-profile MT-* |
| M14 | mork-forms | Full + `mork` gate |
| M15 | rholang-integration | Full + `rholang` gate |
| M16 | tier-consistency | Full + `tier-2-jit` gate |
| M17 | memo | Full + `memo` gate |
| M18 | jit-fallback | Full + `tier-2-jit` gate |

## 21.2 Test format [N]

Each test is a pair: `<test>.metta` source + `<test>.expected.yaml` schema.

## 21.3 `expected.yaml` schema [N]

```yaml
description: "..."
profile: kernel | core | full | he-compat | petta-compat
features:
  - mork
  - rholang
  - tier-2-jit
results:
  - atoms: ["..."]
stdout: "..."
stderr: ""
errors:
  - "(Error ...)"
terminates: true
order_significant: false
tiers:
  tree-walker: normative
  bytecode: normative | xfail
  jit1: normative | xfail | not-applicable
  jit2: normative | xfail | not-applicable
classification: same | mettatron-semantic-extension | mettatron-semantic-restriction | tier-divergent | mork-form-only | rholang-only | feature-gated | host-dependent | host-scheduler-dependent | text-cosmetic | he-compat-library-gap
post_rebase_classification:      # optional; adds dual-axis post-rebase view (App I §I.10)
  he_mtt: same | mettatron-semantic-extension | mettatron-semantic-restriction | feature-gated
  pt_mtt: same | mettatron-semantic-extension | mettatron-semantic-restriction | feature-gated
ledger_id: MTT-HE-NNN | MTT-PT-NNN | MTT-TI-NNN | MTT-RH-NNN     # references App I
he_observation:                  # optional; for explicit 3-way bisim tests
  results: [...]
  errors: [...]
  stdout: "..."
petta_observation:                              # optional; concrete schema below
  results: [["atom1", "atom2"], []]             # one entry per directive; multiset unless order_significant
  stdout: ""                                    # post result-protocol stripping
  stderr: ""                                    # PT verbatim (no Levenshtein scrub)
  exit_code: 0
  timed_out: false
  exceptions: []                                # captured Prolog error(Type, Ctx) terms after PT-α
  side_effects:                                 # `petta-specification/spec/16.1` 13-kind taxonomy
    - {index: 0, kind: dynamic-db, scope: transaction-aware, target: "&self", payload: "(foo 1)"}
  alpha_equivalent: true                        # apply PT_VAR_TOKEN canonicalization
  effect_order_significant: false               # multiset compare for scheduler-controlled effects
  observation_boundary: cli                     # cli | python-api  (per petta-specification/spec/09.1)
expected_observation: <fixture-id>.expected.json   # optional JSON fixture cross-ref (HE/MTT side)
expected_petta_observation: <fixture-id>.expected.json   # optional JSON cross-ref (PT side)
```

**Post-rebase fixture additions.** After the MeTTaTron-on-PeTTa re-base (App I §I.10), three keys carry post-rebase classification information separately from the legacy `classification` field:

- `post_rebase_classification.he_mtt` (enum) — the post-rebase classification of the **HE-axis** observation (MeTTaTron-vs-MeTTa-HE). `feature-gated` is the canonical value when an HE behavior is retained behind `--feature he-compat`.
- `post_rebase_classification.pt_mtt` (enum) — the post-rebase classification of the **PT-axis** observation (MeTTaTron-vs-PeTTa). `same` is the canonical value when MeTTaTron's default semantics observationally agree with PeTTa.
- `ledger_id` (string, pattern `MTT-(HE|PT|TI|RH)-NNN`) — cross-references the App I row that records the divergence and its post-rebase reclassification.

The legacy top-level `classification` field is retained for backward compatibility with pre-rebase fixtures; new fixtures should populate `post_rebase_classification` and `ledger_id` to disambiguate the HE-axis and PT-axis post-rebase.

**`petta_observation:` field schema.** Each entry mirrors the PeTTa observation tuple per `petta-specification/spec/09.1`:

| Field | Type | Semantics |
|---|---|---|
| `results` | list of (list of string) | One inner list per `!` directive; multiset compare unless `order_significant: true` at the top-level fixture. PeTTa's silent-mode output is bare per directive (no surrounding brackets); the harness wraps each directive's bare result in a list. |
| `stdout` | string | PT verbatim, post result-protocol stripping (`^\s*\[(.*)\]\s*$` lines removed when MTT-side; PT silent-mode produces no protocol lines). |
| `stderr` | string | PT verbatim. PeTTa does **not** apply Levenshtein "Did you mean?" suggestion stripping (HE only). |
| `exit_code` | integer | PT process exit; `0`=ok, `124`=timeout marker, `127`=binary not found. |
| `timed_out` | boolean | True if the PeTTa subprocess hit `--timeout`. |
| `exceptions` | list of string | Prolog `error(Type, Ctx)` terms surfaced as MTT-shape `(Error _ _)` after PT-α canonicalization. |
| `side_effects` | list of object | Per `petta-specification/spec/16.1` 13-kind taxonomy: `{index, kind, scope, target, payload}`. Kinds: `stdout`, `stderr`, `stdin`, `halt`, `dynamic-db`, `nb-store`, `filesystem`, `process`, `random`, `time`, `prolog-ffi`, `janus`, `thread`. |
| `alpha_equivalent` | boolean | Apply PT-α canonicalization (rename `$_<random>` → `$_0..n`) before compare. |
| `effect_order_significant` | boolean | When false, the comparator treats `side_effects` as a multiset; when true, ordering is observable (used for `host-scheduler-dependent` rows). |
| `observation_boundary` | enum | `cli` (default) or `python-api`. PT defines distinct boundaries per `petta-specification/spec/09.1` last paragraph. |

PT-axis bisim fixtures live primarily under `conformance/M11-bisimilarity-pt/`; the schema applies wherever a `petta_observation:` block is present.

## 21.4 Profile manifests [N]

Profile manifests live at `conformance/profiles/`:

- `mettatron-kernel.yaml` — Kernel categories + Ext-only M11.
- `mettatron-core.yaml` — Kernel + Core categories.
- `mettatron-full.yaml` — Kernel + Core + Full categories.
- `mettatron-he-compat.yaml` — Core minus Ext-3..7 (XFAIL); excludes M14 / M17.
- `mettatron-petta-compat.yaml` — Subset; declares PeTTa-supported categories.

Each manifest has:

```yaml
profile: full
description: "..."
required_categories: [M00, M01, ..., M18]
expected_failures:
  - test: M14-mork-forms/100-not-yet-implemented
    reason: "MORK extension under development"
features:
  - memo
  - mork
  - rholang
  - tier-2-jit
sub_profile: ST | MT-Shared | MT-Snapshot | MT-Partitioned
```

## 21.5 Comparator semantics [N]

The comparator (`verification/compare.py`) takes:
- An observed `O_obs` from MeTTaTron.
- An `expected.yaml` schema.

Returns: `pass` / `fail` / `xfail` / `classified-divergence`.

### Comparator normalization

Before comparison:
- Strip `liblevenshtein` "Did you mean?" suffixes (`text-cosmetic`).
- Normalize multi-set order (unless `order_significant`).
- Apply α-equivalence to results.
- Normalize 2-form / 3-form / 4-form errors to a canonical 4-form.
- Strip `Spanned` wrappers.

## 21.6 Tier-consistency harness [N]

`verification/tier-runner.py` reruns every test with `--tier=N` *(aspirational at v1.0; see §11.6 / §24.6)* for each
`normative` tier in the test's `tiers:` block and asserts identical
observation. R.5 is enforced at suite level.

## 21.7 3-way comparator [N]

`verification/compare.py` (with `--three-way`) runs the test under MeTTaTron,
HE, and PeTTa adapters; emits a classification report tagged with the
ledger row. Mismatches that don't match a classified row in App I are bisim
violations.

## 21.8 Coverage gate [N]

Per §0.12 and `verification/verify-all.sh`. The 12-gate checklist:

- [G1] OP in auto-generated registered-*.md
- [G2] OP has section + full template
- [G3] Input classes checklist
- [G4] ≥1 conformance test per input class
- [G5] ≥1 conformance test per error shape
- [G6] ≥1 tier-consistency test per declared normative tier
- [G7] App I entry (HE + PeTTa class)
- [G8] JSON observation fixture if effect-channel
- [G9] M18 test if JIT bail
- [G10] App B consistency
- [G11] xref resolution
- [G12] No forbidden placeholders
- [G13] **G_PHE — every PHE-NNN row in `petta-specification/spec/C-he-differences.md` cited by ≥1 fixture's `ledger_id` or program text.** Enforced by `verification/fixture-coverage.sh`. Soft gate at v1.0; flips to fail when 0/13 PHE rows are uncited.
- [G14] **G_TRANS — every PeTTa translator form in `verification/petta-translator-forms.txt` covered by ≥1 fixture under `conformance/M11-bisimilarity-pt/3xx-translator-forms/`.** The curated list pins 5 stream-rewrites + 28 special forms + 1 fall-through marker = 34 forms. Soft gate; flips to fail when 0 uncovered.
- [G15] **G_CLASS — each of the six `petta-specification/spec/10.2` classes (`same`, `petta-semantic-difference`, `he-compat-library-gap`, `feature-gated`, `host-dependent`, `host-scheduler-dependent`) has ≥1 representative fixture under `conformance/M11-bisimilarity-pt/9xx-classification-canary/`.** Enforced via `classification:` or `pt_mtt:` field grep. Soft gate.

## 21.9 JSON observation fixtures [N]

Effect-tagged tests cross-reference JSON fixtures in `conformance/observations/`:

```json
{
  "stdout": "...",
  "stderr": "...",
  "exit_code": 0,
  "results": ["..."],
  "side_effects": [
    {"kind": "space-mutation", "op": "add", "target": "&self", "payload": "(foo 1)"},
    {"kind": "rspace", "event": "produce", "channel": "@\"chan\"", "data": "..."}
  ]
}
```

Six fixture types: stdout-stderr, space-mutation, state-mutation,
mork-trie-diff, gc-liveness, rspace-events.

## 21.10 Cross-references

- §00.12 Coverage gate.
- §20 Bisimilarity.
- §22 Concurrency profiles.
- §23 MORK forms.
- §25 Rholang.
- App I divergence ledger.
