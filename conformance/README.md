# MeTTaTron Conformance Suite

This directory holds the **conformance test suite** for `mettatron-specification`.

## Structure

```
conformance/
├── README.md                         # this file
├── profiles/                         # 5 profile manifests
│   ├── mettatron-kernel.yaml
│   ├── mettatron-core.yaml
│   ├── mettatron-full.yaml
│   ├── mettatron-he-compat.yaml
│   └── mettatron-petta-compat.yaml
├── M00-smoke/                        # fast-triage tests
├── M01-lexical/                      # lexical edge cases
├── M02-parsing/                      # parser surface
├── M03-matching/                     # match/unify/case
├── M04-spaces/                       # space ops
├── M05-kernel-semantics/             # SECK SOS rules
├── M06-interpreter/                  # interpreter forms
├── M07-typing/                       # type system
├── M08-modules/                      # imports / cycles
├── M09a-stdlib-control/              # control flow
├── M09b-stdlib-atom/                 # atom manipulation
├── M09c-stdlib-arithmetic/           # arithmetic ops (Ext-3,4,6)
├── M09d-stdlib-comparison/           # comparison ops (Ext-5)
├── M09e-stdlib-logical/              # boolean logic
├── M09f-stdlib-set/                  # set ops (Ext-7)
├── M09g-stdlib-debug/                # IO + assertions
├── M09h-stdlib-strings/              # strings
├── M10-grounded-ffi/                 # external grounded ops
├── M11-bisimilarity-he/              # Ext-1..Ext-7 pinning
├── M12-conformance-meta/             # test/assertEqual
├── M13-concurrency/                  # MT sub-profiles
├── M14-mork-forms/                   # exec/coalg/lookup/rulify
├── M15-rholang-integration/          # JSON API + ISpace
├── M16-tier-consistency/             # tier-equivalence
├── M17-memo/                         # memo handles
├── M18-jit-fallback/                 # JIT bail tests
└── observations/                     # JSON observation fixtures
```

## Running

```bash
# Run full suite under default profile:
verification/verify-all.sh

# Run a specific profile:
verification/run-conformance.py --profile mettatron-core

# Run a single test:
verification/run-conformance.py --test M11-bisimilarity-he/003-ext3-plus-empty

# Tier-consistency rerun:
verification/tier-runner.py --test M11-bisimilarity-he/003-ext3-plus-empty

# 3-way comparison vs HE/PeTTa:
verification/compare.py --three-way --test M11-bisimilarity-he/003-ext3-plus-empty
```

## Test format

Each test is a pair of files:

- `<test>.metta` — MeTTa source.
- `<test>.expected.yaml` — Schema (per §21.3).

Optional:
- `<test>.expected.json` — JSON observation fixture (per §21.9, when
  `expected_observation` field references it).
