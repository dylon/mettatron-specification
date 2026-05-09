# §16 — Stdlib: Debug, Documentation, Assertions

## 16.1 IO ops

### 16.1.1 `println!`

1. **Signature.** `(-> Atom Atom)` — argument printed; returns `Unit`.
2. **Arity.** 1.
3. **Meta-type classification.** Stateful.
4. **Evaluation order.** Argument evaluated; result printed.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Side effect: write `to_display_string(arg)` + LF to stdout via Rust's `println!` macro (`eval_loop.rs:12302`). Note: `to_display_string` is the value's `Display` formatter (omits surrounding quotes for strings); it is **distinct from** `repr` (the round-trippable formatter at `step/sexpr.rs:2055`, which retains quotes). Earlier drafts said "writes `repr(arg)` + LF" — that is **incorrect**; `to_display_string` is used.
7. **Non-determinism.** None.
8. **Side effects.** stdout write.
9. **Errors.** None.
10. **Example.** `!(println! "hello")` outputs `hello` to stdout; result is `Unit`.
11. **Conformance tests.** `M09g-stdlib-debug/001-println-*`.
12. **Source reference.** `src/backend/eval/step/sexpr.rs:println_handler`.
13. **Tier behavior.** All tiers full.
14. **HE-bisim class.** `same`.
15. **PeTTa-bisim class.** `same` (PeTTa: `format` + `nl`).
16. **MORK encoding.** N/A.
17. **Memoization eligibility.** Impure-excluded.
18. **Effect channel.** stdout.
19. **Concurrency profile.** MT-Shared-safe (writes are line-buffered).

### 16.1.2 `trace!`

1. **Signature.** `(-> Atom Atom Atom)` — first arg is the **message** (printed to stderr), second arg is the **value** to evaluate; returns the value's results unchanged.
2. **Arity.** 2 (verified at `step/sexpr.rs:2030-2046` requiring `items.len() == 3`).
3. **Meta-type classification.** Stateful (writes to stderr).
4. **Evaluation order.** Message printed first; value then evaluated; value's results returned.
5. **Kernel elaboration.** Grounded.
6. **Semantics rule(s).** Side effect: write the message to stderr via `eprintln!`; then evaluate the value and return its results unchanged. Source: `eval_loop.rs:12316-12328`. Comment at `:12224`: "HE trace! does not print the value — only the message".

   Earlier drafts implied `trace!` integrates with the `tracing` crate's
   `event!` macros. **It does not** — bare `eprintln!` is used. This is
   intentional for HE compatibility.
7-19. (Effect channel: stderr.)

### 16.1.3 `pragma!`, `nop`, `repr`, `format-args`

- `pragma!` — set a runtime pragma (§11.7); side-effect channel: pragma-state mutation.
- `nop` — no-op; returns `Unit`.
- `repr` — reflects an atom to its string representation; pure.
- `format-args` — string formatting (printf-style).

All: tier full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 16.2 Assertion / testing ops

### 16.2.1 `=alpha`

`(=alpha a b)` returns `True` iff `a ≡α b` (§04.8); for testing only.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

### 16.2.2 `assertEqual` and family

```
(assertEqual actual expected)
(assertEqualMsg actual expected msg)
(assertEqualToResult actual results)
(assertAlphaEqual actual expected)
(assertAlphaEqualToResult actual results)
```

These ops collect actual results and compare against expected; on
mismatch, they emit a **MTT-native 2-form error** of shape
`(error "assertEqual failed: <diff-text>" <call-sexpr>)` — there is no
structured `AssertionFailed` code atom. Source: `testing_ops.rs:251-260`
(and 15 similar `factory.error(...)` call sites in the same file). Earlier
drafts claimed `(Error <call> AssertionFailed)` — that is incorrect; the
emitted form is the MTT-native 2-form with free-text English message.

`assertIncludes` is **(future)** — not currently in source.

Tier: all full. HE-bisim: `same` modulo error-form normalization. PeTTa-bisim: `same`.

### 16.2.3 `test`

`(test name body)` — labelled test wrapper. Conformance harness uses this
to organize test files.

---

## 16.3 Documentation ops

`@doc`, `@desc`, `@param`, `@params`, `@return`, `@type`, `@kind`, `@item`,
`get-doc`, `help!`. These are HE-compatible documentation DSL ops; their
semantics match metta-spec §15. MeTTaTron passes them through verbatim.

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same` (PeTTa-compat shim
covers these).

---

## 16.4 Reflection: `repr`

`(repr a)` returns the string form of atom `a` (round-trippable per §02.5).

Tier: all full. HE-bisim: `same`. PeTTa-bisim: `same`.

---

## 16.5 `for-each-in-atom`, `noreduce-eq`

Iteration and equality variants. Standard. All HE-bisim: `same`.

---

## 16.6 Cross-references

- §02.5 Round-trip invariant.
- §04 Matching (`=alpha`).
- §C App Errors (assertion failures).

## 16.7 Source references

- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/testing.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/testing_ops.rs`
- `/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/src/backend/eval/step/sexpr.rs:println_handler,trace_handler`
