# Reading Paths

The spec is large (26 numbered + 9 appendix files). These paths help
different audiences navigate.

## Path 1: MeTTa HE user

You know `metta-specification/`. You want to understand MeTTaTron.

1. Read `§00 Preamble` — convention notes, especially §0.6.
2. Skim `§03 Atoms` — note 16 `MettaValueInner` variants, MTT extensions
   (Quoted, Conjunction).
3. Read `§06 Kernel SECK SOS` — the SECK machine replacing HE's plan stack.
4. Read `§13 Stdlib atoms` and `§14 Stdlib arithmetic` — Ext-1..Ext-7
   inline.
5. Read `§20 Bisimilarity & Observational Equivalence` — the canonical
   3-axis framework.
6. Skim `App I` — the MTT-HE-NNN ledger.

## Path 2: PeTTa user

You know `petta-specification/`. You want to understand MeTTaTron.

1. Read `§00 Preamble` — especially §0.7.
2. Read `§10 Bisimilarity Overview` — the entry point that mirrors
   PeTTa-spec §10.
3. Follow the cross-reference to `§20`.
4. Skim `App I §I.6` — PHE-NNN ↔ MTT-NNN parity table.

## Path 3: Implementer

You're building a conforming MeTTaTron-like implementation.

1. Read `§00 Preamble` and `§0.11 Per-op template`.
2. Read `§06 Kernel SECK SOS` — the canonical reference machine.
3. Read `§07 Interpreter` — top-level dispatch.
4. Read each of `§11–§19` for stdlib + grounded FFI.
5. Read `§23 MORK forms`, `§24 Tiered execution`, `§25 Rholang
   integration` — MeTTaTron-only chapters.
6. Read `§21 Conformance` — schema for `expected.yaml`.

## Path 4: Theorist

You're working on the mechanization.

1. Read `§06 Kernel SECK SOS`.
2. Read `§08 Type system` (narrower than HE).
3. Read `§20 Bisimilarity` — R.1-R.5 framework.
4. Read `App D Metamathematics` — theorem statements.
5. Open `mechanization/Bisimilarity.v` and `mechanization/Examples/MettaTronMini.v`.

## Path 5: Conformance checker

You're running the test suite or writing new tests.

1. Read `§21 Conformance` — test format.
2. Read `conformance/README.md`.
3. Read `verification/README.md`.
4. Run `verification/verify-all.sh`.
