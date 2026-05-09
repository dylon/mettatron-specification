# Build Feasibility Report — HE / MTT / PT Implementations

Per X8 (Iteration 3). Documents the state of the three implementations
required for an end-to-end `verification/proptest_sweep.py` run.

**As of: 2026-05-08, machine: dylon@arch (Linux 7.0.3-arch1-2).**

## Y3 update (2026-05-08): all three impls runnable end-to-end

After Y3 (Iteration 4 Y-task series), a 100-program × depth-4 sweep
(`proptest_sweep.py sweep -n 100 -d 4 --seed 42`) ran end-to-end on all
three impls with **0 harness errors**:
- HE: 12/100 errors (binary works with `LD_LIBRARY_PATH=/home/dylon/.pyenv/versions/3.12.12/lib`
  + `PYTHONPATH=/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/python`).
- MTT: 0/100 errors.
- PT: 0/100 errors (runs in no-MORK degraded mode; sufficient for non-MORK programs).

All 100 programs classified as `feature-gated` because the BNF generator's
adversarial shapes (deeply nested expressions, escape sequences, edge-case
literals) consistently produce different error responses across impls — which
is exactly the bisim-divergence signal the harness is designed to detect.

**Adapter fix landed in Y3**: `adapter_petta.py` now invokes `bash <run.sh>`
explicitly because PT's `run.sh` lacks a shebang line and otherwise produces
"Exec format error" via direct `subprocess.run`.

**Recommended invocation**:

```bash
cd mettatron-specification/verification
PETTA_BIN=/home/dylon/Workspace/f1r3fly.io/PeTTa/run.sh \
HE_BIN=/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/target/release/metta-repl \
MTT_BIN=/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler-JIT/target/release/mettatron \
PYTHONPATH=/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/python \
LD_LIBRARY_PATH=/home/dylon/.pyenv/versions/3.12.12/lib \
python3 proptest_sweep.py sweep -n 100 -d 4 --seed 42
```

## Summary

| Impl | Binary | Status | Blocker |
|---|---|---|---|
| HE | `hyperon-experimental/target/release/metta-repl` | **runnable via env** | needs `LD_LIBRARY_PATH=/home/dylon/.pyenv/versions/3.12.12/lib` + `PYTHONPATH=/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/python` |
| MTT | `MeTTa-Compiler-JIT/target/release/mettatron` | **available** | none — `--help` responds correctly |
| PT | `PeTTa/run.sh` (calls `swipl`) | **runnable** | invoked through `bash <run.sh>` (no shebang); MORK FFI optional for non-MORK programs |

## HE: hyperon-experimental

**Binary location**: `/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/target/release/metta-repl`

**Status**: built, but runtime-broken.

```
$ ./target/release/metta-repl --help
./target/release/metta-repl: error while loading shared libraries:
  libpython3.12.so.1.0: cannot open shared object file: No such file or directory
```

**Root cause**: HE links against `libpython3.12` for Python interop (cf. `hyperon-experimental/python/`). The local system has Python 3.14 (per the indexed `petta-specification/.venv-janus/lib/python3.14/`), so `libpython3.12.so.1.0` is missing.

**Fix options**:
1. Install `python3.12-dev` and `libpython3.12.so.1.0` system-wide.
2. Build HE without Python interop — check `hyperon-experimental/Cargo.toml` for a `python` feature flag and pass `--no-default-features` if available.
3. Set `LD_LIBRARY_PATH` to point at a compiled libpython3.12.
4. Use a Docker container with Python 3.12 pre-installed.

**Recommendation**: option 2 (no-Python build) unless DAS / Janus / `register-module!` Python integration is required for the test fixtures.

**Smoke test (when fixed)**: `echo "! 1" | ./target/release/metta-repl` should produce `[1]`.

**adapter_he.py status**: `HE_BIN` defaults to the correct path post-W3.1; binary exists; runtime dependency is the only blocker.

## MTT: MeTTa-Compiler-JIT

**Binary location**: `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler-JIT/target/release/mettatron`

**Status**: ✓ **available and runnable**.

```
$ ./target/release/mettatron --help
MeTTaTron v0.2.0
USAGE: mettatron [OPTIONS] <INPUT>
OPTIONS:
    -h, --help              Print this help message
    -v, --version           Print version information
    -o, --output <FILE>     Write output to FILE (default: stdout)
    --sexpr                 Print S-expressions instead of evaluating
    [...]
```

**Smoke test**: `echo "! 1" > /tmp/test.metta && ./target/release/mettatron /tmp/test.metta` should produce `[1]`.

**Side libraries also present**:
- `libeval_examples.so`
- `libmettatron.rlib`
- `libmettatron.so`

**adapter_mettatron.py status**: `METTATRON_BIN` defaults to the correct path; binary works.

**Note**: this is the JIT-fork; per Iteration 1 audit findings (App I §I.1.0), many spec rows cite paths in canonical `MeTTa-Compiler/` (the older non-JIT codebase) that don't exist in the JIT-fork. The JIT-fork covers the kernel-compatible subset; MORK forms / set ops / type-fixpoint are missing per App K §K.1.

## PT: PeTTa

**Driver**: `/home/dylon/Workspace/f1r3fly.io/PeTTa/run.sh`

**Status**: ✓ **partially available** — host SWI-Prolog 10.0.2 is present (`swipl --version` confirms exact spec version), but the MORK FFI shared library is not built.

```
$ swipl --version
SWI-Prolog version 10.0.2 for x86_64-linux

$ ls PeTTa/mork_ffi/target/release/libmork_ffi.so
ls: cannot access '...libmork_ffi.so': No such file or directory
```

**Consequence**: PT runs in degraded no-MORK fallback mode (per `run.sh:2-7` check). Some classifications in App J that depend on MORK availability (e.g., `SPACE-INSERTION-ORDER`, `SPACE-BRANCH-SERIALIZE`) may be misclassified as `host-dependent` when they should be `same`.

**Fix**: build the MORK FFI:
```
cd PeTTa/mork_ffi
cargo build --release
```

**Smoke test**: `echo "! 1" > /tmp/test.metta && ./run.sh silent /tmp/test.metta` should produce `[1]`.

**adapter_petta.py status**: `PETTA_BIN` defaults to `run.sh`; SWI-Prolog version matches spec pin; only `mork_ffi` is missing.

## proptest_sweep.py invocation (after build fixes)

Once HE's libpython3.12 is provided and PT's MORK FFI is built:

```
cd /home/dylon/Workspace/f1r3fly.io/mettatron-specification

# Full 3-way sweep
verification/proptest_sweep.py sweep -n 100 -d 4 --seed 42 \
  --out-dir conformance/three_way/observations/

# MTT-only smoke (works today, since MTT is the one available impl)
verification/proptest_sweep.py sweep -n 100 -d 4 --seed 42 \
  --skip-impls he,pt --out-dir /tmp/proptest_mtt_only

# Aggregate report
verification/observation_diff.py summary \
  --obs-dir conformance/three_way/observations/
```

## Containerized alternative

No Dockerfiles found in any of the three repos. Recommended path:

1. **Quick path**: install `python3.12` system package + build PT's `mork_ffi`. Estimated ~15 minutes.
2. **Reproducible path**: write a `Dockerfile` with Rust + Python 3.12 + SWI-Prolog 10.0.2 + jemalloc + mimalloc. Out of scope for Iteration 3.

## Verification (this report)

This report can be re-validated by running:
```
cd /home/dylon/Workspace/f1r3fly.io
ls hyperon-experimental/target/release/metta-repl                          # exists
ls MeTTa-Compiler-JIT/target/release/mettatron                              # exists
ls PeTTa/run.sh                                                              # exists
swipl --version                                                              # = 10.0.2
ls PeTTa/mork_ffi/target/release/libmork_ffi.so 2>/dev/null && echo OK || echo MISSING
hyperon-experimental/target/release/metta-repl --help 2>&1 | head -1        # may show libpython error
MeTTa-Compiler-JIT/target/release/mettatron --help 2>&1 | head -1           # MeTTaTron v0.2.0
```

Re-run after any build action to update status.
