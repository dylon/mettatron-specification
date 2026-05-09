# `petta-compat` as the canonical conformance profile

After the MeTTaTron-on-PeTTa re-base (App I §I.10), the
`mettatron-petta-compat.yaml` profile becomes the canonical conformance
gate. The `mettatron-he-compat.yaml` profile retains support for legacy
HE-aligned behavior under the `he-compat` feature gate.

## Profile inventory

Profiles in `conformance/profiles/`:

| Profile | Role |
|---|---|
| `mettatron-kernel.yaml` | Kernel-only conformance; required for any conforming impl |
| `mettatron-core.yaml` | Kernel + stdlib core; the typical "conformant impl" target |
| `mettatron-full.yaml` | All MTT-original features (MORK, Rholang, MM2) |
| `mettatron-petta-compat.yaml` | **Canonical post-rebase profile** — every concept-row in App J with `pt_mtt_class = same` MUST pass |
| `mettatron-he-compat.yaml` | **Feature-gated HE-compat profile** — Ext-3, Ext-6, type-fixpoint, 3/4-element error shapes pass when `--feature he-compat` is enabled |

## What passes under each profile

### `petta-compat` (canonical)

Required-pass coverage:

- All J.6 kernel-op rows whose post-rebase `pt_mtt_class = same`
  (KERNEL-EVAL, KERNEL-CHAIN, KERNEL-UNIFY, ...).
- All J.10 stdlib-control rows.
- All J.16 error rows (post-rebase shape).
- The PT-axis bisim theorem `bisim_PT_kernel_holds` from
  `mechanization/PeTTaDivergences.v` is required-Qed.

Excluded from canonical:

- Ext-3 Empty annihilation tests (M11/003) — XFAIL on canonical.
- Ext-6 Cartesian-over-nondet tests (M11/006) — XFAIL on canonical.
- Type-fixpoint tests (M11/017) — XFAIL on canonical.
- HE-shape error tests (3/4-element forms) — XFAIL on canonical.

### `he-compat` (feature-gated)

Required-pass under `--feature he-compat`:

- All canonical tests, plus:
- Ext-3 Empty annihilation tests (M11/003).
- Ext-6 Cartesian-over-nondet tests (M11/006).
- Type-fixpoint tests (M11/017).
- HE 3/4-element error shape tests.

XFAIL even under HE-compat:
- PHE-001 architecture tests (HE-compat profile does not adopt PT
  translator-rule semantics; that's canonical).

## Conformance gate workflow

1. **Run canonical**: `verify-all.sh` invokes `run-conformance.py` against
   `mettatron-petta-compat.yaml` profile. Must exit 0.
2. **Run HE-compat**: `run-conformance.py --profile mettatron-he-compat`.
   Must exit 0 with `--feature he-compat` enabled.
3. **3-way harness**: `run-three-way.sh` runs HE / MTT / PT side-by-side
   (Phase A2-A4). Each fixture's classification is asserted against
   `spec/J-three-way-alignment.md`.
4. **Mech check**: `make limited` in `mechanization/` produces 0
   `Admitted` (target: 2 user-negotiated host axioms — see
   `PROOF_LOG.md`).

## Migration from HE-canonical

For users currently relying on HE-aligned MTT behavior:

- **No code changes needed if you don't use Ext-3 / Ext-6 / type-fixpoint
  / 3-4-element errors.** Your code falls under canonical.
- **If you rely on Ext-N or HE-shape errors:**
  - Add `--feature he-compat` to your invocation, or
  - Migrate per `docs/migration/01-he-to-pt-migration-guide.md`.
- **If you rely on HE-specific bidirectional types (MTT-HE-T1):**
  - Add `--feature he-compat`, or
  - Refactor to PT predicate-style types.

## Cross-references

- `spec/I-divergences.md §I.10` — post-rebase classifications.
- `spec/J-three-way-alignment.md §J.16-J.19` — fixtures by area.
- `docs/migration/01-he-to-pt-migration-guide.md` — per-feature migration.
- `verification/run-conformance.py` — harness driver.
- `verification/run-three-way.sh` — 3-way harness.
