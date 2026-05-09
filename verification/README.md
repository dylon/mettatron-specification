# Verification Harness

This directory holds the scripts that enforce mettatron-specification's
12 coverage gates (§0.12).

## Top-level

| Script | Purpose |
|--------|---------|
| `verify-all.sh` | Top-level orchestrator (runs every gate) |
| `run-conformance.py` | Drives `mettatron` binary against conformance tests |
| `tier-runner.py` | Re-runs tests at each declared normative tier (R.5) |
| `compare.py` | 3-way comparator: MeTTaTron + HE + PeTTa |
| `three_way_align.py` | Validates `spec/J-three-way-alignment.md` rows against App I and against post-rebase classification (subcommands: `check`, `report`) |
| `observation_diff.py` | Pairwise observation comparator used by `compare.py` |

## Coverage gates

| Script | Gate |
|--------|------|
| `xref-check.sh` | G11: cross-references resolve |
| `check-generated.sh` | G1: auto-generated inventories match source |
| `symbol-coverage.py` | G10: App B consistent with auto-generated |
| `template-coverage.py` | G2: per-op template fields populated |
| `forbidden-placeholder-lint.py` | G12: no TBD/TODO/XXX in normative |
| `bisim-class-check.py` | G7: every divergence classified |
| `extension-coverage.sh` | G2 for Ext-1..Ext-7 |
| `check-mechanization.sh` | mechanization compiles against `mechanization/_CoqProject` |

## Auto-generated inventories

Generated artifacts live under `spec/generated/`. The harness ships two
committed artifacts:

- `spec/generated/three-way-alignment.json` — machine-readable App J cross-walk.
- `spec/generated/unified_observation.schema.yaml` — comparator schema.

These artifacts are hand-maintained at v1.0; per-op inventory regenerators
(`gen-special-forms.py`, `gen-grounded-ops.py`, etc.) are not part of the
v1.0 harness. `check-generated.sh` validates that the committed artifacts
parse and cross-reference correctly against the spec.

## Conformance harness adapters

`conformance_harness/`:

- `adapter_mettatron.py` — drives the `mettatron` binary.
- `adapter_he.py` — drives MeTTa HE for cross-comparison.
- `adapter_petta.py` — drives PeTTa for cross-comparison.
- `normalize.py` — comparator normalization (α-equivalence, error-shape canonicalization, multi-set ordering).
- `observation.py` — unified observation record used by all adapters.

## Setup

```bash
python3 -m venv verification/.venv
source verification/.venv/bin/activate
pip install pyyaml
```

## Running

```bash
verification/verify-all.sh           # full
verification/verify-all.sh quick     # smoke + Ext pinning only (~30s)
verification/run-conformance.py --profile mettatron-core
verification/three_way_align.py check    # validate App J cross-walk
verification/three_way_align.py report   # emit alignment report
```
