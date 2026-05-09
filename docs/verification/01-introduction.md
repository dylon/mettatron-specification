# Introduction to the MeTTaTron Mechanization

The Rocq formalization of `mettatron-specification` is at
`mechanization/`. Its purpose:

1. **Mechanize SECK adequacy** (Theorem D.1) — proving the SECK abstract
   machine is observationally equivalent to MeTTa HE's plan-stack
   interpreter on a worked sub-language.
2. **Mechanize tier equivalence** (Theorem D.2) — proving R.5 transparency:
   all tiers produce identical user-visible observation.
3. **Mechanize the 3-axis bisimilarity framework** — providing a Rocq-checkable
   foundation for App I divergence classifications.
4. **Mechanize MeTTaTron-Mini** — the worked example from §20.7.

## File layout

See `mechanization/README.md`.

## Build

```bash
cd mechanization
make            # standard
make limited    # resource-limited per CLAUDE.md
make check-no-admit   # CI gate: rejects Admitted in non-research
```

## Constraint

Zero `Admitted` in non-research files. Where a proof requires uncheckable
external behaviour, the dependency is encoded as a **named axiom** in
`PROOF_LOG.md`.

## Status

See `mechanization/PROOF_LOG.md`.
