# What conformance tests prove

A conformance test asserts that, for a fixed input program, the MeTTaTron
implementation produces a specified observation tuple. Per §21.

## What is in scope

- Parser correctness (M01-M02).
- Matching, unification, α-equivalence (M03).
- Space ops (M04).
- Kernel SECK behaviour (M05).
- Interpreter forms (M06).
- Type system (M07).
- Modules (M08).
- Stdlib operators (M09a–h).
- Grounded FFI registration (M10).
- Ext-1..Ext-7 pinning (M11).
- Self-test harness (`test`, `assertEqual`) (M12).
- Concurrency (M13, sub-profile MT-*).
- MORK forms (M14, gated `mork`).
- Rholang bridge (M15, gated `rholang`).
- Tier-consistency (M16, gated `tier-2-jit`).
- Memo (M17, gated `memo`).
- JIT fallback (M18, gated `tier-2-jit`).

## What is NOT in scope

- Performance (latency, throughput).
- Memory layout (NaN-boxing, allocator).
- JIT IR or machine code.
- REPL UX.
- Logging / tracing internals.

## Test outcomes

- **PASS** — observation matches.
- **FAIL** — observation does NOT match; bisim violation.
- **XFAIL** — expected-failure (in profile manifest's `expected_failures`).
- **CLASSIFIED-DIVERGENCE** — observation differs but matches the
  declared App I row classification.

A profile is **passing** iff every test passes or matches its declared
classification.
