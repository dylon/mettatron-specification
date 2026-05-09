# Appendix E — Source Map

This appendix is **informative**. It catalogues the MeTTaTron source files
referenced by each spec section. Maintenance: every spec section's
"Source reference" field rolls up here.

## E.1 Spec section to source file map

| Spec § | MeTTaTron source path |
|--------|------------------------|
| §00 Preamble | `Cargo.toml`, `docs/METTATRON_CHEAT_SHEET.md` |
| §01 Lexical | `src/parser/mod.rs`, `src/parser/strings.rs`, `src/tree_sitter_parser.rs`, `tree-sitter-metta/grammar.js` |
| §02 Syntax | `src/parser/`, `src/ir.rs`, `src/parser/emitter.rs` |
| §03 Atoms | `src/backend/models/metta_value.rs:374-410`, `src/ir.rs` |
| §04 Matching | `src/backend/eval/pattern.rs`, `…/bindings.rs`, `…/alpha_equiv.rs`, `…/freshening.rs` |
| §05 Spaces | `src/backend/eval/space_match.rs`, `src/backend/wide_mork/`, `src/backend/mork_convert.rs` |
| §06 Kernel SECK | `src/backend/eval/cesk/state.rs`, `…/reductions.rs`, `…/operand_stack.rs`, `…/store.rs`, `src/backend/eval/trampoline/eval_loop.rs` |
| §07 Interpreter | `src/backend/eval/step/sexpr.rs:171-2233`, `…/step.rs`, `src/backend/eval/trampoline/engine.rs`, `src/backend/eval/type_fixpoint.rs` |
| §08 Type system | `src/backend/eval/types.rs`, `…/type_fixpoint.rs` |
| §09 Modules | `src/backend/modules/`, `src/backend/eval/git_import.rs`, `tests/fixtures/` |
| §10 Bisim overview | (no MeTTaTron source; cross-refs only) |
| §11 Runner | `src/main.rs`, `src/repl/`, `src/rholang_integration.rs`, `src/backend/eval/processing/` |
| §12 Stdlib control | `src/backend/eval/step/sexpr.rs` (control branch), `stdlib/lib_patrick.metta` |
| §13 Stdlib atoms | `src/backend/eval/list_ops/ops.rs`, `src/backend/eval/set_ops.rs`, `src/backend/eval/trampoline/eval_loop.rs:12365-12410` (canonical `get-metatype` match) plus `:4873` (StartGetMetatype dispatch entry) |
| §14 Stdlib arithmetic | `src/backend/grounded/arithmetic.rs`, `…/comparison.rs`, `…/logical.rs`, `…/registry.rs:202-226` |
| §15 Stdlib space | `src/backend/eval/space_match.rs`, `src/backend/eval/processing/`, `src/backend/wide_mork/` |
| §16 Stdlib debug | `src/backend/eval/testing.rs`, `src/backend/eval/testing_ops.rs` |
| §17 Stdlib strings | `src/parser/strings.rs`, string-grounded ops |
| §18 Builtin modules | `src/backend/eval/monad_registry.rs`, `src/backend/bytecode/memo_cache.rs`, `src/backend/grounded/registry.rs` |
| §19 Grounded FFI | `src/backend/grounded/traits.rs`, `…/registry.rs`, `src/backend/builtin_signatures.rs`, `src/backend/eval/mod.rs:730-769` |
| §20 Bisimilarity | `tests/mettatron_extensions_regression.rs`, `docs/metta-extensions/MeTTaTron_specific.md` |
| §21 Conformance | (this spec) |
| §22 Concurrency | `src/backend/scheduler/`, `src/backend/priority_scheduler.rs`, `docs/THREADING_MODEL.md` |
| §23 MORK forms | `src/backend/eval/mork_forms.rs`, `src/backend/wide_mork/`, `docs/MORK_SPECIAL_FORMS.md`, `docs/mork/` |
| §24 Tiered execution | `src/backend/bytecode/`, `src/backend/bytecode/jit/`, `src/backend/bytecode/runtime_profile.rs`, `src/backend/bytecode/tiered_cache.rs`, `tests/tiered_execution.rs`, `docs/architecture/TIERED_COMPILER_IMPLEMENTATION_GUIDE.md` |
| §25 Rholang integration | `src/rholang_integration.rs`, `src/pathmap_par_integration.rs`, `docs/design/reified-mettatron-rspace.md`, `docs/design/PATHMAP_PAR_INTEGRATION.md` |
| App A BNF | `src/parser/`, `tree-sitter-metta/grammar.js` |
| App B Symbols | `src/backend/grounded/registry.rs:202-226`, `src/backend/eval/step/sexpr.rs:171-2233` |
| App C Errors | `src/backend/grounded/mod.rs:62-75`, `src/backend/diagnostics.rs`, `src/backend/fuzzy_match/` |
| App D Metamath | `mechanization/` |
| App E Source map | (this appendix) |
| App F Glossary | (this spec) |
| App G Denotational | `mechanization/` (informative) |
| App H stdlib metta | `stdlib/lib_import.metta`, `stdlib/lib_patrick.metta` |
| App I Divergence ledger | `tests/mettatron_extensions_regression.rs`, `docs/metta-extensions/MeTTaTron_specific.md` |

## E.2 Auto-generated mapping

The `verification/gen-source-map.py` script regenerates this appendix from
spec source-reference fields. CI gate at `verification/check-generated.sh`.

## E.3 Cross-references

- §00.13 Conventions specific to this spec (file path conventions).
- App I Divergence ledger (cross-references source code per row).
